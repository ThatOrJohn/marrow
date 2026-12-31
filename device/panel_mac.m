// The parts of macOS that only speak Objective-C: choosing files, songs opened from Finder, sounds dropped on the
// window, and permission to use the microphone.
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

// Changes the kind of file that an export makes, and with it the end of the name in the dialog.
@interface OssoFileKind : NSObject
@property(weak) NSSavePanel *panel;
@end
@implementation OssoFileKind
- (void)choose:(NSPopUpButton *)b {
  // `UTTypeMPEG4Audio` would call it .mp4.
  UTType *m4a = [UTType typeWithFilenameExtension:@"m4a"] ?: UTTypeMPEG4Audio;
  self.panel.allowedContentTypes = @[ b.selectedTag == 1 ? m4a : UTTypeWAV ];
}
@end

static NSStackView *labelled(NSString *name, NSView *control) {
  NSTextField *label = [NSTextField labelWithString:name];
  label.alignment = NSTextAlignmentRight;
  [label.widthAnchor constraintEqualToConstant:70].active = YES;
  [control.widthAnchor constraintEqualToConstant:270].active = YES;
  NSStackView *row = [NSStackView stackViewWithViews:@[ label, control ]];
  row.orientation = NSUserInterfaceLayoutOrientationHorizontal;
  return row;
}

// What an export's dialog asks besides a name. `kind` and `level` are the two choices in it.
static NSView *export_choices(NSSavePanel *p, NSPopUpButton *kind, NSPopUpButton *level) {
  // A button doesn't keep what it tells about a choice.
  static OssoFileKind *chooser;
  if (!chooser) chooser = [OssoFileKind new];
  chooser.panel = p;
  [kind addItemWithTitle:@"WAV, full quality"];
  [kind addItemWithTitle:@"M4A, much smaller to send"];
  kind.lastItem.tag = 1;
  kind.accessibilityLabel = @"File type";
  kind.toolTip = @"Both play almost anywhere. An M4A file is about a ninth of the size. Keep a WAV for other music programs.";
  kind.target = chooser;
  kind.action = @selector(choose:);
  [level addItemWithTitle:@"Keep mix level"];
  for (NSInteger n = 6; n <= 36; n++) {
    [level addItemWithTitle:[NSString stringWithFormat:@"−%ld LUFS", (long)n]];
    level.lastItem.tag = n;
  }
  level.accessibilityLabel = @"Loudness";
  level.toolTip = @"Targets keep true peaks below −1 dBTP. Keep mix level leaves the master unchanged.";
  NSStackView *rows = [NSStackView stackViewWithViews:@[ labelled(@"File type", kind), labelled(@"Loudness", level) ]];
  rows.orientation = NSUserInterfaceLayoutOrientationVertical;
  rows.spacing = 6;
  rows.edgeInsets = NSEdgeInsetsMake(10, 14, 10, 14);
  rows.frame = NSMakeRect(0, 0, 390, 76);
  return rows;
}

