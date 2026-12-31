// CoreAudio output and input, CoreMIDI input and the lock-free lanes between threads.
//
//   UI thread --commands--> engine thread --audio ring--> CoreAudio callback
//   UI thread <--telemetry (relaxed atomics)-- engine thread
//   engine thread <--jobs--> helper threads
//   CoreMIDI thread --notes--> engine thread
//   UI thread <--recorded notes-- engine thread
//   UI thread <--input ring-- AudioQueue thread
//
// The callback copies from the ring, and mixes in the input if the player asked to hear it (hear_mac.c):
// no locks, no allocation, no Blood code. Every queue has
// one producer and one consumer.
#include <AudioToolbox/AudioToolbox.h>
#include <CoreAudio/HostTime.h>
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
#define TEL_SLOTS 256u
#define MIDI_CAP 1024u    // power of two
#define SOURCES_MAX 64u
#define MIDI_ALL_OFF 0xB07B00u

static float ring[RING_FRAMES * 2];
static _Atomic uint64_t ring_w, ring_r;
static uint64_t target_frames = 512;

typedef struct {
  uint64_t words[CMD_CAP];
  _Atomic uint64_t w, r;
} Lane;
static Lane cmds, takes;

static _Atomic uint32_t tel[TEL_SLOTS];
static _Atomic uint64_t underruns;
static _Atomic int stopping;

// When frame 0 of the ring was heard, or would have been, in nanoseconds of host time. The callback
// keeps it right as the device's clock drifts. 0 until sound is running.
static _Atomic int64_t heard_from;
// How long the device takes to turn a frame into sound, on top of the time CoreAudio gives us.
static _Atomic int64_t output_ns;
static double rate = 48000;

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
// Goes up with every song, because a thread that helped with one may be used again for the next.
static _Atomic int song = 1;
static uint64_t span_ns = 10 * NSEC_PER_MSEC;

void daw_hear_mix(float *out, uint32_t n, int64_t out_ns); // hear_mac.c
static void daw_midi_forget(void);

