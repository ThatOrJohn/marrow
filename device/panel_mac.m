// The parts of macOS that only speak Objective-C: choosing files, songs opened from Finder, and permission
// to use the microphone.
#import <AVFoundation/AVFoundation.h>
#import <AppKit/AppKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Copies a path out, and returns its length, or 0 if there is none or it doesn't fit.
static uint64_t give(NSString *s, uint8_t *path, size_t cap) {
  const char *c = s.UTF8String;
  size_t n = c ? strlen(c) : 0;
  if (n == 0 || n > cap) return 0;
  memcpy(path, c, n);
  return n;
}

static NSURL *folder_at(const uint8_t *home, size_t n) {
  NSString *s = [[NSString alloc] initWithBytes:home length:n encoding:NSUTF8StringEncoding];
  if (!s.length) return nil;
  [NSFileManager.defaultManager createDirectoryAtPath:s withIntermediateDirectories:YES attributes:nil error:nil];
  return [NSURL fileURLWithPath:s isDirectory:YES];
}

// Main thread. Asks which song to open, starting in the folder `home`. Songs are folders, but Finder shows
// them as files where Osso.app is installed, so both can be chosen.
uint64_t daw_pick_song(const uint8_t *home, size_t home_len, uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSOpenPanel *p = [NSOpenPanel openPanel];
    p.canChooseDirectories = YES;
    p.canChooseFiles = YES;
    p.directoryURL = folder_at(home, home_len);
    p.message = @"Choose a song, whose name ends in .osso or .marrow, or a MIDI file to make a new song from.";
    p.prompt = @"Open";
    return [p runModal] == NSModalResponseOK ? give(p.URL.path, path, cap) : 0;
  }
}

// Main thread. Asks for a MIDI file to make a song from.
uint64_t daw_pick_midi(uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSOpenPanel *p = [NSOpenPanel openPanel];
    UTType *mid = [UTType typeWithFilenameExtension:@"mid"], *midi = [UTType typeWithFilenameExtension:@"midi"];
    if (mid && midi) p.allowedContentTypes = @[ mid, midi ];
    p.message = @"Choose a MIDI file. Osso makes a new song from its notes, and leaves the file alone.";
    p.prompt = @"Choose";
    return [p runModal] == NSModalResponseOK ? give(p.URL.path, path, cap) : 0;
  }
}

// Main thread. Asks what to call a new song, and where to keep it. Suggests `name` if there is one.
uint64_t daw_name_song(const uint8_t *home, size_t home_len, const uint8_t *name, size_t name_len, uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSSavePanel *p = [NSSavePanel savePanel];
    p.directoryURL = folder_at(home, home_len);
    NSString *suggested = name_len ? [[NSString alloc] initWithBytes:name length:name_len encoding:NSUTF8StringEncoding] : nil;
    p.nameFieldStringValue = suggested ?: @"My song";
    p.nameFieldLabel = @"Name:";
    p.message = @"Name your new song";
    p.prompt = @"Create";
    return [p runModal] == NSModalResponseOK ? give(p.URL.path, path, cap) : 0;
  }
}

// Main thread. Asks what to call a copy of the song, and where to keep it. Suggests `name`.
uint64_t daw_name_copy(const uint8_t *home, size_t home_len, const uint8_t *name, size_t name_len, uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSSavePanel *p = [NSSavePanel savePanel];
    p.directoryURL = folder_at(home, home_len);
    p.nameFieldStringValue = [[NSString alloc] initWithBytes:name length:name_len encoding:NSUTF8StringEncoding] ?: @"My song";
    p.nameFieldLabel = @"Name:";
    p.message = @"Save this as a new song, and carry on in it. The one you had open stays as you last saved it.";
    p.prompt = @"Save";
    return [p runModal] == NSModalResponseOK ? give(p.URL.path, path, cap) : 0;
  }
}

// Main thread. Asks where to put a WAV file of the song, and suggests calling it `name`. macOS itself asks
// before replacing a file.
uint64_t daw_name_wav(const uint8_t *home, size_t home_len, const uint8_t *name, size_t name_len, uint8_t *path, size_t cap, uint8_t *target, size_t count) {
  @autoreleasepool {
    NSSavePanel *p = [NSSavePanel savePanel];
    p.directoryURL = folder_at(home, home_len);
    p.allowedContentTypes = @[ UTTypeWAV ];
    p.nameFieldStringValue = [[NSString alloc] initWithBytes:name length:name_len encoding:NSUTF8StringEncoding] ?: @"My song";
    p.nameFieldLabel = @"Name:";
    p.message = @"Export the song as a WAV file, which any music player can open";
    p.prompt = @"Export";
    NSPopUpButton *level = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0, 0, 230, 28) pullsDown:NO];
    [level addItemWithTitle:@"Keep mix level"];
    for (NSInteger n = 6; n <= 36; n++) {
      [level addItemWithTitle:[NSString stringWithFormat:@"−%ld LUFS", (long)n]];
      level.lastItem.tag = n;
    }
    level.accessibilityLabel = @"Loudness";
    level.toolTip = @"Targets keep true peaks below −1 dBTP. Keep mix level leaves the master unchanged.";
    NSStackView *row = [NSStackView stackViewWithViews:@[[NSTextField labelWithString:@"Loudness"], level]];
    row.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    row.frame = NSMakeRect(0, 0, 320, 36);
    p.accessoryView = row;
    if (!count || [p runModal] != NSModalResponseOK) return 0;
    target[0] = (uint8_t)level.selectedTag;
    return give(p.URL.path, path, cap);
  }
}