// Main thread. Asks where to put a WAV or M4A file of the song, and suggests calling it `name`. Its loudness goes to
// `target`: a number of LUFS below zero, or 0 to leave it. macOS itself asks before replacing a file.
uint64_t daw_name_export(const uint8_t *home, size_t home_len, const uint8_t *name, size_t name_len, uint8_t *path, size_t cap, uint8_t *target, size_t count) {
  @autoreleasepool {
    NSSavePanel *p = [NSSavePanel savePanel];
    p.directoryURL = folder_at(home, home_len);
    p.allowedContentTypes = @[ UTTypeWAV ];
    p.nameFieldStringValue = [[NSString alloc] initWithBytes:name length:name_len encoding:NSUTF8StringEncoding] ?: @"My song";
    p.nameFieldLabel = @"Name:";
    p.message = @"Export the song as a file that any music player can open";
    p.prompt = @"Export";
    NSPopUpButton *kind = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    NSPopUpButton *level = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    p.accessoryView = export_choices(p, kind, level);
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
// window, and a double-click zooms it. That strip is thinner than the top row of buttons, and knows nothing about
// them, so pressing Undo twice zoomed. A window that can't be moved does neither, so it is one while the pointer is
// on that row, and `mind_top_row` does both instead. The bare space around the row, in points, stays with macOS.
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

// Whether the pointer is on the row or right beside it, where macOS doesn't look after the window.
static BOOL on_top_row(NSWindow *w, NSPoint p) {
  CGFloat down = w.frame.size.height - p.y;
  return down > MARGIN && down <= 2 * MIDDLE && p.x > LIGHTS;
}

static void mind_title_bar(NSEvent *e) {
  NSWindow *w = e.window;
  if (!ours(w)) return;
  BOOL movable = !on_top_row(w, e.locationInWindow);
  if (w.movable != movable) w.movable = movable;
}

// What the page has under the pointer: nothing, something to press, or something with a use of its own for a drag.
enum { OVER_NOTHING, OVER_BUTTON, OVER_DRAG };
static uint32_t under_pointer = OVER_BUTTON;

// Main thread. The page says what is under the pointer, as one of those three.
void daw_pointer_over(uint32_t what) { under_pointer = what; }

// What a double-click on a title bar does, which is a choice in System Settings.
static void double_click_title(NSWindow *w) {
  NSString *does = [NSUserDefaults.standardUserDefaults stringForKey:@"AppleActionOnDoubleClick"];
  if ([does isEqual:@"None"]) return;
  if ([does isEqual:@"Minimize"]) [w performMiniaturize:nil];
  // There is no public call for Fill, and zooming comes closest.
  else [w performZoom:nil];
}

// Makes the top row work like the toolbar of any Mac window. Dragging it moves the window, by a button too, and
// a double-click between the buttons zooms. The page gets every press, so a plain click is a click. Returns what the
// page should still see of the event.
static NSEvent *mind_top_row(NSEvent *e) {
  // The press that may become a drag, and whether it and the one before were on nothing.
  static NSEvent *press;
  static BOOL bare, bare_before;
  // How far a press on a button may slip and still be a click, in points.
  static const CGFloat SLIP = 4;
  NSWindow *w = e.window;
  if (e.type == NSEventTypeLeftMouseDown) {
    press = nil;
    if (!ours(w) || w.styleMask & NSWindowStyleMaskFullScreen || !on_top_row(w, e.locationInWindow)) {
      bare = NO;
      return e;
    }
    // Home opens another page, so the second of two quick clicks on it can land on nothing.
    bare_before = e.clickCount > 1 && bare;
    bare = under_pointer == OVER_NOTHING;
    press = e;
  } else if (e.type == NSEventTypeLeftMouseDragged && press && w == press.window) {
    NSPoint from = press.locationInWindow, to = e.locationInWindow;
    if (under_pointer == OVER_DRAG) {
      press = nil;
      return e;
    }
    if (!bare && hypot(to.x - from.x, to.y - from.y) < SLIP) return e;
    NSEvent *start = press;
    press = nil;
    bare = NO;
    // macOS keeps the release to itself, so the page gets one far away from the button, which doesn't click it.
    [NSApp postEvent:[NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:NSMakePoint(-100, -100) modifierFlags:0
                                       timestamp:e.timestamp windowNumber:w.windowNumber context:nil eventNumber:e.eventNumber
                                      clickCount:0 pressure:0]
             atStart:YES];
    // Until the pointer next moves over the row.
    w.movable = YES;
    [w performWindowDragWithEvent:start];
    return nil;
  } else if (e.type == NSEventTypeLeftMouseUp && press) {
    press = nil;
    if (e.clickCount == 2 && bare && bare_before) double_click_title(w);
  }
  return e;
}

// The first file last dropped on the window, where that was, and how many there were, until the window takes it. Main
// thread only.
static NSString *dropped;
static float dropped_at[3];
// The same for files that are still being dragged over it. No files means no drag.
static float over_at[3];

// Catches files dragged in from Finder. It lies under the page, across all of it. AppKit looks for a view that takes
// files wherever the pointer is, so it needs nothing drawn, and clicks and keys never come here.
@interface OssoDrops : NSView
@end
@implementation OssoDrops
- (NSView *)hitTest:(NSPoint)p { (void)p; return nil; }
- (NSArray<NSURL *> *)files:(id<NSDraggingInfo>)drag {
  return [drag.draggingPasteboard readObjectsForClasses:@[ NSURL.class ] options:@{NSPasteboardURLReadingFileURLsOnlyKey : @YES}];
}
// Notes where the drag is, or that there is none, and has the window look: it sleeps while nothing happens.
- (void)over:(id<NSDraggingInfo>)drag files:(NSUInteger)count {
  float now[3] = {0, 0, 0};
  if (count) {
    NSPoint p = [self convertPoint:drag.draggingLocation fromView:nil];
    now[0] = (float)p.x;
    now[1] = (float)(self.bounds.size.height - p.y);
    now[2] = (float)count;
  }
  if (!memcmp(now, over_at, sizeof now)) return;
  memcpy(over_at, now, sizeof now);
  [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0
                                  windowNumber:0 context:nil subtype:0 data1:0 data2:0]
           atStart:NO];
}
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)drag {
  NSUInteger count = [self files:drag].count;
  [self over:drag files:count];
  return count ? NSDragOperationCopy : NSDragOperationNone;
}
- (NSDragOperation)draggingUpdated:(id<NSDraggingInfo>)drag { return [self draggingEntered:drag]; }
- (void)draggingExited:(id<NSDraggingInfo>)drag { [self over:drag files:0]; }
- (void)draggingEnded:(id<NSDraggingInfo>)drag { [self over:drag files:0]; }
- (BOOL)performDragOperation:(id<NSDraggingInfo>)drag {
  NSArray<NSURL *> *files = [self files:drag];
  if (!files.count) return NO;
  [self over:drag files:files.count];
  dropped = files.firstObject.filePathURL.path;
  memcpy(dropped_at, over_at, sizeof dropped_at);
  [self over:drag files:0];
  return dropped != nil;
}
@end

