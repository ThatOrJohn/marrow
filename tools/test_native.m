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

static float cutoffOf(Insert *fx) {
    AudioUnitParameterValue value = 0;
    assert(!AudioUnitGetParameter(fx->unit, kLowPassParam_CutoffFrequency, 0, 0, &value));
    return value;
}

// The master effect goes into a song and comes back, or says why it can't.
static void testSaving(AudioComponent component) {
    uint8_t message[4096];
    assert(daw_au_action(35, message, sizeof message) && daw_au_state(NULL, 0) == 0);
    swapIn(createInsert(component), createInsert(component));
    selectedName = @"Low Pass";
    AudioUnitSetParameter(live->unit, kLowPassParam_CutoffFrequency, 0, 0, 432, 0);
    AudioUnitSetParameter(bounce->unit, kLowPassParam_CutoffFrequency, 0, 0, 432, 0);
    float before[1024] = {1, 1}, after[1024] = {1, 1};
    assert(!daw_au_render(before, 1024, 1));
    // Bypassing saves the insert, settings and all.
    assert(daw_au_action(34, message, sizeof message));
    size_t size = daw_au_state(NULL, 0);
    NSMutableData *saved = [NSMutableData dataWithLength:size];
    assert(size && daw_au_state(saved.mutableBytes, size) == size);
    assert(daw_au_action(35, message, sizeof message) && !live && daw_au_state(NULL, 0) == 0);

    assert(daw_au_restore(saved.bytes, size, message, sizeof message) == 0);
    assert(live && bounce && cutoffOf(live) == 432 && cutoffOf(bounce) == 432);
    assert(atomic_load(&bypass) && [selectedName isEqual:@"Low Pass"]);
    // Opening a song doesn't change what it would save.
    NSMutableData *again = [NSMutableData dataWithLength:size];
    assert(daw_au_state(again.mutableBytes, size) == size && [again isEqual:saved]);
    assert(daw_au_action(34, message, sizeof message) && !atomic_load(&bypass));
    assert(!daw_au_render(after, 1024, 1) && !memcmp(before, after, sizeof before));

    // Choosing the effect that is loaded starts from its settings, not the factory's.
    dispatch_async(dispatch_get_main_queue(), ^{
        dispatch_async(dispatch_get_main_queue(), ^{ [NSApp stopModalWithCode:NSAlertFirstButtonReturn]; });
        [NSApp stopModalWithCode:NSAlertFirstButtonReturn];
    });
    assert(daw_au_action(33, message, sizeof message) && cutoffOf(live) == 432 && cutoffOf(bounce) == 432);

    // One that isn't installed is kept exactly, through a bypass too, until it is removed.
    NSMutableDictionary *all = [[NSPropertyListSerialization propertyListWithData:
        [[NSData alloc] initWithBase64EncodedData:saved options:0] options:0 format:NULL error:NULL] mutableCopy];
    all[@"maker"] = @1;
    NSData *gone = [[NSPropertyListSerialization dataWithPropertyList:all format:NSPropertyListBinaryFormat_v1_0
        options:0 error:NULL] base64EncodedDataWithOptions:0];
    assert(daw_au_restore(gone.bytes, gone.length, message, sizeof message) && !live && !bounce);
    assert(daw_au_action(34, message, sizeof message));
    NSMutableData *kept = [NSMutableData dataWithLength:gone.length];
    assert(daw_au_state(kept.mutableBytes, kept.length) == gone.length && [kept isEqual:gone]);
    // So is junk, and an effect whose entries have the wrong types.
    assert(daw_au_restore((const uint8_t *)"junk", 4, message, sizeof message) && !live && daw_au_state(NULL, 0) == 4);
    // A name too long for the message must not look like success.
    all[@"name"] = [@"" stringByPaddingToLength:5000 withString:@"x" startingAtIndex:0];
    gone = [[NSPropertyListSerialization dataWithPropertyList:all format:NSPropertyListBinaryFormat_v1_0
        options:0 error:NULL] base64EncodedDataWithOptions:0];
    assert(daw_au_restore(gone.bytes, gone.length, message, sizeof message) && !live);
    all[@"name"] = @"Low Pass";
    all[@"maker"] = @"Osso";
    gone = [[NSPropertyListSerialization dataWithPropertyList:all format:NSPropertyListBinaryFormat_v1_0
        options:0 error:NULL] base64EncodedDataWithOptions:0];
    assert(daw_au_restore(gone.bytes, gone.length, message, sizeof message) && !live);
    assert(daw_au_action(35, message, sizeof message) && daw_au_state(NULL, 0) == 0);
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
        NSMenu *own = [NSMenu new];
        [own addItemWithTitle:@"Hide Osso" action:@selector(hide:) keyEquivalent:@"h"];
        [NSApp.mainMenu itemAtIndex:0].submenu = own;
        assert(daw_menu_next(7) == 0);
        assert(daw_menu_next(7) == 0 && own.numberOfItems == 3);
        assert([own.itemArray[0].title isEqual:@"About Osso"] && own.itemArray[1].isSeparatorItem);
        NSUInteger windows = NSApp.windows.count;
        [own performActionForItemAtIndex:0];
        assert(NSApp.windows.count == windows + 1 && !NSApp.modalWindow);
        [NSApp.windows.lastObject close];
        // It is no command for the song.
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
        [actions choose:[[NSApp.mainMenu itemWithTitle:@"Mix"].submenu itemWithTag:52]];
        assert(daw_menu_next(1) == 52);
        NSMenuItem *midi = [[NSApp.mainMenu itemWithTitle:@"File"].submenu itemWithTag:6];
        assert([midi.title isEqual:@"Export MIDI…"]);
        [actions choose:midi];
        assert(daw_menu_next(1) == 6);
        NSMenuItem *copy = [[NSApp.mainMenu itemWithTitle:@"File"].submenu itemWithTag:8];
        assert([copy.title isEqual:@"Save As…"] && [copy.keyEquivalent isEqual:@"S"] && copy.enabled);
        [actions choose:copy];
        assert(daw_menu_next(1) == 8);
        NSMenuItem *from = [[NSApp.mainMenu itemWithTitle:@"File"].submenu itemWithTag:9];
        assert([from.title isEqual:@"New Song from MIDI File…"] && from.enabled);
        [actions choose:from];
        assert(daw_menu_next(1) == 9);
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
        testSaving(component);
        puts("Native menu and Apple Audio Unit tests passed.");
    }
}
