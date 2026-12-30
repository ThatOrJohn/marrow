// Hearing the input while it plays: the microphone, mixed into the output by the output's own callback.
//
//   input callback --ring--> daw_hear_mix, in the output callback
//
// It skips the engine and its queue, which would add 11 ms. It is also apart from what is recorded, so
// nothing here can change a take. The two devices run on clocks of their own, often at different rates,
// so the reader resamples, and speeds up or slows down by a hair to keep the ring as empty as it safely can.
#include <AudioToolbox/AudioToolbox.h>
#include <CoreAudio/HostTime.h>
#include <math.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>

#define HEAR_FRAMES 16384u // power of two
#define HEAR_CHUNK 128u
#define HEAR_SLICE 4096u
#define OUT_RATE 48000.0
#define FADE (1.0f / 240.0f) // 5 ms

static float hear_ring[HEAR_FRAMES * 2];
static _Atomic uint64_t hear_w, hear_r;
// When frame 0 of the ring went into the microphone, or would have, in nanoseconds of host time.
static _Atomic int64_t hear_from;
static _Atomic double hear_hz = OUT_RATE;
static _Atomic int hear_on;
// Goes up with every start, so that the reader begins afresh.
static _Atomic uint32_t hear_gen;
// Which channels are heard: 0 = the first, 1 = the second, 2 = both.
static _Atomic uint32_t hear_which;
static _Atomic uint32_t hear_gaps;
static _Atomic float hear_ms = -1;
// The loudest it has been since the window last asked.
static _Atomic float hear_peak;
// The output is something the microphone would pick up again, and howl.
static _Atomic int speakers;
// The input was unplugged, changed its rate, or is no longer the one chosen in System Settings.
static _Atomic int hear_lost;

static AudioUnit hear_unit;
static AudioDeviceID hear_dev;
static uint32_t hear_channels;
static int64_t hear_input_ns;
static int hear_pretend;

int32_t daw_mic_allowed(void);                                                   // panel_mac.m
int64_t daw_input_facts(AudioDeviceID dev, uint32_t *channels, double *hz);      // device_mac.c

// The input's thread. `ns` is when the first of these frames went in.
static void hear_take(const float *x, uint32_t n, uint32_t channels, double hz, int64_t ns) {
  uint64_t w = atomic_load_explicit(&hear_w, memory_order_relaxed);
  uint32_t which = atomic_load_explicit(&hear_which, memory_order_relaxed);
  float top = atomic_load_explicit(&hear_peak, memory_order_relaxed);
  for (uint32_t i = 0; i < n; i++) {
    if (which != 1) top = fmaxf(top, fabsf(x[i * channels]));
    if (which != 0) top = fmaxf(top, fabsf(x[i * channels + (channels > 1)]));
  }
  atomic_store_explicit(&hear_peak, top, memory_order_relaxed);
  // Nobody is reading, or not fast enough: what is there already will do.
  if (w + n - atomic_load_explicit(&hear_r, memory_order_acquire) > HEAR_FRAMES) return;
  for (uint32_t i = 0; i < n; i++) {
    uint32_t at = (uint32_t)((w + i) & (HEAR_FRAMES - 1)) * 2;
    hear_ring[at] = x[i * channels];
    hear_ring[at + 1] = x[i * channels + (channels > 1)];
  }
  atomic_store_explicit(&hear_from, ns - (int64_t)((double)w * 1e9 / hz), memory_order_relaxed);
  atomic_store_explicit(&hear_w, w + n, memory_order_release);
}

static OSStatus hear_ready(void *ctx, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts, UInt32 bus, UInt32 n,
                           AudioBufferList *io) {
  (void)ctx; (void)io;
  static float x[HEAR_SLICE * 2];
  if (n > HEAR_SLICE) return noErr;
  AudioBufferList got = {1, {{hear_channels, n * 4 * hear_channels, x}}};
  OSStatus e = AudioUnitRender(hear_unit, flags, ts, bus, n, &got);
  if (e) return e;
  double hz = atomic_load_explicit(&hear_hz, memory_order_relaxed);
  int64_t ns = ts->mFlags & kAudioTimeStampHostTimeValid
                   ? (int64_t)AudioConvertHostTimeToNanos(ts->mHostTime)
                   : (int64_t)AudioConvertHostTimeToNanos(AudioGetCurrentHostTime()) - (int64_t)(n * 1e9 / hz);
  hear_take(x, n, hear_channels, hz, ns - hear_input_ns);
  return noErr;
}

