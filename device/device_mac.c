// CoreAudio output, CoreMIDI input and the lock-free lanes between threads.
//
//   UI thread --commands--> engine thread --audio ring--> CoreAudio callback
//   UI thread <--telemetry (relaxed atomics)-- engine thread
//   engine thread <--jobs--> helper threads
//   CoreMIDI thread --notes--> engine thread
//
// The callback only copies from the ring: no locks, no allocation, no Blood code. Every queue has
// one producer and one consumer.
#include <AudioToolbox/AudioToolbox.h>
#include <CoreMIDI/CoreMIDI.h>
#include <dispatch/dispatch.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>

#define RING_FRAMES 4096u // power of two
#define CMD_CAP 4096u     // power of two
#define TEL_SLOTS 64u
#define MIDI_CAP 1024u    // power of two
#define SOURCES_MAX 64u
#define MIDI_ALL_OFF 0xB07B00u

static float ring[RING_FRAMES * 2];
static _Atomic uint64_t ring_w, ring_r;
static uint64_t target_frames = 512;

static uint64_t cmds[CMD_CAP];
static _Atomic uint64_t cmd_w, cmd_r;

static _Atomic uint32_t tel[TEL_SLOTS];
static _Atomic uint64_t underruns;
static _Atomic int stopping;

static AudioUnit unit;
static dispatch_semaphore_t room;

// Jobs the engine thread shares out each block. `jobs` packs the count above the next index, so
// taking one is a single compare-and-swap, and a helper that wakes late just takes a current job.
#define HELPERS_MAX 16u
static _Atomic uint64_t jobs;
static _Atomic uint32_t jobs_left;
static _Atomic uint32_t helpers;
static dispatch_semaphore_t job_ready, jobs_done;
static dispatch_once_t jobs_once;
static uint64_t span_ns = 10 * NSEC_PER_MSEC;

static OSStatus pull(void *ctx, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts,
                     UInt32 bus, UInt32 n, AudioBufferList *io) {
  (void)ctx; (void)flags; (void)ts; (void)bus;
  float *out = (float *)io->mBuffers[0].mData;
  uint64_t r = atomic_load_explicit(&ring_r, memory_order_relaxed);
  uint64_t have = atomic_load_explicit(&ring_w, memory_order_acquire) - r;
  uint32_t take = have < n ? (uint32_t)have : n;
  for (uint32_t i = 0; i < take; i++) {
    uint32_t at = (uint32_t)((r + i) & (RING_FRAMES - 1)) * 2;
    out[i * 2] = ring[at];
    out[i * 2 + 1] = ring[at + 1];
  }
  if (take < n) {
    memset(out + take * 2, 0, (size_t)(n - take) * 2 * sizeof(float));
    atomic_fetch_add_explicit(&underruns, 1, memory_order_relaxed);
  }
  atomic_store_explicit(&ring_r, r + take, memory_order_release);
  dispatch_semaphore_signal(room);
  return noErr;
}

// Puts the calling thread in the real-time band, so other programs can't delay it. It tells the
// scheduler we need up to `work_ns` of CPU within `within_ns` of waking.
static void go_realtime(uint64_t work_ns, uint64_t within_ns) {
  mach_timebase_info_data_t tb;
  mach_timebase_info(&tb);
  thread_time_constraint_policy_data_t p = {
      .period = 0,
      .computation = (uint32_t)(work_ns * tb.denom / tb.numer),
      .constraint = (uint32_t)(within_ns * tb.denom / tb.numer),
      .preemptible = 1,
  };
  thread_policy_set(pthread_mach_thread_np(pthread_self()), THREAD_TIME_CONSTRAINT_POLICY,
                    (thread_policy_t)&p, THREAD_TIME_CONSTRAINT_POLICY_COUNT);
}

