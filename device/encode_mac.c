// Makes compressed sound with macOS's own encoder. One thread at a time, and one file at a time: `daw_encode_open`,
// then `daw_encode_write` until all of the sound is in, then `daw_encode_finish`, which says how long the file is,
// then `daw_encode_read`, and `daw_encode_close`, whatever the others returned. Nothing here touches the disk.
#include <AudioToolbox/AudioToolbox.h>
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

static struct {
  uint8_t *bytes;
  size_t len, cap;
  AudioFileID file;
  ExtAudioFileRef sound;
} out;

enum { CHUNK = 4096 };

// Makes the file at least `len` long, with zeros in what is new.
static bool grow(size_t len) {
  if (len <= out.len) return true;
  if (len > out.cap) {
    size_t cap = out.cap ? out.cap : 1 << 20;
    while (cap < len) cap *= 2;
    uint8_t *p = realloc(out.bytes, cap);
    if (!p) return false;
    out.bytes = p;
    out.cap = cap;
  }
  memset(out.bytes + out.len, 0, len - out.len);
  out.len = len;
  return true;
}

static OSStatus read_back(void *unused, SInt64 at, UInt32 want, void *to, UInt32 *got) {
  (void)unused;
  *got = 0;
  if (at < 0) return kAudioFilePositionError;
  if ((uint64_t)at >= out.len) return kAudioFileEndOfFileError;
  size_t n = out.len - (size_t)at;
  if (n > want) n = want;
  memcpy(to, out.bytes + at, n);
  *got = (UInt32)n;
  return noErr;
}

static OSStatus put(void *unused, SInt64 at, UInt32 n, const void *from, UInt32 *done) {
  (void)unused;
  *done = 0;
  if (at < 0) return kAudioFilePositionError;
  if (!grow((size_t)at + n)) return kAudioFileUnspecifiedError;
  memcpy(out.bytes + at, from, n);
  *done = n;
  return noErr;
}

static SInt64 count_bytes(void *unused) {
  (void)unused;
  return (SInt64)out.len;
}

static OSStatus set_size(void *unused, SInt64 n) {
  (void)unused;
  if (n < 0 || !grow((size_t)n)) return kAudioFileUnspecifiedError;
  out.len = (size_t)n;
  return noErr;
}

void daw_encode_close(void) {
  if (out.sound) ExtAudioFileDispose(out.sound);
  if (out.file) AudioFileClose(out.file);
  free(out.bytes);
  memset(&out, 0, sizeof out);
}

// Begins a stereo M4A file holding AAC at `rate` frames and about `bits` bits a second. Returns 0, or 1 if macOS
// won't make one.
int32_t daw_encode_open(uint32_t rate, uint32_t bits) {
  daw_encode_close();
  AudioStreamBasicDescription aac = {.mSampleRate = rate, .mFormatID = kAudioFormatMPEG4AAC, .mChannelsPerFrame = 2};
  UInt32 size = sizeof aac;
  if (AudioFormatGetProperty(kAudioFormatProperty_FormatInfo, 0, NULL, &size, &aac)) return 1;
  if (AudioFileInitializeWithCallbacks(&out, read_back, put, count_bytes, set_size, kAudioFileM4AType, &aac, 0, &out.file)) return 1;
  if (ExtAudioFileWrapAudioFileID(out.file, true, &out.sound)) return 1;
  AudioStreamBasicDescription pcm = {
      .mSampleRate = rate,
      .mFormatID = kAudioFormatLinearPCM,
      .mFormatFlags = kAudioFormatFlagsNativeFloatPacked,
      .mFramesPerPacket = 1,
      .mChannelsPerFrame = 2,
      .mBitsPerChannel = 32,
      .mBytesPerFrame = 8,
      .mBytesPerPacket = 8,
  };
  if (ExtAudioFileSetProperty(out.sound, kExtAudioFileProperty_ClientDataFormat, sizeof pcm, &pcm)) return 1;
  AudioConverterRef converter = NULL;
  size = sizeof converter;
  if (ExtAudioFileGetProperty(out.sound, kExtAudioFileProperty_AudioConverter, &size, &converter) || !converter) return 1;
  if (AudioConverterSetProperty(converter, kAudioConverterEncodeBitRate, sizeof bits, &bits)) return 1;
  // Tells the file that its converter has changed.
  CFArrayRef none = NULL;
  return ExtAudioFileSetProperty(out.sound, kExtAudioFileProperty_ConverterConfig, sizeof none, &none) ? 1 : 0;
}

// Adds interleaved stereo to the end. What goes past full scale is cut off there, as in a WAV file. Returns 0, or 1
// if it can't, or if a sample isn't a number.
int32_t daw_encode_write(const float *lr, size_t n) {
  if (!out.sound) return 1;
  float some[CHUNK * 2];
  for (size_t at = 0; at + 1 < n;) {
    size_t frames = (n - at) / 2;
    if (frames > CHUNK) frames = CHUNK;
    for (size_t i = 0; i < frames * 2; i++) {
      float x = lr[at + i];
      if (!isfinite(x)) return 1;
      some[i] = x > 1 ? 1 : x < -1 ? -1 : x;
    }
    AudioBufferList list = {1, {{2, (UInt32)(frames * 8), some}}};
    if (ExtAudioFileWrite(out.sound, (UInt32)frames, &list)) return 1;
    at += frames * 2;
  }
  return 0;
}

// Ends the file. Returns how many bytes it takes, or 0 if it couldn't be finished.
uint64_t daw_encode_finish(void) {
  if (!out.sound || !out.file) return 0;
  // The first writes what is still in the encoder, and the second the file's table of contents.
  OSStatus a = ExtAudioFileDispose(out.sound);
  OSStatus b = AudioFileClose(out.file);
  out.sound = NULL;
  out.file = NULL;
  return a || b ? 0 : out.len;
}

// Copies the finished file to `to`, as much as fits, and returns how much that is.
uint64_t daw_encode_read(uint8_t *to, size_t cap) {
  if (out.file) return 0;
  size_t n = out.len < cap ? out.len : cap;
  if (n) memcpy(to, out.bytes, n);
  return n;
}