static OSStatus pull(void *ctx, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts,
                     UInt32 bus, UInt32 n, AudioBufferList *io) {
  (void)ctx; (void)flags; (void)bus;
  float *out = (float *)io->mBuffers[0].mData;
  uint64_t r = atomic_load_explicit(&ring_r, memory_order_relaxed);
  // When the first of these frames will be heard.
  int64_t ns = 0;
  if (ts->mFlags & kAudioTimeStampHostTimeValid) {
    ns = (int64_t)AudioConvertHostTimeToNanos(ts->mHostTime) + atomic_load_explicit(&output_ns, memory_order_relaxed);
    atomic_store_explicit(&heard_from, ns - (int64_t)((double)r * 1e9 / rate), memory_order_relaxed);
  }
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
  daw_hear_mix(out, n, ns);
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

static uint32_t device_frames(AudioObjectID id, AudioObjectPropertySelector what, AudioObjectPropertyScope scope) {
  AudioObjectPropertyAddress at = {what, scope, kAudioObjectPropertyElementMain};
  UInt32 v = 0, size = sizeof v;
  return AudioObjectGetPropertyData(id, &at, 0, NULL, &size, &v) ? 0 : v;
}

// Runs once at the start, and again whenever the output moves to another device.
static void measure_output(void *ctx, AudioUnit u, AudioUnitPropertyID prop, AudioUnitScope scope, AudioUnitElement el) {
  (void)ctx; (void)prop; (void)scope; (void)el;
  AudioDeviceID dev = 0;
  UInt32 size = sizeof dev;
  if (AudioUnitGetProperty(u, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &dev, &size)) return;
  AudioObjectPropertyAddress at = {kAudioDevicePropertyNominalSampleRate, kAudioObjectPropertyScopeGlobal,
                                   kAudioObjectPropertyElementMain};
  Float64 hz = 0;
  size = sizeof hz;
  if (AudioObjectGetPropertyData(dev, &at, 0, NULL, &size, &hz) || hz <= 0) return;
  uint32_t frames = device_frames(dev, kAudioDevicePropertyLatency, kAudioObjectPropertyScopeOutput);
  AudioStreamID stream = 0;
  at = (AudioObjectPropertyAddress){kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput,
                                    kAudioObjectPropertyElementMain};
  size = sizeof stream;
  // Room for one stream only; the first is the one we play through.
  if (!AudioObjectGetPropertyData(dev, &at, 0, NULL, &size, &stream) && size)
    frames += device_frames(stream, kAudioStreamPropertyLatency, kAudioObjectPropertyScopeGlobal);
  atomic_store(&output_ns, (int64_t)(frames * 1e9 / hz));
}

// Call on the engine thread: it also gives that thread real-time priority.
// Returns 0, or the failing OSStatus.
int32_t daw_audio_start(uint32_t sample_rate, uint32_t latency_frames) {
  if (unit) return 0;
  if (latency_frames < 128) latency_frames = 128;
  if (latency_frames > RING_FRAMES / 2) latency_frames = RING_FRAMES / 2;
  target_frames = latency_frames;
  rate = sample_rate;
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
  // A smaller hardware buffer is a preference: keep going if the device refuses it. It doesn't cut into what
  // is queued for the engine's sake, but whoever listens to themselves waits for it twice.
  UInt32 hw = latency_frames / 4;
  AudioUnitSetProperty(unit, kAudioDevicePropertyBufferFrameSize, kAudioUnitScope_Global, 0, &hw, sizeof hw);
  e = AudioUnitSetProperty(unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &f, sizeof f);
  if (!e) e = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &cb, sizeof cb);
  if (!e) e = AudioUnitInitialize(unit);
  if (!e) {
    AudioUnitAddPropertyListener(unit, kAudioOutputUnitProperty_CurrentDevice, measure_output, NULL);
    measure_output(NULL, unit, 0, 0, 0);
  }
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

// Another input or output was chosen, or the song that is open hasn't asked yet. See `daw_devices_moved`.
static _Atomic int devices_moved = 1;

// Makes everything ready for another song after daw_audio_stop. Call it once the engine thread and its
// helpers have ended, and nothing is listening to the input: they are the other ends of these queues.
void daw_reset(void) {
  jobs_init();
  while (!dispatch_semaphore_wait(job_ready, DISPATCH_TIME_NOW)) {}
  while (!dispatch_semaphore_wait(jobs_done, DISPATCH_TIME_NOW)) {}
  atomic_store(&jobs, 0);
  atomic_store(&jobs_left, 0);
  atomic_store(&helpers, 0);
  atomic_fetch_add(&song, 1);
  atomic_store(&ring_w, 0);
  atomic_store(&ring_r, 0);
  atomic_store(&heard_from, 0);
  atomic_store(&cmds.r, atomic_load(&cmds.w));
  atomic_store(&takes.r, atomic_load(&takes.w));
  for (uint32_t i = 0; i < TEL_SLOTS; i++) atomic_store(&tel[i], 0);
  // CoreMIDI may be adding a note right now, so only the reading end moves.
  daw_midi_forget();
  atomic_store(&stopping, 0);
  // The next song hasn't asked which input there is yet.
  atomic_store(&devices_moved, 1);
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
  if (joined != atomic_load(&song)) {
    joined = atomic_load(&song);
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

static int32_t lane_push(Lane *l, uint64_t word) {
  uint64_t w = atomic_load_explicit(&l->w, memory_order_relaxed);
  if (w - atomic_load_explicit(&l->r, memory_order_acquire) >= CMD_CAP) return 0;
  l->words[w & (CMD_CAP - 1)] = word;
  atomic_store_explicit(&l->w, w + 1, memory_order_release);
  return 1;
}

static uint64_t lane_pop(Lane *l) {
  uint64_t r = atomic_load_explicit(&l->r, memory_order_relaxed);
  if (r == atomic_load_explicit(&l->w, memory_order_acquire)) return 0;
  uint64_t word = l->words[r & (CMD_CAP - 1)];
  atomic_store_explicit(&l->r, r + 1, memory_order_release);
  return word;
}

// Commands go from the UI thread to the engine thread, and recorded notes come back the same way.
// A push returns 1 = queued, 0 = full. A pop returns 0 when empty: no valid command encodes to 0.
int32_t daw_cmd_push(uint64_t word) { return lane_push(&cmds, word); }
uint64_t daw_cmd_pop(void) { return lane_pop(&cmds); }
int32_t daw_take_push(uint64_t word) { return lane_push(&takes, word); }
uint64_t daw_take_pop(void) { return lane_pop(&takes); }

// Engine thread. How many frames before the next one written the speakers were at host time `ns`.
static uint32_t lag_at(int64_t ns) {
  int64_t from = atomic_load_explicit(&heard_from, memory_order_relaxed);
  if (!from) return 0;
  double lag = (double)atomic_load_explicit(&ring_w, memory_order_relaxed) - (double)(ns - from) * rate / 1e9;
  // Two seconds is more than any device; past that, a timestamp is wrong.
  return lag < 0 ? 0 : lag > 2 * rate ? 0 : (uint32_t)lag;
}

uint32_t daw_lag(void) { return lag_at((int64_t)AudioConvertHostTimeToNanos(AudioGetCurrentHostTime())); }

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
static struct { uint32_t msg; int64_t ns; } notes[MIDI_CAP];
static _Atomic uint64_t note_w, note_r;
// Set when a message was dropped or a source went away: a note-off may never come.
static _Atomic int notes_lost;

// Where each controller's knob or slider is, by `channel * 128 + number`. A knob can send hundreds of messages
// a second, so these keep apart from the notes. Only the latest position matters, so there is no queue to fill
// up: `turn_new` has a bit for each one that has news, and `turn_any` a bit for each of its words that isn't 0.
static _Atomic uint8_t turn_at[2048];
static _Atomic uint32_t turn_new[64];
static _Atomic uint64_t turn_any;
// The engine thread's place in them: the word it is in, and that word's bits still to hand out.
static uint32_t turn_word, turn_bits;

// The controllers that a song can learn. `can_learn` in engine/macros.blood says why not the others.
static int can_learn(uint32_t cc) {
  return cc < 120 && cc != 64 && cc != 0 && cc != 32 && cc != 6 && cc != 38 && !(cc >= 96 && cc <= 101);
}

static void turn_put(uint32_t which, uint8_t at) {
  atomic_store_explicit(&turn_at[which], at, memory_order_relaxed);
  // The bits in this order, so that whoever sees the last one finds the others.
  atomic_fetch_or_explicit(&turn_new[which / 32], 1u << which % 32, memory_order_release);
  atomic_fetch_or_explicit(&turn_any, 1ull << which / 32, memory_order_release);
}

// Engine thread. A controller that has moved, as `1 << 31 | which << 8 | position`, or 0 if none has. One that
// moved more than once since the last look comes once, where it is now.
uint32_t daw_turn_pop(void) {
  while (!turn_bits) {
    uint64_t any = atomic_load_explicit(&turn_any, memory_order_acquire);
    if (!any) return 0;
    turn_word = (uint32_t)__builtin_ctzll(any);
    atomic_fetch_and_explicit(&turn_any, ~(1ull << turn_word), memory_order_acq_rel);
    turn_bits = atomic_exchange_explicit(&turn_new[turn_word], 0, memory_order_acq_rel);
  }
  uint32_t which = turn_word * 32 + (uint32_t)__builtin_ctz(turn_bits);
  turn_bits &= turn_bits - 1;
  return 1u << 31 | which << 8 | atomic_load_explicit(&turn_at[which], memory_order_relaxed);
}

// Drops notes and moves that nobody took.
static void daw_midi_forget(void) {
  while (daw_turn_pop()) {}
  atomic_store(&note_r, atomic_load(&note_w));
  atomic_store(&notes_lost, 0);
}

static MIDIClientRef midi_client;
static MIDIPortRef midi_port;
// The sources we are connected to. CoreMIDI chooses the thread that reports changes, hence the lock.
static pthread_mutex_t sources_lock = PTHREAD_MUTEX_INITIALIZER;
static MIDIEndpointRef sources[SOURCES_MAX];
static _Atomic uint32_t source_count;

// CoreMIDI's receiving thread. Queues the messages the engine uses from a run of Universal MIDI
// Packets, and drops the rest, so a keyboard's clock can't crowd out its notes. `when` is the host
// time they were played.
static void midi_take(const uint32_t *ump, size_t n, uint64_t when) {
  int64_t ns = (int64_t)AudioConvertHostTimeToNanos(when);
  // Words in a packet, by its type: the top four bits.
  static const uint8_t LEN[16] = {1, 1, 1, 2, 2, 4, 1, 1, 2, 2, 2, 3, 3, 4, 4, 4};
  for (size_t i = 0; i < n; i += LEN[ump[i] >> 28]) {
    uint32_t msg = ump[i] & 0xFFFFFF, op = msg >> 20, cc = (msg >> 8) & 127;
    if (ump[i] >> 28 != 2) continue;
    if (op == 11 && can_learn(cc)) turn_put((msg >> 16 & 15) * 128 + cc, msg & 127);
    // Controllers: 64 is the sustain pedal, 120 and 123 stop every note.
    if (op != 8 && op != 9 && !(op == 11 && (cc == 64 || cc == 120 || cc == 123))) continue;
    uint64_t w = atomic_load_explicit(&note_w, memory_order_relaxed);
    if (w - atomic_load_explicit(&note_r, memory_order_acquire) >= MIDI_CAP) {
      atomic_store_explicit(&notes_lost, 1, memory_order_release);
      continue;
    }
    notes[w & (MIDI_CAP - 1)].msg = msg;
    notes[w & (MIDI_CAP - 1)].ns = ns;
    atomic_store_explicit(&note_w, w + 1, memory_order_release);
  }
}

// Stands in for a keyboard, played right now.
void daw_midi_feed(const uint32_t *ump, size_t n) { midi_take(ump, n, AudioGetCurrentHostTime()); }

// Engine thread. The message, below how many frames ago the player was hearing when they played it:
// `lag << 32 | message`. 0 = empty (every message has a nonzero status).
uint64_t daw_midi_pop(void) {
  uint64_t r = atomic_load_explicit(&note_r, memory_order_relaxed);
  if (r == atomic_load_explicit(&note_w, memory_order_acquire)) {
    if (!atomic_load_explicit(&notes_lost, memory_order_relaxed)) return 0;
    return atomic_exchange_explicit(&notes_lost, 0, memory_order_acq_rel) ? MIDI_ALL_OFF : 0;
  }
  uint64_t msg = notes[r & (MIDI_CAP - 1)].msg | (uint64_t)lag_at(notes[r & (MIDI_CAP - 1)].ns) << 32;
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
  OSStatus e = MIDIClientCreateWithBlock(CFSTR("Osso"), &midi_client, ^(const MIDINotification *m) {
    (void)m;
    if (midi_port) midi_scan();
  });
  if (e) return e;
  e = MIDIInputPortCreateWithProtocol(midi_client, CFSTR("In"), kMIDIProtocol_1_0, &midi_port,
                                      ^(const MIDIEventList *list, void *src) {
    (void)src;
    const MIDIEventPacket *p = &list->packet[0];
    for (UInt32 i = 0; i < list->numPackets; i++) {
      // A source may leave the time out, meaning now.
      midi_take(p->words, p->wordCount, p->timeStamp ? p->timeStamp : AudioGetCurrentHostTime());
      p = MIDIEventPacketNext(p);
    }
  });
  if (e) return e;
  midi_scan();
  return 0;
}

// How many MIDI sources are connected.
uint32_t daw_midi_sources(void) { return atomic_load(&source_count); }

// Sound from the input, as interleaved stereo at our rate. AudioQueue does the converting. Ten seconds,
// because the UI thread empties it and can be held up by a menu.
#define IN_FRAMES (1u << 19) // power of two
#define IN_CHUNK 512u
#define IN_BUFFERS 8u
#define UNSET INT64_MIN
static float in_ring[IN_FRAMES * 2];
static _Atomic uint64_t in_w, in_r;
static AudioQueueRef in_queue;
static uint32_t in_channels = 1;
static int in_pretend;
// How long sound takes to get from the input to CoreAudio's timestamp.
static int64_t input_ns;
// When the song reached the start of the take, in host time as it was heard, and how many frames of
// input came before that.
static _Atomic int64_t mark_ns = UNSET, in_lead = UNSET;

// The input's thread. `ns` is when the first of these frames was heard.
static void in_take(const float *x, uint32_t n, uint32_t channels, int64_t ns) {
  uint64_t w = atomic_load_explicit(&in_w, memory_order_relaxed);
  int64_t mark = atomic_load_explicit(&mark_ns, memory_order_acquire);
  // Worked out once, near the mark, so the two devices' clocks have no time to drift apart.
  if (mark != UNSET && atomic_load_explicit(&in_lead, memory_order_relaxed) == UNSET) {
    double lead = (double)(mark - (ns - input_ns)) * rate / 1e9;
    atomic_store_explicit(&in_lead, (int64_t)w + (int64_t)(lead < 0 ? lead - 0.5 : lead + 0.5), memory_order_release);
  }
  uint64_t room_left = IN_FRAMES - (w - atomic_load_explicit(&in_r, memory_order_acquire));
  if (n > room_left) n = (uint32_t)room_left;
  for (uint32_t i = 0; i < n; i++) {
    uint32_t at = (uint32_t)((w + i) & (IN_FRAMES - 1)) * 2;
    in_ring[at] = x[i * channels];
    in_ring[at + 1] = x[i * channels + (channels > 1)];
  }
  atomic_store_explicit(&in_w, w + n, memory_order_release);
}

static void in_ready(void *ctx, AudioQueueRef q, AudioQueueBufferRef b, const AudioTimeStamp *ts, UInt32 packets,
                     const AudioStreamPacketDescription *desc) {
  (void)ctx; (void)packets; (void)desc;
  uint32_t n = b->mAudioDataByteSize / (4 * in_channels);
  int64_t ns = ts->mFlags & kAudioTimeStampHostTimeValid
                   ? (int64_t)AudioConvertHostTimeToNanos(ts->mHostTime)
                   : (int64_t)AudioConvertHostTimeToNanos(AudioGetCurrentHostTime()) - (int64_t)(n * 1e9 / rate);
  if (n) in_take((const float *)b->mAudioData, n, in_channels, ns);
  AudioQueueEnqueueBuffer(q, b, 0, NULL);
}

// UI thread. Makes daw_in_start open nothing, so that tests can use daw_in_feed without a microphone.
void daw_in_pretend(void) { in_pretend = 1; }

// Stands in for the input. `ns` is the host time of the first frame, or negative to end now.
void daw_in_feed(const float *lr, size_t samples, int64_t ns) {
  uint32_t n = (uint32_t)(samples / 2);
  if (ns < 0) ns = (int64_t)AudioConvertHostTimeToNanos(AudioGetCurrentHostTime()) - (int64_t)(n * 1e9 / rate);
  in_take(lr, n, 2, ns);
}

int32_t daw_mic_allowed(void); // panel_mac.m

void daw_in_stop(void) {
  if (!in_queue) return;
  // Waits for the callback to finish, so nothing writes to the ring after this.
  AudioQueueStop(in_queue, true);
  AudioQueueDispose(in_queue, true);
  in_queue = NULL;
}

// How long an input takes to hand over sound, in nanoseconds, on top of what its timestamps say. Also
// whether to take one channel from it or two, and its own rate, which is left alone if it can't be read.
int64_t daw_input_facts(AudioDeviceID dev, uint32_t *channels, double *hz) {
  AudioObjectPropertyAddress at = {kAudioDevicePropertyStreams, kAudioObjectPropertyScopeInput, kAudioObjectPropertyElementMain};
  AudioStreamID stream = 0;
  UInt32 size = sizeof stream;
  uint32_t frames = device_frames(dev, kAudioDevicePropertyLatency, kAudioObjectPropertyScopeInput);
  *channels = 1;
  if (AudioObjectGetPropertyData(dev, &at, 0, NULL, &size, &stream) || !size) return 0;
  frames += device_frames(stream, kAudioStreamPropertyLatency, kAudioObjectPropertyScopeGlobal);
  AudioStreamBasicDescription own = {0};
  at = (AudioObjectPropertyAddress){kAudioStreamPropertyVirtualFormat, kAudioObjectPropertyScopeGlobal,
                                    kAudioObjectPropertyElementMain};
  size = sizeof own;
  if (AudioObjectGetPropertyData(stream, &at, 0, NULL, &size, &own)) return 0;
  if (own.mChannelsPerFrame > 1) *channels = 2;
  if (own.mSampleRate <= 0) return 0;
  *hz = own.mSampleRate;
  return (int64_t)(frames * 1e9 / own.mSampleRate);
}

// Which input is chosen, and what the output is, for the window to show. This opens nothing, so it needs no
// permission. Asking macOS can take a while just after a device came or went, so that is only done after a change.
static char pretend_name[256] = "Test input";
static uint32_t pretend_bluetooth;

static OSStatus devices_changed(AudioObjectID id, UInt32 n, const AudioObjectPropertyAddress *at, void *ctx) {
  (void)id; (void)n; (void)at; (void)ctx;
  atomic_store(&devices_moved, 1);
  return noErr;
}

static AudioDeviceID default_device(AudioObjectPropertySelector which) {
  return device_frames(kAudioObjectSystemObject, which, kAudioObjectPropertyScopeGlobal);
}

// UI thread. 1 if another input or output was chosen since the last time, and the first time for each song.
int32_t daw_devices_moved(void) {
  static int watching;
  if (!in_pretend && !watching) {
    watching = 1;
    AudioObjectPropertyAddress at = {kAudioHardwarePropertyDefaultInputDevice, kAudioObjectPropertyScopeGlobal,
                                     kAudioObjectPropertyElementMain};
    AudioObjectAddPropertyListener(kAudioObjectSystemObject, &at, devices_changed, NULL);
    at.mSelector = kAudioHardwarePropertyDefaultOutputDevice;
    AudioObjectAddPropertyListener(kAudioObjectSystemObject, &at, devices_changed, NULL);
  }
  return atomic_exchange(&devices_moved, 0);
}

// UI thread. The name of the default input, as UTF-8. Returns its length, or 0 if there is no input.
uint64_t daw_in_name(uint8_t *out, size_t room) {
  if (in_pretend) {
    size_t n = strlen(pretend_name);
    if (n > room) return 0;
    memcpy(out, pretend_name, n);
    return n;
  }
  AudioDeviceID dev = default_device(kAudioHardwarePropertyDefaultInputDevice);
  AudioObjectPropertyAddress at = {kAudioObjectPropertyName, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain};
  CFStringRef name = NULL;
  UInt32 size = sizeof name;
  if (!dev || AudioObjectGetPropertyData(dev, &at, 0, NULL, &size, &name) || !name) return 0;
  CFIndex n = 0;
  CFStringGetBytes(name, CFRangeMake(0, CFStringGetLength(name)), kCFStringEncodingUTF8, '?', false, out, (CFIndex)room, &n);
  CFRelease(name);
  return (uint64_t)n;
}

static uint32_t is_bluetooth(AudioDeviceID dev) {
  uint32_t by = device_frames(dev, kAudioDevicePropertyTransportType, kAudioObjectPropertyScopeGlobal);
  return by == kAudioDeviceTransportTypeBluetooth || by == kAudioDeviceTransportTypeBluetoothLE;
}

// UI thread. Which defaults are on Bluetooth: 1 = the input, 2 = the output, 3 = both.
uint32_t daw_bluetooth(void) {
  if (in_pretend) return pretend_bluetooth;
  return is_bluetooth(default_device(kAudioHardwarePropertyDefaultInputDevice)) |
         is_bluetooth(default_device(kAudioHardwarePropertyDefaultOutputDevice)) << 1;
}

// For tests, after daw_in_pretend: another input was chosen.
void daw_devices_pretend(const uint8_t *name, size_t n, uint32_t bluetooth) {
  if (n >= sizeof pretend_name) n = sizeof pretend_name - 1;
  memcpy(pretend_name, name, n);
  pretend_name[n] = 0;
  pretend_bluetooth = bluetooth;
  atomic_store(&devices_moved, 1);
}

int32_t daw_mic_status(void); // panel_mac.m

// UI thread, on demand. Do not open a stream or interrupt a take.
int32_t daw_in_check(void) {
  AudioObjectPropertyAddress at = {kAudioHardwarePropertyDefaultInputDevice, kAudioObjectPropertyScopeGlobal,
                                   kAudioObjectPropertyElementMain};
  AudioDeviceID dev = 0;
  UInt32 size = sizeof dev;
  if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &at, 0, NULL, &size, &dev) || !dev) return 1;
  return daw_mic_status();
}

// UI thread. Starts listening to the default input, afresh. Returns 0, or 1 = no input, 2 = the user hasn't
// allowed it, 3 = the system is asking them now, or a failing OSStatus.
int32_t daw_in_start(void) {
  daw_in_stop();
  atomic_store(&in_r, 0);
  atomic_store(&in_w, 0);
  atomic_store(&in_lead, UNSET);
  atomic_store(&mark_ns, UNSET);
  input_ns = 0;
  if (in_pretend) return 0;
  AudioObjectPropertyAddress at = {kAudioHardwarePropertyDefaultInputDevice, kAudioObjectPropertyScopeGlobal,
                                   kAudioObjectPropertyElementMain};
  AudioDeviceID dev = 0;
  UInt32 size = sizeof dev;
  if (AudioObjectGetPropertyData(kAudioObjectSystemObject, &at, 0, NULL, &size, &dev) || !dev) return 1;
  int32_t allowed = daw_mic_allowed();
  if (allowed) return allowed;

  double hz = 0;
  input_ns = daw_input_facts(dev, &in_channels, &hz);
  AudioStreamBasicDescription f = {0};
  f.mSampleRate = rate;
  f.mFormatID = kAudioFormatLinearPCM;
  f.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked;
  f.mBytesPerPacket = f.mBytesPerFrame = 4 * in_channels;
  f.mFramesPerPacket = 1;
  f.mChannelsPerFrame = in_channels;
  f.mBitsPerChannel = 32;
  OSStatus e = AudioQueueNewInput(&f, in_ready, NULL, NULL, NULL, 0, &in_queue);
  if (e) { in_queue = NULL; return e; }
  for (uint32_t i = 0; i < IN_BUFFERS && !e; i++) {
    AudioQueueBufferRef b;
    e = AudioQueueAllocateBuffer(in_queue, IN_CHUNK * f.mBytesPerFrame, &b);
    if (!e) e = AudioQueueEnqueueBuffer(in_queue, b, 0, NULL);
  }
  if (!e) e = AudioQueueStart(in_queue, NULL);
  if (e) daw_in_stop();
  return e;
}

// UI thread. Takes what has come in, up to what fits in `lr`. Returns the number of frames.
uint32_t daw_in_read(float *lr, size_t samples) {
  uint64_t r = atomic_load_explicit(&in_r, memory_order_relaxed);
  uint64_t have = atomic_load_explicit(&in_w, memory_order_acquire) - r;
  uint32_t n = (uint32_t)(have < samples / 2 ? have : samples / 2);
  for (uint32_t i = 0; i < n; i++) {
    uint32_t at = (uint32_t)((r + i) & (IN_FRAMES - 1)) * 2;
    lr[i * 2] = in_ring[at];
    lr[i * 2 + 1] = in_ring[at + 1];
  }
  atomic_store_explicit(&in_r, r + n, memory_order_release);
  return n;
}

// Engine thread. The take starts `frame` frames after the next one written. Without an output, frames
// count as heard one after another from time 0.
void daw_mark(uint32_t frame) {
  double at = (double)(atomic_load_explicit(&ring_w, memory_order_relaxed) + frame);
  atomic_store_explicit(&mark_ns, atomic_load_explicit(&heard_from, memory_order_relaxed) + (int64_t)(at * 1e9 / rate),
                        memory_order_release);
}

// How many frames of input came before the mark: negative if the input started late, and INT64_MIN
// until some has come in after it.
int64_t daw_in_lead(void) { return atomic_load_explicit(&in_lead, memory_order_acquire); }
