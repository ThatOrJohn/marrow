// Reads compressed sound with macOS's own decoders. Main thread only, and one file at a time: `daw_decode_open`,
// then `daw_decode_read` until it returns 0, then `daw_decode_close`, whatever the others returned.
#include <AudioToolbox/AudioToolbox.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

enum { DECODED = 0, DAMAGED = 1, ENCODING = 2, TOO_LONG = 3, UNKNOWN = 4 };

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
         encoding == kAudioFormatMPEG4AAC_HE_V2 || encoding == kAudioFormatAppleLossless ||
         encoding == kAudioFormatMPEGLayer3 || encoding == kAudioFormatFLAC || encoding == kAudioFormatLinearPCM;
}

// Which kind of file it is, going by its first bytes, or 0 if it is none of ours.
static AudioFileTypeID kind_of(const uint8_t *b, size_t len) {
  if (len >= 12 && !memcmp(b + 4, "ftyp", 4)) return kAudioFileM4AType;
  if (len >= 12 && !memcmp(b, "FORM", 4)) {
    if (!memcmp(b + 8, "AIFF", 4)) return kAudioFileAIFFType;
    return memcmp(b + 8, "AIFC", 4) ? 0 : kAudioFileAIFCType;
  }
  // A title, a cover and so on, and any zeros that keep room for more, can come before the sound.
  size_t at = 0;
  if (len >= 10 && !memcmp(b, "ID3", 3)) {
    at = 10 + ((size_t)(b[6] & 127) << 21 | (size_t)(b[7] & 127) << 14 | (size_t)(b[8] & 127) << 7 | (b[9] & 127));
    if (b[5] & 16) at += 10;
    while (at < len && !b[at]) at++;
    // Cut off before its sound. Nearly every file that starts this way is an MP3.
    if (at >= len) return kAudioFileMP3Type;
  }
  if (len < at + 4) return 0;
  b += at;
  if (!memcmp(b, "fLaC", 4)) return kAudioFileFLACType;
  // The other two start with eleven ones or more. Values that neither format uses rule out most other files.
  if (b[0] != 0xFF) return 0;
  if ((b[1] & 0xF6) == 0xF0) return (b[2] >> 2 & 15) < 13 ? kAudioFileAAC_ADTSType : 0;
  bool layer_3 = (b[1] & 0xE6) == 0xE2 && (b[1] >> 3 & 3) != 1;
  return layer_3 && b[2] >> 4 != 15 && (b[2] >> 2 & 3) != 3 ? kAudioFileMP3Type : 0;
}

static int32_t open_file(uint32_t *info, uint32_t seconds) {
  AudioFileTypeID kind = kind_of(in.bytes, in.len);
  if (!kind) return UNKNOWN;
  if (AudioFileOpenWithCallbacks(&in, read_bytes, NULL, count_bytes, NULL, kind, &in.file)) return DAMAGED;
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

// Copies the M4A, MP3, AIFF, FLAC or AAC file in `bytes` and gets ready to read it. Writes its sample rate and how
// many channels `daw_decode_read` gives to `info`. Returns 1 if it is damaged, 2 if its encoding isn't one of ours, 3
// if it is longer than `seconds`, which it finds out without decoding it, and 4 if it is some other kind of file.
int32_t daw_decode_open(const uint8_t *bytes, size_t len, uint32_t seconds, uint32_t *info, size_t count) {
  daw_decode_close();
  if (!len) return UNKNOWN;
  if (count < 2 || !(in.bytes = malloc(len))) return DAMAGED;
  memcpy(in.bytes, bytes, len);
  in.len = len;
  return open_file(info, seconds);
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