// Call on the engine thread: it also gives that thread real-time priority.
// Returns 0, or the failing OSStatus.
int32_t daw_audio_start(uint32_t sample_rate, uint32_t latency_frames) {
  if (unit) return 0;
  if (latency_frames < 128) latency_frames = 128;
  if (latency_frames > RING_FRAMES / 2) latency_frames = RING_FRAMES / 2;
  target_frames = latency_frames;
  span_ns = (uint64_t)latency_frames * NSEC_PER_SEC / sample_rate;
  go_realtime(span_ns / 2, span_ns);
  room = dispatch_semaphore_create(0);
  // Start on a full queue of silence, so the first callbacks don't find it empty.
  atomic_store(&ring_w, target_frames);
  AudioComponentDescription d = {kAudioUnitType_Output, kAudioUnitSubType_DefaultOutput,
                                 kAudioUnitManufacturer_Apple, 0, 0};
  AudioComponent comp = AudioComponentFindNext(NULL, &d);
  if (!comp) return -1;
  OSStatus e = AudioComponentInstanceNew(comp, &unit);
  if (e) { unit = NULL; return e; }
  // We always render at `sample_rate`; the output unit converts to the device's own rate.
  AudioStreamBasicDescription f = {0};
  f.mSampleRate = sample_rate;
  f.mFormatID = kAudioFormatLinearPCM;
  f.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked;
  f.mBytesPerPacket = f.mBytesPerFrame = 8;
  f.mFramesPerPacket = 1;
  f.mChannelsPerFrame = 2;
  f.mBitsPerChannel = 32;
  AURenderCallbackStruct cb = {pull, NULL};
  // A smaller hardware buffer is a preference: keep going if the device refuses it.
  UInt32 hw = latency_frames / 2;
  AudioUnitSetProperty(unit, kAudioDevicePropertyBufferFrameSize, kAudioUnitScope_Global, 0, &hw, sizeof hw);
  e = AudioUnitSetProperty(unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &f, sizeof f);
  if (!e) e = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &cb, sizeof cb);
  if (!e) e = AudioUnitInitialize(unit);
  if (!e) e = AudioOutputUnitStart(unit);
  if (e) { AudioComponentInstanceDispose(unit); unit = NULL; }
  return e;
}

static void jobs_make(void *ctx) {
  (void)ctx;
  job_ready = dispatch_semaphore_create(0);
  jobs_done = dispatch_semaphore_create(0);
}
static void jobs_init(void) { dispatch_once_f(&jobs_once, NULL, jobs_make); }

void daw_audio_stop(void) {
  atomic_store(&stopping, 1);
  if (unit) {
    AudioOutputUnitStop(unit);
    AudioUnitUninitialize(unit);
    AudioComponentInstanceDispose(unit);
    unit = NULL;
  }
  if (room) dispatch_semaphore_signal(room);
  jobs_init();
  for (uint32_t i = 0; i < HELPERS_MAX; i++) dispatch_semaphore_signal(job_ready);
}

// Engine thread. Offers jobs 0..n to the helpers. The engine thread must take jobs too, then call
// daw_jobs_wait, before it opens the next batch.
void daw_jobs_open(uint32_t n) {
  jobs_init();
  atomic_store_explicit(&jobs_left, n, memory_order_relaxed);
  atomic_store_explicit(&jobs, (uint64_t)n << 32, memory_order_release);
  uint32_t wake = atomic_load_explicit(&helpers, memory_order_relaxed);
  if (n && wake > n - 1) wake = n - 1;
  for (uint32_t i = 0; i < wake; i++) dispatch_semaphore_signal(job_ready);
}

// Any thread. The next job, or -1 when they are all taken.
int32_t daw_jobs_take(void) {
  uint64_t j = atomic_load_explicit(&jobs, memory_order_acquire);
  while ((uint32_t)j < (uint32_t)(j >> 32)) {
    if (atomic_compare_exchange_weak_explicit(&jobs, &j, j + 1, memory_order_acq_rel, memory_order_acquire))
      return (int32_t)(uint32_t)j;
  }
  return -1;
}

// Whoever took a job calls this once it is finished.
void daw_jobs_finish(void) {
  if (atomic_fetch_sub_explicit(&jobs_left, 1, memory_order_acq_rel) == 1) dispatch_semaphore_signal(jobs_done);
}

// Engine thread. Returns once every job in the batch is finished; the batch must not be empty.
void daw_jobs_wait(void) { dispatch_semaphore_wait(jobs_done, DISPATCH_TIME_FOREVER); }