// Main thread. Asks where to put a MIDI file of the song's notes, and suggests calling it `name`. macOS itself
// asks before replacing a file.
uint64_t daw_name_midi(const uint8_t *home, size_t home_len, const uint8_t *name, size_t name_len, uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSSavePanel *p = [NSSavePanel savePanel];
    p.directoryURL = folder_at(home, home_len);
    UTType *mid = [UTType typeWithFilenameExtension:@"mid"];
    if (mid) p.allowedContentTypes = @[ mid ];
    NSString *song = [[NSString alloc] initWithBytes:name length:name_len encoding:NSUTF8StringEncoding] ?: @"My song";
    p.nameFieldStringValue = [song stringByAppendingPathExtension:@"mid"] ?: @"My song.mid";
    p.nameFieldLabel = @"Name:";
    p.message = @"Export the notes as a MIDI file, which other music programs can open";
    p.prompt = @"Export";
    return [p runModal] == NSModalResponseOK ? give(p.URL.path, path, cap) : 0;
  }
}

// The song that Finder last asked for, until the window takes it. Main thread only.
static NSString *asked_for;

// The window shows no title bar, but macOS still treats a strip along the top as one: a drag there moves the
// window, and a double-click zooms it. The top row of buttons reaches into that strip, so pressing Undo twice
// zoomed. A window that can't be moved does neither, so it is one while the pointer is on that row. The bare
// space around the row, in points, stays a title bar.
//
// `MIDDLE` is how far down the middle of that row is: `TRANSPORT_H` in app/view.blood, and the margin above it.
static const CGFloat MARGIN = 13, LIGHTS = 74, MIDDLE = 30;

// The app's own window, with the page drawn under its title bar. File dialogs are windows too, and look after
// themselves.
static BOOL ours(NSWindow *w) { return [w isMemberOfClass:NSWindow.class] && w.titlebarAppearsTransparent; }

// Puts the close, minimize and zoom buttons level with the top row. AppKit has no setting for it, and puts them
// back whenever it lays the title bar out, so this runs again after every resize and update. The bar around them
// grows as well, because a button outside it can't be pressed. In full screen they belong to macOS.
static void level_lights(NSWindow *w) {
  if (!ours(w) || w.styleMask & NSWindowStyleMaskFullScreen) return;
  NSView *close = [w standardWindowButton:NSWindowCloseButton], *bar = close.superview, *box = bar.superview;
  if (!box || box == w.contentView.superview) return;
  NSRect f = box.frame;
  CGFloat top = NSMaxY(box.superview.bounds);
  if (f.size.height != 2 * MIDDLE || NSMaxY(f) != top) {
    f.size.height = 2 * MIDDLE;
    f.origin.y = top - f.size.height;
    box.frame = f;
  }
  for (NSWindowButton b = NSWindowCloseButton; b <= NSWindowZoomButton; ++b) {
    NSView *v = [w standardWindowButton:b];
    NSPoint p = v.frame.origin;
    CGFloat y = NSMidY(v.superview.bounds) - v.frame.size.height / 2;
    if (v && fabs(p.y - y) > 0.25) [v setFrameOrigin:NSMakePoint(p.x, y)];
  }
}

static void mind_title_bar(NSEvent *e) {
  NSWindow *w = e.window;
  if (!ours(w)) return;
  NSPoint p = e.locationInWindow;
  BOOL strip = p.y >= MIN(NSMaxY(w.contentLayoutRect), w.frame.size.height - 2 * MIDDLE);
  BOOL bare = w.frame.size.height - p.y <= MARGIN || p.x <= LIGHTS;
  BOOL movable = !strip || bare;
  if (w.movable != movable) w.movable = movable;
}

