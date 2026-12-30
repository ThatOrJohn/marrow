// A standalone macOS smoke test of the window buttons. It opens a window for a moment.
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
        // Any other window keeps its buttons where macOS puts them.
        NSWindow *plain = [[NSWindow alloc] initWithContentRect:NSMakeRect(80, 80, 400, 300) styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable backing:NSBackingStoreBuffered defer:NO];
        plain.releasedWhenClosed = NO;
        NSRect was = [plain standardWindowButton:NSWindowCloseButton].frame;
        [plain update];
        assert(NSEqualRects(was, [plain standardWindowButton:NSWindowCloseButton].frame));
        [w close];
        puts("Window button test passed.");
    }
}
