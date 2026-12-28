// A standalone macOS smoke test. No output device, microphone or user songs.
#import "../device/menus_mac.m"
#import "../device/au_mac.m"
#include <assert.h>

static void pressKey(OssoParameterSlider *slider, unichar key, NSEventModifierFlags flags) {
    NSString *text = [NSString stringWithCharacters:&key length:1];
    [slider keyDown:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:flags timestamp:0 windowNumber:slider.window.windowNumber context:nil
        characters:text charactersIgnoringModifiers:text isARepeat:NO keyCode:0]];
}

// The element VoiceOver reaches, which is not the slider view itself.
static id spoken(OssoParameterSlider *slider) {
    return NSAccessibilityUnignoredDescendant(slider);
}

static void click(NSView *view) {
    NSPoint at = [view convertPoint:NSMakePoint(NSMidX(view.bounds), NSMidY(view.bounds)) toView:nil];
    NSEvent *(^mouse)(NSEventType) = ^(NSEventType type) {
        return [NSEvent mouseEventWithType:type location:at modifierFlags:0
            timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:view.window.windowNumber
            context:nil eventNumber:0 clickCount:1 pressure:1];
    };
    // Slider tracking blocks until it sees the release.
    [NSApp postEvent:mouse(NSEventTypeLeftMouseUp) atStart:NO];
    [view.window sendEvent:mouse(NSEventTypeLeftMouseDown)];
}