// Helper thread. Sleeps until there may be jobs. 1 = look for some, 0 = stop.
int32_t daw_helper_wait(void) {
  static _Thread_local int joined;
  jobs_init();
  if (!joined) {
    joined = 1;
    go_realtime(span_ns / 2, span_ns);
    atomic_fetch_add(&helpers, 1);
  }
  if (atomic_load(&stopping)) return 0;
  dispatch_semaphore_wait(job_ready, DISPATCH_TIME_FOREVER);
  return atomic_load(&stopping) ? 0 : 1;
}

// Engine thread. Waits until `frames` more fit under the latency target. 1 = render, 0 = stop.
int32_t daw_audio_wait(uint32_t frames) {
  for (;;) {
    if (atomic_load(&stopping)) return 0;
    uint64_t fill = atomic_load_explicit(&ring_w, memory_order_relaxed) -
                    atomic_load_explicit(&ring_r, memory_order_acquire);
    if (fill + frames <= target_frames) return 1;
    dispatch_semaphore_wait(room, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_MSEC));
  }
}

// Engine thread. `lr` is interleaved stereo; call only after daw_audio_wait said 1.
void daw_audio_write(const float *lr, size_t samples) {
  uint64_t w = atomic_load_explicit(&ring_w, memory_order_relaxed);
  size_t n = samples / 2;
  for (size_t i = 0; i < n; i++) {
    uint32_t at = (uint32_t)((w + i) & (RING_FRAMES - 1)) * 2;
    ring[at] = lr[i * 2];
    ring[at + 1] = lr[i * 2 + 1];
  }
  atomic_store_explicit(&ring_w, w + n, memory_order_release);
}

// UI thread. 1 = queued, 0 = full.
int32_t daw_cmd_push(uint64_t word) {
  uint64_t w = atomic_load_explicit(&cmd_w, memory_order_relaxed);
  if (w - atomic_load_explicit(&cmd_r, memory_order_acquire) >= CMD_CAP) return 0;
  cmds[w & (CMD_CAP - 1)] = word;
  atomic_store_explicit(&cmd_w, w + 1, memory_order_release);
  return 1;
}

// Engine thread. 0 = empty (no valid command encodes to 0).
uint64_t daw_cmd_pop(void) {
  uint64_t r = atomic_load_explicit(&cmd_r, memory_order_relaxed);
  if (r == atomic_load_explicit(&cmd_w, memory_order_acquire)) return 0;
  uint64_t word = cmds[r & (CMD_CAP - 1)];
  atomic_store_explicit(&cmd_r, r + 1, memory_order_release);
  return word;
}

void daw_tel_set(uint32_t slot, float v) {
  uint32_t bits;
  memcpy(&bits, &v, 4);
  if (slot < TEL_SLOTS) atomic_store_explicit(&tel[slot], bits, memory_order_relaxed);
}

float daw_tel_get(uint32_t slot) {
  uint32_t bits = slot < TEL_SLOTS ? atomic_load_explicit(&tel[slot], memory_order_relaxed) : 0;
  float v;
  memcpy(&v, &bits, 4);
  return v;
}

uint64_t daw_underruns(void) { return atomic_load_explicit(&underruns, memory_order_relaxed); }

// MIDI messages as 0xSSAABB: status, then two data bytes. Written by CoreMIDI's one receiving thread.
static uint32_t notes[MIDI_CAP];
static _Atomic uint64_t note_w, note_r;
// Set when a message was dropped or a source went away: a note-off may never come.
static _Atomic int notes_lost;

static MIDIClientRef midi_client;
static MIDIPortRef midi_port;
// The sources we are connected to. CoreMIDI chooses the thread that reports changes, hence the lock.
static pthread_mutex_t sources_lock = PTHREAD_MUTEX_INITIALIZER;
static MIDIEndpointRef sources[SOURCES_MAX];
static _Atomic uint32_t source_count;

