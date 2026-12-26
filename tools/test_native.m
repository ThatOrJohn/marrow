// A standalone macOS smoke test. No output device, microphone or user songs.
#import "../device/menus_mac.m"
#import "../device/au_mac.m"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSApp.mainMenu = [NSMenu new];
        for (NSString *title in @[@"Marrow", @"Edit", @"View", @"Window"])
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
        swapIn(createInsert(component), createInsert(component));
        assert(live && bounce);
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
