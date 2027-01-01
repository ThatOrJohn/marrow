// AppKit owns menus and text entry. Blood drains selections on the next UI tick.
#import <AppKit/AppKit.h>

static NSMutableArray<NSNumber *> *pending;
static NSMenu *tracks;
static NSArray<NSMenu *> *menus;
@interface OssoActions : NSObject
@end
@implementation OssoActions
- (void)choose:(NSMenuItem *)item {
    if (NSApp.currentEvent.type != NSEventTypeKeyDown || !NSApp.currentEvent.isARepeat)
        [pending addObject:@(item.tag)];
}
// The panel reads the icon, version and copyright from Info.plist. It isn't modal, so a song plays on behind it.
- (void)about:(id)sender {
    NSMutableParagraphStyle *centered = [NSMutableParagraphStyle new];
    centered.alignment = NSTextAlignmentCenter;
    NSAttributedString *link = [[NSAttributedString alloc] initWithString:@"github.com/ThatOrJohn/osso" attributes:@{
        NSLinkAttributeName: [NSURL URLWithString:@"https://github.com/ThatOrJohn/osso"],
        NSFontAttributeName: [NSFont systemFontOfSize:NSFont.smallSystemFontSize],
        NSParagraphStyleAttributeName: centered}];
    [NSApp orderFrontStandardAboutPanelWithOptions:@{NSAboutPanelOptionCredits: link}];
}
@end
static OssoActions *actions;

static void fillMenu(NSMenu *m, NSArray *items) {
    for (NSArray *spec in items) {
        if (!spec.count) { [m addItem:NSMenuItem.separatorItem]; continue; }
        NSMenuItem *item = [m addItemWithTitle:spec[1] action:@selector(choose:) keyEquivalent:spec.count > 2 ? spec[2] : @""];
        item.target = actions;
        item.tag = [spec[0] integerValue];
    }
}

static NSMenu *makeMenu(NSString *title, NSInteger position, NSArray *items) {
    NSMenu *m = [[NSMenu alloc] initWithTitle:title];
    m.autoenablesItems = NO;
    fillMenu(m, items);
    NSMenuItem *root = [NSApp.mainMenu insertItemWithTitle:title action:nil keyEquivalent:@"" atIndex:position];
    root.submenu = m;
    return m;
}

uint32_t daw_menu_next(uint32_t flags) {
    if (!NSApp.mainMenu) return 0;
    if (!actions) {
        actions = [OssoActions new];
        pending = [NSMutableArray new];
        // The UI library makes the app's own menu, without this.
        NSMenu *own = [NSApp.mainMenu itemAtIndex:0].submenu;
        [own insertItemWithTitle:@"About Osso" action:@selector(about:) keyEquivalent:@"" atIndex:0].target = actions;
        [own insertItem:NSMenuItem.separatorItem atIndex:1];
        NSMenu *file = makeMenu(@"File", 1, @[
            @[@1,@"New Song…",@"n"], @[@2,@"Open…",@"o"], @[@9,@"New Song from MIDI File…"], @[@3,@"Save",@"s"], @[@8,@"Save As…",@"S"], @[],
            @[@4,@"Export Song…",@"e"], @[@5,@"Export Stems…"], @[@7,@"Export Tracks Before Buses…"], @[@6,@"Export MIDI…"]]);
        tracks = makeMenu(@"Track", 3, @[
            @[@10,@"New Track…",@"t"], @[@11,@"Rename Track…",@"r"], @[@12,@"Duplicate Track",@"d"],
            @[@13,@"Move Track Up",@"["], @[@14,@"Move Track Down",@"]"], @[],
            @[@15,@"Mute or Unmute"], @[@16,@"Solo or Unsolo"], @[@17,@"Change Output Bus"], @[],
            @[@18,@"Delete Track",@"\177"]]);
        NSMenu *arrange = makeMenu(@"Arrange", 4, @[
            @[@20,@"Set Loop Start at Cue"], @[@21,@"Loop Through Cue"], @[@22,@"Clear Loop"],
            @[], @[@40,@"Duplicate Section",@"D"], @[@41,@"Insert Empty Bars"], @[@42,@"Move Section to Cue"], @[@43,@"Delete Section"],
            @[], @[@23,@"Name Marker at Cue…"], @[@24,@"Previous Marker"], @[@25,@"Next Marker"],
            @[], @[@26,@"Zoom In",@"="], @[@27,@"Zoom Out",@"-"], @[@28,@"Fit Song",@"0"],
            @[@29,@"Previous Page"], @[@30,@"Next Page"]]);
        NSMenu *mix = makeMenu(@"Mix", 5, @[
            @[@31,@"Bus A Level…"], @[@32,@"Bus B Level…"], @[@36,@"Turn Limiter On or Off"], @[],
            @[@33,@"Master Audio Unit…"],
            @[@34,@"Bypass Master Audio Unit"], @[@35,@"Remove Master Audio Unit"], @[], @[@52,@"Learned MIDI Controllers…"]]);
        menus = @[file, tracks, arrange, mix];
    }
    for (NSMenu *m in menus) for (NSMenuItem *i in m.itemArray) {
        if (i.isSeparatorItem) continue;
        i.enabled = (flags & 1) && (!(i.tag > 10 && i.tag <= 18) || (flags & 2))
                    && (!(i.tag == 10 || i.tag == 12) || (flags & 4));
    }
    if (!pending.count) return 0;
    uint32_t value = pending.firstObject.unsignedIntValue;
    [pending removeObjectAtIndex:0];
    return (flags & 1) ? value : 0;
}