// CoreMIDI's receiving thread. Queues the messages the engine uses from a run of Universal MIDI
// Packets, and drops the rest, so a keyboard's clock can't crowd out its notes.
void daw_midi_feed(const uint32_t *ump, size_t n) {
  // Words in a packet, by its type: the top four bits.
  static const uint8_t LEN[16] = {1, 1, 1, 2, 2, 4, 1, 1, 2, 2, 2, 3, 3, 4, 4, 4};
  for (size_t i = 0; i < n; i += LEN[ump[i] >> 28]) {
    uint32_t msg = ump[i] & 0xFFFFFF, op = msg >> 20, cc = (msg >> 8) & 127;
    if (ump[i] >> 28 != 2) continue;
    // Controllers: 64 is the sustain pedal, 120 and 123 stop every note.
    if (op != 8 && op != 9 && !(op == 11 && (cc == 64 || cc == 120 || cc == 123))) continue;
    uint64_t w = atomic_load_explicit(&note_w, memory_order_relaxed);
    if (w - atomic_load_explicit(&note_r, memory_order_acquire) >= MIDI_CAP) {
      atomic_store_explicit(&notes_lost, 1, memory_order_release);
      continue;
    }
    notes[w & (MIDI_CAP - 1)] = msg;
    atomic_store_explicit(&note_w, w + 1, memory_order_release);
  }
}

// Engine thread. 0 = empty (every message has a nonzero status).
uint32_t daw_midi_pop(void) {
  uint64_t r = atomic_load_explicit(&note_r, memory_order_relaxed);
  if (r == atomic_load_explicit(&note_w, memory_order_acquire)) {
    if (!atomic_load_explicit(&notes_lost, memory_order_relaxed)) return 0;
    return atomic_exchange_explicit(&notes_lost, 0, memory_order_acq_rel) ? MIDI_ALL_OFF : 0;
  }
  uint32_t msg = notes[r & (MIDI_CAP - 1)];
  atomic_store_explicit(&note_r, r + 1, memory_order_release);
  return msg;
}

// Connects every source that is present, including ones that just appeared.
static void midi_scan(void) {
  pthread_mutex_lock(&sources_lock);
  MIDIEndpointRef now[SOURCES_MAX];
  uint32_t n = 0, had = atomic_load(&source_count);
  ItemCount all = MIDIGetNumberOfSources();
  for (ItemCount i = 0; i < all && n < SOURCES_MAX; i++) {
    MIDIEndpointRef src = MIDIGetSource(i);
    SInt32 offline = 0;
    MIDIObjectGetIntegerProperty(src, kMIDIPropertyOffline, &offline);
    if (!src || offline) continue;
    int known = 0;
    for (uint32_t k = 0; k < had; k++) known |= sources[k] == src;
    if (known || !MIDIPortConnectSource(midi_port, src, NULL)) now[n++] = src;
  }
  for (uint32_t k = 0; k < had; k++) {
    int kept = 0;
    for (uint32_t i = 0; i < n; i++) kept |= now[i] == sources[k];
    if (kept) continue;
    // One that went offline can come back under the same reference, and must be connected afresh.
    MIDIPortDisconnectSource(midi_port, sources[k]);
    atomic_store_explicit(&notes_lost, 1, memory_order_release);
  }
  memcpy(sources, now, n * sizeof *now);
  atomic_store(&source_count, n);
  pthread_mutex_unlock(&sources_lock);
}

// Listens to every MIDI source, now and as they come and go. Returns 0, or the failing OSStatus.
// Call on the main thread: CoreMIDI only reports changes while the calling thread runs its run loop,
// as the window does, and without one a keyboard plugged in later is never noticed.
int32_t daw_midi_start(void) {
  if (midi_port) return 0;
  OSStatus e = MIDIClientCreateWithBlock(CFSTR("Blood DAW"), &midi_client, ^(const MIDINotification *m) {
    (void)m;
    if (midi_port) midi_scan();
  });
  if (e) return e;
  e = MIDIInputPortCreateWithProtocol(midi_client, CFSTR("In"), kMIDIProtocol_1_0, &midi_port,
                                      ^(const MIDIEventList *list, void *src) {
    (void)src;
    const MIDIEventPacket *p = &list->packet[0];
    for (UInt32 i = 0; i < list->numPackets; i++) {
      daw_midi_feed(p->words, p->wordCount);
      p = MIDIEventPacketNext(p);
    }
  });
  if (e) return e;
  midi_scan();
  return 0;
}

// How many MIDI sources are connected.
uint32_t daw_midi_sources(void) { return atomic_load(&source_count); }
