// A standalone macOS smoke test of the window buttons, the top row, dropped files and the export dialog's choices. It opens a window for a moment.
#import "../device/panel_mac.m"
#include <assert.h>
#import <objc/runtime.h>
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

static int drags, zooms;
static void count_drag(id w, SEL s, NSEvent *e) { (void)w; (void)s; assert(e.type == NSEventTypeLeftMouseDown && [w isMovable]); ++drags; }
static void count_zoom(id w, SEL s, id from) { (void)w; (void)s; (void)from; ++zooms; }

static NSEvent *mouse(NSWindow *w, NSEventType type, CGFloat x, CGFloat down, NSInteger clicks) {
    NSEvent *e = [NSEvent mouseEventWithType:type location:NSMakePoint(x, w.frame.size.height - down) modifierFlags:0 timestamp:0
                                windowNumber:w.windowNumber context:nil eventNumber:0 clickCount:clicks pressure:1];
    if (type == NSEventTypeLeftMouseDown) mind_title_bar(e);
    return mind_top_row(e);
}

// Presses, slips `by` points to the side and lets go. Returns whether that moved the window.
static BOOL slides(NSWindow *w, CGFloat x, CGFloat down, CGFloat by) {
    int was = drags;
    assert(mouse(w, NSEventTypeLeftMouseDown, x, down, 1));
    NSEvent *seen = mouse(w, NSEventTypeLeftMouseDragged, x + by, down, 1);
    // The page sees either the drag or, in its place, a release that clicks nothing.
    assert((drags > was) == !seen);
    if (!seen) {
        NSEvent *up = [NSApp nextEventMatchingMask:NSEventMaskLeftMouseUp untilDate:NSDate.distantPast inMode:NSDefaultRunLoopMode dequeue:YES];
        assert(up && up.window == w && up.locationInWindow.x < 0);
        // One drag is one move.
        assert(mouse(w, NSEventTypeLeftMouseDragged, x + 2 * by, down, 1) && drags == was + 1);
    }
    assert(mouse(w, NSEventTypeLeftMouseUp, x + by, down, 1));
    return drags > was;
}

static BOOL zooms_twice(NSWindow *w, uint32_t first, uint32_t second) {
    int was = zooms;
    for (NSInteger i = 1; i <= 2; ++i) {
        daw_pointer_over(i == 1 ? first : second);
        mouse(w, NSEventTypeLeftMouseDown, 400, MIDDLE, i);
        mouse(w, NSEventTypeLeftMouseUp, 400, MIDDLE, i);
    }
    return zooms > was;
}

// The top row moves and zooms the window as a toolbar does, and leaves its buttons and the tempo alone.
static void check_top_row(NSWindow *w) {
    Method drag = class_getInstanceMethod(NSWindow.class, @selector(performWindowDragWithEvent:));
    Method zoom = class_getInstanceMethod(NSWindow.class, @selector(performZoom:));
    IMP real_drag = method_setImplementation(drag, (IMP)count_drag), real_zoom = method_setImplementation(zoom, (IMP)count_zoom);
    // Only for this run of the test.
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{@"AppleActionOnDoubleClick" : @"Maximize"} forName:NSArgumentDomain];
    for (CGFloat down = 15; down <= 45; down += 10) {
        daw_pointer_over(OVER_NOTHING);
        assert(slides(w, 400, down, 1));
        daw_pointer_over(OVER_BUTTON);
        assert(!slides(w, 400, down, 2) && slides(w, 400, down, 6));
        daw_pointer_over(OVER_DRAG);
        assert(!slides(w, 400, down, 20));
    }
    // The page below, the edge above and the window's own buttons.
    daw_pointer_over(OVER_NOTHING);
    assert(!slides(w, 400, 100, 20) && !slides(w, 400, 5, 20) && !slides(w, 30, MIDDLE, 20));
    assert(zooms_twice(w, OVER_NOTHING, OVER_NOTHING));
    assert(!zooms_twice(w, OVER_BUTTON, OVER_BUTTON) && !zooms_twice(w, OVER_BUTTON, OVER_NOTHING));
    [NSUserDefaults.standardUserDefaults setVolatileDomain:@{@"AppleActionOnDoubleClick" : @"None"} forName:NSArgumentDomain];
    assert(!zooms_twice(w, OVER_NOTHING, OVER_NOTHING));
    method_setImplementation(drag, real_drag);
    method_setImplementation(zoom, real_zoom);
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
        check_top_row(w);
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
