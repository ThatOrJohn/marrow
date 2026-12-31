// A standalone macOS smoke test of the window buttons, dropped files and the export dialog's choices. It opens a window for a moment.
#import "../device/panel_mac.m"
#include <assert.h>
#include <stdio.h>

static void settle(void) { [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]]; }

// Each button is level with the top row, inside the window, and gets its own presses.
static void check(NSWindow *w) {
    NSView *frame = w.contentView.superview;
    for (NSWindowButton b = NSWindowCloseButton; b <= NSWindowZoomButton; ++b) {
        NSView *v = [w standardWindowButton:b];
        NSRect r = [v convertRect:v.bounds toView:nil];
        NSPoint mid = NSMakePoint(NSMidX(r), NSMidY(r));
        assert(fabs(w.frame.size.height - mid.y - MIDDLE) <= 0.5);
        // The Home button starts 80 points in.
        assert(NSMinX(r) >= 0 && NSMaxX(r) <= 70);
        NSView *hit = [frame hitTest:[frame convertPoint:mid fromView:nil]];
        assert(hit == v || [hit isDescendantOf:v]);
    }
    // The top row, across all of its height, still belongs to the page.
    for (CGFloat y = 15; y <= 45; y += 5) {
        for (CGFloat x = 82; x < w.frame.size.width - 14; x += 90) {
            NSView *hit = [frame hitTest:[frame convertPoint:NSMakePoint(x, w.frame.size.height - y) fromView:nil]];
            assert([hit isDescendantOf:w.contentView]);
        }
    }
}

// Stands in for a drag from Finder.
@interface FakeDrag : NSObject
@property(strong) NSPasteboard *draggingPasteboard;
@property NSPoint draggingLocation;
@end
@implementation FakeDrag
@end

// A file dropped on the window comes out with its place, once. Text is turned away.
static void check_drops(NSWindow *w) {
    OssoDrops *drops = nil;
    for (NSView *v in w.contentView.subviews) if ([v isKindOfClass:OssoDrops.class]) { assert(!drops); drops = (OssoDrops *)v; }
    // Under the rest of the page, and as large as it is, however the window has been resized.
    assert(drops && w.contentView.subviews.firstObject == drops && NSEqualRects(drops.frame, w.contentView.bounds));
    uint8_t path[4096];
    float at[3];
    FakeDrag *drag = [FakeDrag new];
    id<NSDraggingInfo> info = (id)drag;
    drag.draggingPasteboard = [NSPasteboard pasteboardWithUniqueName];
    [drag.draggingPasteboard writeObjects:@[ @"just some words" ]];
    assert([drops draggingEntered:info] == NSDragOperationNone && ![drops performDragOperation:info] && !daw_dropped(path, sizeof path, at, 3));
    [drag.draggingPasteboard clearContents];
    [drag.draggingPasteboard writeObjects:@[ [NSURL fileURLWithPath:@"/tmp/Größe 1.wav"], [NSURL fileURLWithPath:@"/tmp/2.wav"] ]];
    drag.draggingLocation = NSMakePoint(300, w.contentView.bounds.size.height - 120);
    assert(!daw_dragging(at, 3) && [drops draggingEntered:info] == NSDragOperationCopy);
    assert(daw_dragging(at, 3) && at[0] == 300 && at[1] == 120 && at[2] == 2);
    [drops draggingExited:info];
    assert(!daw_dragging(at, 3));
    assert([drops draggingUpdated:info] == NSDragOperationCopy && daw_dragging(at, 3) && [drops performDragOperation:info]);
    // Letting go ends the drag.
    assert(!daw_dragging(at, 3));
    uint64_t n = daw_dropped(path, sizeof path, at, 3);
    NSString *got = [[NSString alloc] initWithBytes:path length:n encoding:NSUTF8StringEncoding];
    assert([got.precomposedStringWithCanonicalMapping isEqual:@"/tmp/Größe 1.wav"]);
    assert(at[0] == 300 && at[1] == 120 && at[2] == 2);
    assert(!daw_dropped(path, sizeof path, at, 3));
    [drag.draggingPasteboard releaseGlobally];
}

// Choosing a kind of file changes the end of the name that the export dialog gives. The dialog itself stays shut.
static void check_export(void) {
    NSSavePanel *p = [NSSavePanel savePanel];
    p.allowedContentTypes = @[ UTTypeWAV ];
    NSPopUpButton *kind = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    NSPopUpButton *level = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    NSView *choices = export_choices(p, kind, level);
    [choices layoutSubtreeIfNeeded];
    assert(kind.frame.size.width > 200 && level.frame.size.width > 200);
    for (NSInteger tag = 1; tag >= 0; --tag) {
        [kind selectItemWithTag:tag];
        [kind sendAction:kind.action to:kind.target];
        assert([p.allowedContentTypes.firstObject.preferredFilenameExtension isEqual:tag ? @"m4a" : @"wav"]);
    }
    assert(level.selectedTag == 0 && level.numberOfItems == 32);
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSApp.activationPolicy = NSApplicationActivationPolicyAccessory;
        daw_catch_opens();
        [NSApp finishLaunching];
        NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable |
                                  NSWindowStyleMaskResizable | NSWindowStyleMaskFullSizeContentView;
        NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(80, 80, 1184, 812) styleMask:style backing:NSBackingStoreBuffered defer:NO];
        w.releasedWhenClosed = NO;
        w.titlebarAppearsTransparent = YES;
        w.titleVisibility = NSWindowTitleHidden;
        // Stands for the page that the UI library draws.
        NSView *page = [[NSView alloc] initWithFrame:w.contentView.bounds];
        page.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        [w.contentView addSubview:page];
        [w orderFront:nil];
        [w update];
        settle();
        check(w);
        for (int i = 0; i < 12; ++i) {
            [w setContentSize:NSMakeSize(1184 + 20 * (i % 7), 812 + 9 * (i % 5))];
            check(w);
        }
        w.title = @"Another song";
        w.documentEdited = YES;
        [w update];
        settle();
        check(w);
        check_drops(w);
        // Any other window keeps its buttons where macOS puts them.
        NSWindow *plain = [[NSWindow alloc] initWithContentRect:NSMakeRect(80, 80, 400, 300) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
        plain.releasedWhenClosed = NO;
        NSRect was = [plain standardWindowButton:NSWindowCloseButton].frame;
        [plain update];
        assert(NSEqualRects(was, [plain standardWindowButton:NSWindowCloseButton].frame));
        [w close];
        check_export();
        puts("Window tests passed.");
    }
}
