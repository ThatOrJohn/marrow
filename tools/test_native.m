// A standalone macOS smoke test. No output device, microphone or user songs.
#import "../device/menus_mac.m"
#import "../device/au_mac.m"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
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
                slider.floatValue = 1234;
                assert([slider sendAction:slider.action to:slider.target]);
                assert([slider.readout.stringValue isEqual:@"1234 Hz"]);
                assert([slider.accessibilityValueDescription isEqual:@"1234 Hz"]);
                checked = YES;
            }
            [NSApp stopModalWithCode:NSAlertSecondButtonReturn];
        });
        assert(!configure(live, bounce, @"Low Pass Test") && checked);
        AudioUnitParameterValue after;
        assert(!AudioUnitGetParameter(live->unit, kLowPassParam_CutoffFrequency, 0, 0, &after));
        assert(after == cutoff);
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