void daw_track_menu(void) {
    NSMenu *popup = [tracks copy];
    for (NSMenuItem *item in popup.itemArray) {
        item.keyEquivalent = @"";
        if (!item.isSeparatorItem && item.tag != 10 && item.tag != 12) item.enabled = YES;
    }
    [popup popUpMenuPositioningItem:nil atLocation:NSEvent.mouseLocation inView:nil];
}

// The menu of a knob, which a controller has `learned` or not.
void daw_knob_menu(uint32_t learned) {
    if (!actions) return;
    NSMenu *popup = [[NSMenu alloc] initWithTitle:@"Knob"];
    popup.autoenablesItems = NO;
    fillMenu(popup, @[@[@50,@"Learn MIDI Controller"], @[@51,@"Forget MIDI Controller"], @[], @[@52,@"Show Learned Controllers"]]);
    popup.itemArray[1].enabled = learned != 0;
    [popup popUpMenuPositioningItem:nil atLocation:NSEvent.mouseLocation inView:nil];
}

uint64_t daw_prompt(uint32_t kind, const uint8_t *initial, size_t n, uint8_t *out, size_t cap) {
    @autoreleasepool {
        NSAlert *alert = [NSAlert new];
        alert.messageText = @[@"Rename Track", @"Name Marker", @"Bus A Level", @"Bus B Level"][kind];
        alert.informativeText = kind >= 2 ? @"Enter a level from 0 to 150%. Unity gain is 100%." :
            kind == 1 ? @"Clear the name to remove this marker." : @"Clear the name to use the instrument name.";
        NSTextField *field = [[NSTextField alloc] initWithFrame:NSMakeRect(0,0,300,24)];
        field.stringValue = [[NSString alloc] initWithBytes:initial length:n encoding:NSUTF8StringEncoding] ?: @"";
        field.accessibilityLabel = alert.messageText;
        alert.accessoryView = field;
        [alert addButtonWithTitle:@"OK"];
        [alert addButtonWithTitle:@"Cancel"];
        alert.window.initialFirstResponder = field;
        if ([alert runModal] != NSAlertFirstButtonReturn) return 0;
        NSString *value = [@" " stringByAppendingString:field.stringValue];
        size_t len = strlen(value.UTF8String);
        if (len > cap) return 0;
        memcpy(out, value.UTF8String, len);
        return len;
    }
}