@interface DawOpens : NSObject
@end
@implementation DawOpens
- (void)ready:(NSNotification *)n {
  (void)n;
  [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskMouseMoved | NSEventMaskLeftMouseDown
                                        handler:^NSEvent *(NSEvent *e) { mind_title_bar(e); return e; }];
  for (NSNotificationName name in @[ NSWindowDidUpdateNotification, NSWindowDidResizeNotification, NSWindowDidExitFullScreenNotification ])
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(level:) name:name object:nil];
  [NSAppleEventManager.sharedAppleEventManager setEventHandler:self
                                                   andSelector:@selector(open:reply:)
                                                 forEventClass:kCoreEventClass
                                                    andEventID:kAEOpenDocuments];
}
- (void)level:(NSNotification *)n { level_lights(n.object); }
- (void)open:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
  (void)reply;
  NSAppleEventDescriptor *files = [event paramDescriptorForKeyword:keyDirectObject];
  if (!files) return;
  // One thing comes by itself or as a list of one. There is only one window, so the last of several wins.
  NSAppleEventDescriptor *one = files.descriptorType == typeAEList ? [files descriptorAtIndex:files.numberOfItems] : files;
  NSString *p = one.fileURLValue.path;
  if (p) asked_for = p;
}
@end

// Main thread, before the window opens. From then on, songs double-clicked in Finder wait in `daw_opened`, and
// quick presses on the top row of buttons don't zoom the window.
void daw_catch_opens(void) {
  static DawOpens *it;
  if (it) return;
  it = [DawOpens new];
  // Any earlier, and AppKit would put its own handler in place of this one.
  [NSNotificationCenter.defaultCenter addObserver:it
                                         selector:@selector(ready:)
                                             name:NSApplicationWillFinishLaunchingNotification
                                           object:nil];
}

// Main thread. Takes the song that Finder asked for. 0 if there is none.
uint64_t daw_opened(uint8_t *path, size_t cap) {
  if (!asked_for) return 0;
  NSString *p = asked_for;
  asked_for = nil;
  return give(p, path, cap);
}

// Main thread. Asks for a WAV or M4A file and waits. Writes its path to `path` and returns the length, or 0
// if there is none.
uint64_t daw_pick_sound(uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSOpenPanel *p = [NSOpenPanel openPanel];
    p.allowedContentTypes = @[ UTTypeWAV, UTTypeMPEG4Audio ];
    p.message = @"Choose a WAV or M4A file, such as a voice memo";
    p.prompt = @"Import";
    return [p runModal] == NSModalResponseOK ? give(p.URL.path, path, cap) : 0;
  }
}

// Read-only. Opening Help must never trigger a permission prompt.
int32_t daw_mic_status(void) {
  switch ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio]) {
    case AVAuthorizationStatusAuthorized: return 0;
    case AVAuthorizationStatusNotDetermined: return 3;
    default: return 2;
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

// Moves a file or folder to the Trash, where the player can get it back. Returns 1, or 0 if it is still where it
// was. Only takes a full path, so that a test with a made-up folder can't reach a real one.
int32_t daw_trash(const uint8_t *path, size_t n) {
  @autoreleasepool {
    NSString *s = [[NSString alloc] initWithBytes:path length:n encoding:NSUTF8StringEncoding];
    if (![s hasPrefix:@"/"]) return 0;
    return [NSFileManager.defaultManager trashItemAtURL:[NSURL fileURLWithPath:s] resultingItemURL:nil error:nil] ? 1 : 0;
  }
}

// Main thread. Shows a file or folder in Finder, selected. Returns 1, or 0 if it isn't there. Only takes a full
// path, like `daw_trash`.
int32_t daw_reveal(const uint8_t *path, size_t n) {
  @autoreleasepool {
    NSString *s = [[NSString alloc] initWithBytes:path length:n encoding:NSUTF8StringEncoding];
    if (![s hasPrefix:@"/"] || ![NSFileManager.defaultManager fileExistsAtPath:s]) return 0;
    [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[ [NSURL fileURLWithPath:s] ]];
    return 1;
  }
}

// `alone` = tracks as they are before their buses, and not stems.
uint64_t daw_stem_folder(const uint8_t *home, size_t n, uint32_t alone, uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSOpenPanel *p = NSOpenPanel.openPanel;
    p.canChooseDirectories = YES;
    p.canChooseFiles = NO;
    p.directoryURL = folder_at(home, n);
    NSString *name = alone ? @"Tracks" : @"Stems";
    p.prompt = alone ? @"Export Tracks" : @"Export Stems";
    p.message = alone
        ? @"Choose where to put a new Tracks folder. It gets a file for every track, without the effects and level of its bus. If your buses change the sound, these files won't add up to your mix. Export Stems makes files that do."
        : @"Choose where to put a new Stems folder. Its files add up to your mix, as it is before the master. A bus with effects gets one file for all of its tracks.";
    if ([p runModal] != NSModalResponseOK) return 0;
    NSURL *url = [p.URL URLByAppendingPathComponent:name];
    for (int i = 2; [NSFileManager.defaultManager fileExistsAtPath:url.path]; ++i)
        url = [p.URL URLByAppendingPathComponent:[NSString stringWithFormat:@"%@ %d", name, i]];
    return give(url.path, path, cap);
  }
}
