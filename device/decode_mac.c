// Reads compressed sound with macOS's own decoders. Main thread only, and one file at a time: `daw_decode_open`,
// then `daw_decode_read` until it returns 0, then `daw_decode_close`, whatever the others returned.
#include <AudioToolbox/AudioToolbox.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

enum { DECODED = 0, DAMAGED = 1, ENCODING = 2, TOO_LONG = 3 };

static struct {
  uint8_t *bytes;
  size_t len;
  AudioFileID file;
  ExtAudioFileRef sound;
  float *mix;       // Where more than two channels are read, before they become one.
  uint32_t channels;
  SInt64 left;      // Frames that the file says are still to come.
} in;

enum { CHUNK = 4096 };

static OSStatus read_bytes(void *unused, SInt64 at, UInt32 want, void *out, UInt32 *got) {
  (void)unused;
  *got = 0;
  if (at < 0) return kAudioFilePositionError;
  if ((uint64_t)at >= in.len) return kAudioFileEndOfFileError;
  size_t n = in.len - (size_t)at;
  if (n > want) n = want;
  memcpy(out, in.bytes + at, n);
  *got = (UInt32)n;
  return noErr;
}

static SInt64 count_bytes(void *unused) {
  (void)unused;
  return (SInt64)in.len;
}

void daw_decode_close(void) {
  if (in.sound) ExtAudioFileDispose(in.sound);
  if (in.file) AudioFileClose(in.file);
  free(in.mix);
  free(in.bytes);
  memset(&in, 0, sizeof in);
}

// The encodings that are known to come out right. macOS can read more, and they can join once they are tested.
static bool known(UInt32 encoding) {
  return encoding == kAudioFormatMPEG4AAC || encoding == kAudioFormatMPEG4AAC_HE ||
         encoding == kAudioFormatMPEG4AAC_HE_V2 || encoding == kAudioFormatAppleLossless;
}

static int32_t open_m4a(uint32_t *info, uint32_t seconds) {
  if (AudioFileOpenWithCallbacks(&in, read_bytes, NULL, count_bytes, NULL, kAudioFileM4AType, &in.file)) return DAMAGED;
  AudioStreamBasicDescription f;
  UInt32 size = sizeof f;
  if (AudioFileGetProperty(in.file, kAudioFilePropertyDataFormat, &size, &f)) return DAMAGED;
  if (!known(f.mFormatID)) return ENCODING;
  if (ExtAudioFileWrapAudioFileID(in.file, false, &in.sound)) return ENCODING;
  size = sizeof f;
  if (ExtAudioFileGetProperty(in.sound, kExtAudioFileProperty_FileDataFormat, &size, &f)) return DAMAGED;
  if (f.mSampleRate < 1 || f.mSampleRate > 768000 || !f.mChannelsPerFrame || f.mChannelsPerFrame > 64) return DAMAGED;
  size = sizeof in.left;
  if (ExtAudioFileGetProperty(in.sound, kExtAudioFileProperty_FileLengthFrames, &size, &in.left) || in.left <= 0) return DAMAGED;
  if ((double)in.left > f.mSampleRate * seconds) return TOO_LONG;
  in.channels = f.mChannelsPerFrame;
  AudioStreamBasicDescription want = {
      .mSampleRate = f.mSampleRate,
      .mFormatID = kAudioFormatLinearPCM,
      .mFormatFlags = kAudioFormatFlagsNativeFloatPacked,
      .mFramesPerPacket = 1,
      .mChannelsPerFrame = in.channels,
      .mBitsPerChannel = 32,
      .mBytesPerFrame = 4 * in.channels,
      .mBytesPerPacket = 4 * in.channels,
  };
  if (ExtAudioFileSetProperty(in.sound, kExtAudioFileProperty_ClientDataFormat, sizeof want, &want)) return ENCODING;
  if (!(in.mix = malloc(CHUNK * want.mBytesPerFrame))) return DAMAGED;
  info[0] = (uint32_t)(f.mSampleRate + 0.5);
  info[1] = in.channels == 2 ? 2 : 1;
  return DECODED;
}

// Copies the M4A file in `bytes` and gets ready to read it. Writes its sample rate and how many channels
// `daw_decode_read` gives to `info`. Returns 1 if it is damaged or something else, 2 if its encoding isn't one
// of ours, and 3 if it is longer than `seconds`, which it finds out without decoding it.
int32_t daw_decode_open(const uint8_t *bytes, size_t len, uint32_t seconds, uint32_t *info, size_t count) {
  daw_decode_close();
  if (!len || count < 2 || !(in.bytes = malloc(len))) return DAMAGED;
  memcpy(in.bytes, bytes, len);
  in.len = len;
  return open_m4a(info, seconds);
}

// Fills `out` with as many frames as fit, one sample or two each, and returns how many. More than two channels
// are mixed down to one. 0 at the end, and -1 if the file is damaged or stops before it should.
int32_t daw_decode_read(float *out, size_t cap) {
  if (!in.sound) return -1;
  uint32_t give = in.channels == 2 ? 2 : 1;
  size_t room = cap / give;
  UInt32 n = room < CHUNK ? (UInt32)room : CHUNK;
  if (!n) return -1;
  AudioBufferList list = {1, {{in.channels, n * in.channels * 4, in.mix}}};
  if (ExtAudioFileRead(in.sound, &n, &list)) return -1;
  if (!n) return in.left > 0 ? -1 : 0;
  in.left -= n;
  if (in.channels <= 2) {
    memcpy(out, in.mix, n * give * sizeof(float));
    return (int32_t)n;
  }
  for (UInt32 i = 0; i < n; i++) {
    float sum = 0;
    for (uint32_t c = 0; c < in.channels; c++) sum += in.mix[i * in.channels + c];
    out[i] = sum / (float)in.channels;
  }
  return (int32_t)n;
}
