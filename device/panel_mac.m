// The parts of macOS that only speak Objective-C: choosing a file, and permission to use the microphone.
#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Main thread. Asks for a WAV file and waits. Writes its path to `path` and returns the length, or 0
// if there is none.
uint64_t daw_pick_wav(uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSOpenPanel *p = [NSOpenPanel openPanel];
    p.allowedContentTypes = @[ UTTypeWAV ];
    p.message = @"Choose a WAV file";
    p.prompt = @"Import";
    if ([p runModal] != NSModalResponseOK || !p.URL.path) return 0;
    const char *s = p.URL.path.UTF8String;
    size_t n = strlen(s);
    if (n > cap) return 0;
    memcpy(path, s, n);
    return n;
  }
}

// 0 = go ahead, 2 = the user or their settings say no, 3 = the system is asking them now.
int32_t daw_mic_allowed(void) {
  switch ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio]) {
    case AVAuthorizationStatusAuthorized: return 0;
    case AVAuthorizationStatusNotDetermined:
      [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL ok) { (void)ok; }];
      return 3;
    default: return 2;
  }
}