static void pressTab(NSWindow *window, BOOL back) {
    NSString *text = back ? @"\x19" : @"\t";
    [window sendEvent:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:back ? NSEventModifierFlagShift : 0 timestamp:0 windowNumber:window.windowNumber
        context:nil characters:text charactersIgnoringModifiers:text isARepeat:NO keyCode:48]];
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        OssoParameterSlider *choice = [OssoParameterSlider new];
        choice.readout = [NSTextField labelWithString:@""];
        choice.suffix = @"";
        choice.parameterUnit = kAudioUnitParameterUnit_Indexed;
        choice.maxValue = 4;
        choice.doubleValue = 2;
        pressKey(choice, NSLeftArrowFunctionKey, NSEventModifierFlagOption);
        assert(choice.doubleValue == 1);
        choice.parameterUnit = kAudioUnitParameterUnit_Boolean;
        choice.maxValue = 1;
        assert([spoken(choice) accessibilityPerformDecrement]);
        assert([[spoken(choice) accessibilityValueDescription] isEqual:@"Off"]);
        pressKey(choice, NSUpArrowFunctionKey, 0);
        assert([[spoken(choice) accessibilityValueDescription] isEqual:@"On"]);

        NSApp.mainMenu = [NSMenu new];
        for (NSString *title in @[@"Osso", @"Edit", @"View", @"Window"])
            [NSApp.mainMenu addItemWithTitle:title action:nil keyEquivalent:@""];
        assert(daw_menu_next(7) == 0);
        assert([NSApp.mainMenu itemWithTitle:@"Arrange"].submenu != nil);
        NSMenuItem *duplicate = [tracks itemWithTag:12];
        assert(duplicate.enabled);
        [actions choose:duplicate];
        assert(daw_menu_next(7) == 12);
        assert(daw_menu_next(1) == 0);
        assert(!duplicate.enabled && ![tracks itemWithTag:18].enabled);
        assert(daw_menu_next(3) == 0);
        assert(!duplicate.enabled && [tracks itemWithTag:18].enabled);
        [actions choose:[[NSApp.mainMenu itemWithTitle:@"Mix"].submenu itemWithTag:36]];
        assert(daw_menu_next(1) == 36);
        assert(daw_menu_next(0) == 0);
        assert(![tracks itemWithTag:18].enabled);

        AudioComponentDescription d = {kAudioUnitType_Effect, kAudioUnitSubType_LowPassFilter,
                                       kAudioUnitManufacturer_Apple, 0, 0};
        AudioComponent component = AudioComponentFindNext(NULL, &d);
        assert(component);
        NSString *suite = NSUUID.UUID.UUIDString;
        NSUserDefaults *prefs = [[NSUserDefaults alloc] initWithSuiteName:suite];
        NSButton *load = [NSButton new];
        OssoAUBrowser *browser = [[OssoAUBrowser alloc] initWithButton:load preferences:prefs];
        NSMenuItem *lowPass = nil;
        for (NSMenuItem *item in browser.effects)
            if ([item.representedObject pointerValue] == component) lowPass = item;
        assert(lowPass);
        browser.search.stringValue = suite;
        [NSNotificationCenter.defaultCenter postNotificationName:NSControlTextDidChangeNotification object:browser.search];
        assert(!load.enabled && !browser.favorite.enabled && !browser.picker.enabled);
        browser.search.stringValue = lowPass.title.lowercaseString;
        [NSNotificationCenter.defaultCenter postNotificationName:NSControlTextDidChangeNotification object:browser.search];
        assert(load.enabled && [browser.picker.itemArray containsObject:lowPass]);
        [browser.picker selectItem:lowPass];
        [browser.favorite performClick:nil];
        assert(browser.picker.selectedItem == lowPass);
        assert([browser.favorite.title isEqual:@"Remove Favorite"]);
        browser = [[OssoAUBrowser alloc] initWithButton:load preferences:prefs];
        [browser.only performClick:nil];
        assert(browser.picker.numberOfItems == 1 && load.enabled);
        assert([browser.picker.selectedItem.representedObject pointerValue] == component);
        [browser.favorite performClick:nil];
        assert(!load.enabled && !browser.favorite.enabled);
        [browser.only performClick:nil];
        assert(load.enabled && browser.picker.numberOfItems == browser.effects.count);
        [prefs removePersistentDomainForName:suite];

        swapIn(createInsert(component), createInsert(component));
        assert(live && bounce);
        Insert *original = live;
        dispatch_async(dispatch_get_main_queue(), ^{
            assert(NSApp.modalWindow);
            [NSApp stopModalWithCode:NSAlertSecondButtonReturn];
        });
        uint8_t message[256];
        assert(daw_au_action(33, message, sizeof message) == 0 && live == original);
        // Exercise the actual modal sheet without committing the preview.
        AudioUnitParameterValue cutoff;
        assert(!AudioUnitGetParameter(live->unit, kLowPassParam_CutoffFrequency, 0, 0, &cutoff));
        __block BOOL checked = NO;
        dispatch_async(dispatch_get_main_queue(), ^{
            NSWindow *sheet = NSApp.modalWindow;
            NSMutableArray *pending = [NSMutableArray arrayWithObject:sheet.contentView];
            while (pending.count) {
                NSView *view = pending.lastObject;
                [pending removeLastObject];
                [pending addObjectsFromArray:view.subviews];
                if (![view isKindOfClass:OssoParameterSlider.class]) continue;
                OssoParameterSlider *slider = (OssoParameterSlider *)view;
                if (slider.tag != kLowPassParam_CutoffFrequency) continue;
                assert([slider.readout.stringValue hasSuffix:@" Hz"]);
                assert([[spoken(slider) accessibilityLabel] length]);
                [sheet makeFirstResponder:nil];
                for (int i = 0; i < 8 && sheet.firstResponder != slider; ++i) [sheet selectNextKeyView:nil];
                assert(sheet.firstResponder == slider);
                [sheet makeFirstResponder:nil];
                click(slider);
                assert(sheet.firstResponder == slider);
                slider.floatValue = 1234;
                assert([slider sendAction:slider.action to:slider.target]);
                assert([slider.readout.stringValue isEqual:@"1234 Hz"]);
                assert([[spoken(slider) accessibilityValueDescription] isEqual:@"1234 Hz"]);
                assert([[spoken(slider) accessibilityHelp] containsString:@"Option"]);
                double step = (slider.maxValue - slider.minValue) / 100;
                pressKey(slider, NSRightArrowFunctionKey, 0);
                assert(fabs(slider.doubleValue - 1234 - step) < 0.001);
                pressKey(slider, NSDownArrowFunctionKey, NSEventModifierFlagOption);
                assert(fabs(slider.doubleValue - 1234 - 0.9 * step) < 0.001);
                assert([[spoken(slider) accessibilityValueDescription] isEqual:slider.readout.stringValue]);
                pressKey(slider, '0', 0);
                assert(slider.floatValue == slider.factoryValue);
                slider.doubleValue = slider.maxValue;
                assert([spoken(slider) accessibilityPerformIncrement] && slider.doubleValue == slider.maxValue);
                slider.floatValue = 1234;
                assert([spoken(slider) accessibilityPerformIncrement]);
                assert(fabs(slider.doubleValue - 1234 - step) < 0.001);
                assert([spoken(slider) accessibilityPerformDecrement] && slider.doubleValue < slider.maxValue);
                checked = YES;
            }
            [NSApp stopModalWithCode:NSAlertSecondButtonReturn];
        });
        assert(!configure(live, bounce, @"Low Pass Test") && checked);
        AudioUnitParameterValue after;
        assert(!AudioUnitGetParameter(live->unit, kLowPassParam_CutoffFrequency, 0, 0, &after));
        assert(after == cutoff);
        // Tab reaches every slider in a list too long to show at once, and scrolls to it.
        d.componentSubType = kAudioUnitSubType_GraphicEQ;
        Insert *eq = createInsert(AudioComponentFindNext(NULL, &d));
        assert(eq);
        checked = NO;
        dispatch_async(dispatch_get_main_queue(), ^{
            NSWindow *sheet = NSApp.modalWindow;
            NSMutableSet *all = [NSMutableSet set], *reached = [NSMutableSet set];
            NSMutableArray *pending = [NSMutableArray arrayWithObject:sheet.contentView];
            while (pending.count) {
                NSView *view = pending.lastObject;
                [pending removeLastObject];
                [pending addObjectsFromArray:view.subviews];
                if ([view isKindOfClass:OssoParameterSlider.class]) [all addObject:view];
            }
            assert(all.count > 10);
            // Two extra stops for the buttons, which join in when Keyboard navigation is on.
            for (NSUInteger i = 0; i < all.count + 2; ++i) {
                NSView *view = (NSView *)sheet.firstResponder;
                if ([all containsObject:view]) {
                    [reached addObject:view];
                    assert(NSContainsRect(view.superview.visibleRect, view.frame));
                }
                pressTab(sheet, NO);
            }
            assert([reached isEqual:all]);
            [reached removeAllObjects];
            NSView *bottom = all.anyObject;
            for (NSView *view in all) if (view.frame.origin.y < bottom.frame.origin.y) bottom = view;
            [sheet makeFirstResponder:bottom];
            for (NSUInteger i = 0; i < all.count; ++i) {
                if ([all containsObject:sheet.firstResponder]) [reached addObject:sheet.firstResponder];
                pressTab(sheet, YES);
            }
            assert([reached isEqual:all]);
            checked = YES;
            [NSApp stopModalWithCode:NSAlertSecondButtonReturn];
        });
        assert(!configure(eq, eq, @"Graphic EQ Test") && checked);
        dispose(eq);
        float x[128] = {1,1}, y[128] = {1,1};
        assert(daw_au_render(x, 128, 0) == 0 && daw_au_render(y, 128, 1) == 0);
        assert(x[0] != 1 && x[0] != 0);
        for (int i = 0; i < 128; ++i) assert(fabsf(x[i] - y[i]) < 0.00001f);
        atomic_store(&bypass, true);
        x[0] = 1;
        assert(daw_au_render(x, 128, 0) == 0 && x[0] == 1);
        swapIn(NULL, NULL);
        puts("Native menu and Apple Audio Unit tests passed.");
    }
}