// A smooth curve through four neighbours, `t` of the way from `b` to `c`.
static float between(float a, float b, float c, float d, float t) {
  float k1 = 0.5f * (c - a), k2 = a - 2.5f * b + 2.0f * c - 0.5f * d, k3 = 0.5f * (d - a) + 1.5f * (b - c);
  return ((k3 * t + k2) * t + k1) * t + b;
}

// The output callback. Adds the input to `n` frames that will be heard from `out_ns` on.
void daw_hear_mix(float *out, uint32_t n, int64_t out_ns) {
  // All of this belongs to the output callback.
  static uint32_t gen, most, margin;
  static double pos, fill, late;
  static float gain;
  static int primed;

  uint32_t now = atomic_load_explicit(&hear_gen, memory_order_acquire);
  uint64_t w = atomic_load_explicit(&hear_w, memory_order_acquire);
  int want = atomic_load_explicit(&hear_on, memory_order_relaxed);
  // Speakers get no fade: a howl grows faster than a click matters.
  if (now != gen || atomic_load_explicit(&speakers, memory_order_relaxed) || (!want && gain == 0)) {
    if (now != gen) { gen = now; most = 0; margin = HEAR_CHUNK; }
    primed = 0;
    gain = 0;
    pos = (double)w;
    atomic_store_explicit(&hear_r, w, memory_order_release);
    atomic_store_explicit(&hear_ms, -1, memory_order_relaxed);
    return;
  }
  double hz = atomic_load_explicit(&hear_hz, memory_order_relaxed), ratio = hz / OUT_RATE;
  if (n > most) most = n;
  // Enough for this callback, and for the input's next chunk to be late by `margin`.
  double target = ceil(most * ratio) + 3 + margin, have = (double)w - pos;
  if (!primed) {
    if (have < target) return;
    pos = (double)w - target;
    have = fill = target;
    primed = 1;
    late = 0;
  }
  // Slow enough to see past each chunk arriving, and never more than a thirtieth of a semitone out of tune.
  fill += (have - fill) * 0.01;
  double speed = ratio * (1 + fmax(-0.002, fmin(0.002, (fill - target) * 3e-5)));
  uint32_t play = n;
  int ending = 0;
  if (have - 3 < n * speed) {
    // Ran dry. Fade out over what is left, then start again with more in hand.
    play = have > 3 ? (uint32_t)((have - 3) / speed) : 0;
    ending = 1;
    if (margin < 1024) margin += HEAR_CHUNK / 2;
    atomic_fetch_add_explicit(&hear_gaps, 1, memory_order_relaxed);
  } else if (fill > 2 * target + 256) {
    // Far behind, after a stall. Catching up by speed alone would take too long.
    ending = 1;
  }
  if (out_ns) {
    double ms = (double)(out_ns - atomic_load_explicit(&hear_from, memory_order_relaxed) - (int64_t)(pos * 1e9 / hz)) / 1e6;
    late = late == 0 ? ms : late + (ms - late) * 0.02;
    atomic_store_explicit(&hear_ms, (float)late, memory_order_relaxed);
  }
  uint32_t which = atomic_load_explicit(&hear_which, memory_order_relaxed);
  float down = ending && play ? gain / (float)play : 0;
  for (uint32_t i = 0; i < play; i++) {
    uint64_t at = (uint64_t)pos;
    float t = (float)(pos - (double)at), y[2];
    for (uint32_t c = 0; c < 2; c++) {
      uint32_t from = which < 2 ? which : c;
#define AT(k) hear_ring[((at + (k)) & (HEAR_FRAMES - 1)) * 2 + from]
      y[c] = between(AT(HEAR_FRAMES - 1), AT(0), AT(1), AT(2), t);
#undef AT
    }
    if (ending) gain = fmaxf(gain - down, 0);
    else if (want) gain = fminf(gain + FADE, 1);
    else gain = fmaxf(gain - FADE, 0);
    out[i * 2] = fmaxf(-1, fminf(1, out[i * 2] + y[0] * gain));
    out[i * 2 + 1] = fmaxf(-1, fminf(1, out[i * 2 + 1] + y[1] * gain));
    pos += speed;
  }
  if (ending) { primed = 0; gain = 0; }
  // One behind, because the curve looks back a frame.
  atomic_store_explicit(&hear_r, pos >= 1 ? (uint64_t)pos - 1 : 0, memory_order_release);
}