// Main thread. Whether files are being dragged over the window: 1 with their place and number in `at`, as in
// `daw_dropped`, or 0.
uint64_t daw_dragging(float *at, size_t count) {
  if (over_at[2] == 0 || count < 3) return 0;
  memcpy(at, over_at, sizeof over_at);
  return 1;
}

// Main thread. Takes what was dropped: the path of the first file, and in `at` its place in points from the top left of
// the window and how many files there were. 0 if there is nothing.
uint64_t daw_dropped(uint8_t *path, size_t cap, float *at, size_t count) {
  if (!dropped || count < 3) return 0;
  NSString *p = dropped;
  dropped = nil;
  memcpy(at, dropped_at, sizeof dropped_at);
  return give(p, path, cap);
}

static void catch_drops(NSWindow *w) {
  static __weak OssoDrops *it;
  if (!ours(w) || (it && it.window == w)) return;
  OssoDrops *v = [[OssoDrops alloc] initWithFrame:w.contentView.bounds];
  v.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [v registerForDraggedTypes:@[ NSPasteboardTypeFileURL ]];
  // Under everything: the UI library sends keys elsewhere when something lies over its page.
  [w.contentView addSubview:v positioned:NSWindowBelow relativeTo:nil];
  it = v;
}

@interface DawOpens : NSObject
@end
@implementation DawOpens
- (void)ready:(NSNotification *)n {
  (void)n;
  [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskMouseMoved | NSEventMaskLeftMouseDown | NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp
                                        handler:^NSEvent *(NSEvent *e) {
                                          if (e.type == NSEventTypeMouseMoved || e.type == NSEventTypeLeftMouseDown) mind_title_bar(e);
                                          return mind_top_row(e);
                                        }];
  for (NSNotificationName name in @[ NSWindowDidUpdateNotification, NSWindowDidResizeNotification, NSWindowDidExitFullScreenNotification ])
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(level:) name:name object:nil];
  [NSAppleEventManager.sharedAppleEventManager setEventHandler:self
                                                   andSelector:@selector(open:reply:)
                                                 forEventClass:kCoreEventClass
                                                    andEventID:kAEOpenDocuments];
}
- (void)level:(NSNotification *)n {
  level_lights(n.object);
  catch_drops(n.object);
}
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

// Main thread, before the window opens. From then on, songs double-clicked in Finder wait in `daw_opened`, files
// dropped on the window wait in `daw_dropped`, and the top row of buttons moves the window.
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

// Main thread. Asks for a sound file and waits. Writes its path to `path` and returns the length, or 0
// if there is none.
uint64_t daw_pick_sound(uint8_t *path, size_t cap) {
  @autoreleasepool {
    NSOpenPanel *p = [NSOpenPanel openPanel];
    NSMutableArray<UTType *> *kinds = [@[ UTTypeWAV, UTTypeMPEG4Audio, UTTypeMP3, UTTypeAIFF ] mutableCopy];
    // macOS has no names in code for these.
    for (NSString *end in @[ @"aifc", @"flac", @"aac" ]) {
      UTType *t = [UTType typeWithFilenameExtension:end];
      if (t) [kinds addObject:t];
    }
    p.allowedContentTypes = kinds;
    p.message = @"Choose a sound file, such as a WAV, an MP3 or a voice memo";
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
