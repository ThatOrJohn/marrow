// CoreAudio output and the lock-free lanes between threads.
//
//   UI thread --commands--> engine thread --audio ring--> CoreAudio callback
//   UI thread <--telemetry (relaxed atomics)-- engine thread
//
// The callback only copies from the ring: no locks, no allocation, no Blood code. Every queue has
// one producer and one consumer.
#include <AudioToolbox/AudioToolbox.h>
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
  uint64_t span_ns = (uint64_t)latency_frames * NSEC_PER_SEC / sample_rate;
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

void daw_audio_stop(void) {
  atomic_store(&stopping, 1);
  if (unit) {
    AudioOutputUnitStop(unit);
    AudioUnitUninitialize(unit);
    AudioComponentInstanceDispose(unit);
    unit = NULL;
  }
  if (room) dispatch_semaphore_signal(room);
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