static uint32_t ask(AudioObjectID id, AudioObjectPropertySelector what, AudioObjectPropertyScope scope) {
  AudioObjectPropertyAddress at = {what, scope, kAudioObjectPropertyElementMain};
  UInt32 v = 0, size = sizeof v;
  return AudioObjectGetPropertyData(id, &at, 0, NULL, &size, &v) ? 0 : v;
}

// Whether the output is a loudspeaker, as far as macOS can say. A screen or a television counts.
static void look_output(void) {
  if (hear_pretend) return;
  AudioDeviceID dev = ask(kAudioObjectSystemObject, kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal);
  uint32_t by = ask(dev, kAudioDevicePropertyTransportType, kAudioObjectPropertyScopeGlobal);
  int loud = by == kAudioDeviceTransportTypeHDMI || by == kAudioDeviceTransportTypeDisplayPort ||
             by == kAudioDeviceTransportTypeAirPlay ||
             (by == kAudioDeviceTransportTypeBuiltIn &&
              ask(dev, kAudioDevicePropertyDataSource, kAudioObjectPropertyScopeOutput) == 'ispk');
  atomic_store(&speakers, loud);
}

static OSStatus output_moved(AudioObjectID id, UInt32 n, const AudioObjectPropertyAddress *at, void *ctx) {
  (void)id; (void)n; (void)at; (void)ctx;
  look_output();
  return noErr;
}

static OSStatus input_moved(AudioObjectID id, UInt32 n, const AudioObjectPropertyAddress *at, void *ctx) {
  (void)id; (void)n; (void)at; (void)ctx;
  atomic_store(&hear_lost, 1);
  return noErr;
}

static const AudioObjectPropertyAddress RATE_AT = {kAudioDevicePropertyNominalSampleRate, kAudioObjectPropertyScopeGlobal,
                                                   kAudioObjectPropertyElementMain};

// UI thread. Waits out the fade, about 20 ms, so that switching off doesn't click.
void daw_hear_stop(void) {
  int was = atomic_exchange(&hear_on, 0);
  if (!hear_unit) return;
  if (was) usleep(20000);
  AudioObjectRemovePropertyListener(hear_dev, &RATE_AT, input_moved, NULL);
  AudioOutputUnitStop(hear_unit);
  AudioUnitUninitialize(hear_unit);
  AudioComponentInstanceDispose(hear_unit);
  hear_unit = NULL;
}

static OSStatus hear_open(double hz) {
  AudioComponentDescription d = {kAudioUnitType_Output, kAudioUnitSubType_HALOutput, kAudioUnitManufacturer_Apple, 0, 0};
  AudioComponent comp = AudioComponentFindNext(NULL, &d);
  if (!comp) return -1;
  OSStatus e = AudioComponentInstanceNew(comp, &hear_unit);
  if (e) { hear_unit = NULL; return e; }
  UInt32 yes = 1, no = 0, chunk = HEAR_CHUNK;
  // Bus 1 is the input, bus 0 the output.
  e = AudioUnitSetProperty(hear_unit, kAudioOutputUnitProperty_EnableIO, kAudioUnitScope_Input, 1, &yes, sizeof yes);
  if (!e) e = AudioUnitSetProperty(hear_unit, kAudioOutputUnitProperty_EnableIO, kAudioUnitScope_Output, 0, &no, sizeof no);
  if (!e) e = AudioUnitSetProperty(hear_unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &hear_dev, sizeof hear_dev);
  if (e) return e;
  // A preference, like the output's. Asking for what it has already could make a shared device skip.
  if (ask(hear_dev, kAudioDevicePropertyBufferFrameSize, kAudioObjectPropertyScopeGlobal) != chunk)
    AudioUnitSetProperty(hear_unit, kAudioDevicePropertyBufferFrameSize, kAudioUnitScope_Global, 0, &chunk, sizeof chunk);
  // This unit can't convert rates, so take the device's own.
  AudioStreamBasicDescription f = {0};
  f.mSampleRate = hz;
  f.mFormatID = kAudioFormatLinearPCM;
  f.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked;
  f.mBytesPerPacket = f.mBytesPerFrame = 4 * hear_channels;
  f.mFramesPerPacket = 1;
  f.mChannelsPerFrame = hear_channels;
  f.mBitsPerChannel = 32;
  AURenderCallbackStruct cb = {hear_ready, NULL};
  e = AudioUnitSetProperty(hear_unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, 1, &f, sizeof f);
  if (!e) e = AudioUnitSetProperty(hear_unit, kAudioOutputUnitProperty_SetInputCallback, kAudioUnitScope_Global, 0, &cb, sizeof cb);
  if (!e) e = AudioUnitInitialize(hear_unit);
  if (!e) e = AudioOutputUnitStart(hear_unit);
  return e;
}

// UI thread. Starts playing the default input through the output. Returns 0, or as daw_in_start does, or
// 4 = the output is speakers.
int32_t daw_hear_start(void) {
  static int watching;
  daw_hear_stop();
  atomic_store(&hear_lost, 0);
  if (!hear_pretend && !watching) {
    AudioObjectPropertyAddress in = {kAudioHardwarePropertyDefaultInputDevice, kAudioObjectPropertyScopeGlobal,
                                     kAudioObjectPropertyElementMain};
    AudioObjectPropertyAddress out = in;
    out.mSelector = kAudioHardwarePropertyDefaultOutputDevice;
    AudioObjectAddPropertyListener(kAudioObjectSystemObject, &in, input_moved, NULL);
    AudioObjectAddPropertyListener(kAudioObjectSystemObject, &out, output_moved, NULL);
    watching = 1;
  }
  look_output();
  if (atomic_load(&speakers)) return 4;
  if (!hear_pretend) {
    hear_dev = ask(kAudioObjectSystemObject, kAudioHardwarePropertyDefaultInputDevice, kAudioObjectPropertyScopeGlobal);
    if (!hear_dev) return 1;
    int32_t allowed = daw_mic_allowed();
    if (allowed) return allowed;
    double hz = OUT_RATE;
    hear_input_ns = daw_input_facts(hear_dev, &hear_channels, &hz);
    atomic_store(&hear_hz, hz);
  }
  atomic_fetch_add(&hear_gen, 1);
  if (!hear_pretend) {
    OSStatus e = hear_open(atomic_load(&hear_hz));
    if (e) { daw_hear_stop(); return e; }
    AudioObjectAddPropertyListener(hear_dev, &RATE_AT, input_moved, NULL);
  }
  atomic_store(&hear_on, 1);
  return 0;
}

// UI thread, now and then while it is on. 0 = fine, 1 = the input changed, so start again, 4 = the output
// is speakers now, and the input is already silent.
int32_t daw_hear_check(void) {
  look_output();
  return atomic_load(&speakers) ? 4 : atomic_load(&hear_lost) ? 1 : 0;
}

void daw_hear_pick(uint32_t which) { atomic_store_explicit(&hear_which, which, memory_order_relaxed); }

// Milliseconds from the microphone to the ear, including what both devices say they add. Negative if
// nothing is heard.
float daw_hear_delay(void) { return atomic_load_explicit(&hear_ms, memory_order_relaxed); }

// UI thread. The loudest the chosen channels have been since the last time, where 1 is as loud as a file can hold.
float daw_hear_peak(void) { return atomic_exchange_explicit(&hear_peak, 0, memory_order_relaxed); }

// How often it ran dry since the program began.
uint32_t daw_hear_gaps(void) { return atomic_load_explicit(&hear_gaps, memory_order_relaxed); }

// For tests, which open no devices: what the output is, input at a rate of its own, and the output callback.
void daw_hear_pretend(int32_t loud) {
  hear_pretend = 1;
  atomic_store(&speakers, loud);
}
void daw_hear_feed(const float *lr, size_t samples, double hz, int64_t ns) {
  atomic_store(&hear_hz, hz);
  hear_take(lr, (uint32_t)(samples / 2), 2, hz, ns);
}
void daw_hear_pull(float *lr, size_t samples, int64_t ns) { daw_hear_mix(lr, (uint32_t)(samples / 2), ns); }
