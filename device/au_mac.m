// One stereo AUv2 master insert, which the song keeps as text. Construction, discovery, parameter UI
// and disposal stay on the main thread. Audio never waits for a swap.
#import <AppKit/AppKit.h>
#import <AudioToolbox/AudioToolbox.h>
#include <stdatomic.h>
#include <math.h>

enum { framesPerSlice = 64 };
typedef struct {
    AudioUnit unit;
    double time;
    UInt32 frames;
    float input[2][framesPerSlice], output[2][framesPerSlice];
} Insert;

static Insert *live, *bounce;
static atomic_flag gate = ATOMIC_FLAG_INIT;
static atomic_bool bypass, failed;
static NSString *selectedName;
// What the song keeps. For an effect that couldn't be loaded, it stays exactly as it was opened.
static NSString *savedText;
enum { maxSaved = 16 << 20 };

static OSStatus supply(void *context, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *time,
                       UInt32 bus, UInt32 frames, AudioBufferList *list) {
    Insert *fx = context;
    if (!list || list->mNumberBuffers != 2 || frames != fx->frames) return kAudio_ParamError;
    for (int i = 0; i < 2; ++i) {
        AudioBuffer *buf = &list->mBuffers[i];
        if (!buf->mData) buf->mData = fx->input[i];
        else {
            if (buf->mDataByteSize < frames * sizeof(float)) return kAudio_ParamError;
            memcpy(buf->mData, fx->input[i], frames * sizeof(float));
        }
        buf->mDataByteSize = frames * sizeof(float);
    }
    return noErr;
}

static void dispose(Insert *fx) {
    if (!fx) return;
    if (fx->unit) {
        AudioUnitUninitialize(fx->unit);
        AudioComponentInstanceDispose(fx->unit);
    }
    free(fx);
}

static Insert *createInsert(AudioComponent component) {
    Insert *fx = calloc(1, sizeof *fx);
    if (!fx || !component) { free(fx); return NULL; }
    AudioStreamBasicDescription format = {
        48000, kAudioFormatLinearPCM, kAudioFormatFlagsNativeFloatPacked | kAudioFormatFlagIsNonInterleaved,
        4, 1, 4, 2, 32, 0
    };
    AURenderCallbackStruct callback = {supply, fx};
    if (AudioComponentInstanceNew(component, &fx->unit) ||
        AudioUnitSetProperty(fx->unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &format, sizeof format) ||
        AudioUnitSetProperty(fx->unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, 0, &format, sizeof format) ||
        AudioUnitSetProperty(fx->unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &callback, sizeof callback) ||
        AudioUnitInitialize(fx->unit)) {
        dispose(fx);
        return NULL;
    }
    return fx;
}

static bool process(Insert *fx, float *lr, UInt32 frames) {
    struct { UInt32 count; AudioBuffer channels[2]; } buffers = {2};
    for (int c = 0; c < 2; ++c) {
        buffers.channels[c] = (AudioBuffer){1, frames * sizeof(float), fx->output[c]};
        for (UInt32 i = 0; i < frames; ++i) fx->input[c][i] = lr[2*i+c];
    }
    fx->frames = frames;
    AudioTimeStamp ts = {.mSampleTime = fx->time, .mFlags = kAudioTimeStampSampleTimeValid};
    AudioUnitRenderActionFlags flags = 0;
    if (AudioUnitRender(fx->unit, &flags, &ts, 0, frames, (AudioBufferList *)&buffers)) return false;
    fx->time += frames;
    for (int c = 0; c < 2; ++c) {
        if (!buffers.channels[c].mData || buffers.channels[c].mDataByteSize < frames * sizeof(float)) return false;
        const float *data = buffers.channels[c].mData;
        for (UInt32 i = 0; i < frames; ++i)
            lr[2*i+c] = isfinite(data[i]) ? fmaxf(-1, fminf(1, data[i])) : 0;
    }
    return true;
}

// The export worker owns the second unit throughout a bounce. The window blocks
// insert edits during export and joins both workers before unloading the song.
int32_t daw_au_render(float *lr, size_t samples, uint32_t offline) {
    if (atomic_load(&bypass)) return 0;
    if (!offline && atomic_flag_test_and_set(&gate)) return 0;
    Insert *fx = offline ? bounce : live;
    bool ok = true;
    if (fx && offline) {
        ok = AudioUnitReset(fx->unit, kAudioUnitScope_Global, 0) == noErr;
        fx->time = 0;
    }
    if (fx) for (size_t i = 0; ok && i < samples / 2; i += framesPerSlice)
        ok = process(fx, lr + i * 2, (UInt32)MIN(framesPerSlice, samples / 2 - i));
    if (!offline) {
        if (!ok) { atomic_store(&failed, true); atomic_store(&bypass, true); }
        atomic_flag_clear(&gate);
    }
    return ok ? 0 : -1;
}

static void swapIn(Insert *a, Insert *b) {
    while (atomic_flag_test_and_set(&gate)) [NSThread sleepForTimeInterval:0.001];
    Insert *old = live, *oldBounce = bounce;
    live = a;
    bounce = b;
    atomic_store(&bypass, false);
    atomic_store(&failed, false);
    atomic_flag_clear(&gate);
    dispose(old);
    dispose(oldBounce);
}

static id classInfo(Insert *fx) {
    CFPropertyListRef info = NULL;
    UInt32 size = sizeof info;
    if (AudioUnitGetProperty(fx->unit, kAudioUnitProperty_ClassInfo, kAudioUnitScope_Global, 0, &info, &size)) return nil;
    return CFBridgingRelease(info);
}

static bool setClassInfo(Insert *fx, id state) {
    CFPropertyListRef info = (__bridge CFPropertyListRef)state;
    return !AudioUnitSetProperty(fx->unit, kAudioUnitProperty_ClassInfo, kAudioUnitScope_Global, 0, &info, sizeof info);
}

// The insert as text for song.json, or nil if the effect won't give up its state. Reads the export's
// unit, which has the same settings and isn't rendering: nothing edits the insert during an export.
static NSString *describe(void) {
    AudioComponentDescription d;
    id state = classInfo(bounce);
    if (!state || AudioComponentGetDescription(AudioComponentInstanceGetComponent(bounce->unit), &d)) return nil;
    NSDictionary *all = @{@"type": @(d.componentType), @"subtype": @(d.componentSubType), @"maker": @(d.componentManufacturer),
                          @"name": selectedName, @"bypass": @(atomic_load(&bypass)), @"state": state};
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:all format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    NSString *text = [data base64EncodedStringWithOptions:0];
    return text.length <= maxSaved ? text : nil;
}

static uint64_t answer(NSString *message, uint8_t *out, size_t cap) {
    size_t len = strlen(message.UTF8String);
    if (len > cap) return 0;
    memcpy(out, message.UTF8String, len);
    return len;
}

// Copies the text to save if it fits, and returns its length either way.
uint64_t daw_au_state(uint8_t *out, size_t cap) {
    @autoreleasepool {
        size_t len = savedText.length;
        if (len && len <= cap) memcpy(out, savedText.UTF8String, len);
        return len;
    }
}

// Loads what a song kept, before its audio starts. Returns why it can't, or nothing if it did.
uint64_t daw_au_restore(const uint8_t *text, size_t size, uint8_t *out, size_t cap) {
    @autoreleasepool {
        swapIn(NULL, NULL);
        selectedName = nil;
        savedText = [[NSString alloc] initWithBytes:text length:size encoding:NSASCIIStringEncoding];
        NSData *data = savedText ? [[NSData alloc] initWithBase64EncodedString:savedText options:0] : nil;
        NSDictionary *all = data ? [NSPropertyListSerialization propertyListWithData:data options:0 format:NULL error:NULL] : nil;
        bool sound = [all isKindOfClass:NSDictionary.class] && [all[@"name"] isKindOfClass:NSString.class] &&
                     [all[@"name"] length] <= 256 && [all[@"state"] isKindOfClass:NSDictionary.class];
        for (NSString *key in @[@"type", @"subtype", @"maker", @"bypass"])
            sound = sound && [all[key] isKindOfClass:NSNumber.class];
        if (!sound || [all[@"type"] unsignedIntValue] != kAudioUnitType_Effect)
            return answer(@"The song's master Audio Unit can't be read, so it plays without one.", out, cap);
        selectedName = all[@"name"];
        AudioComponentDescription d = {[all[@"type"] unsignedIntValue], [all[@"subtype"] unsignedIntValue],
                                       [all[@"maker"] unsignedIntValue], 0, 0};
        AudioComponent component = AudioComponentFindNext(NULL, &d);
        if (!component || AudioComponentGetDescription(component, &d) || (d.componentFlags & kAudioComponentFlag_IsV3AudioUnit))
            return answer([NSString stringWithFormat:@"%@ isn't installed on this Mac. The song plays without it, and keeps its settings.",
                selectedName], out, cap);
        Insert *a = createInsert(component), *b = createInsert(component);
        if (!a || !b || !setClassInfo(a, all[@"state"]) || !setClassInfo(b, all[@"state"])) {
            dispose(a); dispose(b);
            return answer([NSString stringWithFormat:@"%@ couldn't be loaded. The song plays without it, and keeps its settings.",
                selectedName], out, cap);
        }
        swapIn(a, b);
        atomic_store(&bypass, [all[@"bypass"] boolValue]);
        return 0;
    }
}

static NSString *unitSuffix(AudioUnitParameterUnit unit) {
    switch (unit) {
        case kAudioUnitParameterUnit_Percent: return @"%";
        case kAudioUnitParameterUnit_Seconds: return @" s";
        case kAudioUnitParameterUnit_SampleFrames: return @" frames";
        case kAudioUnitParameterUnit_Phase: return @"°";
        case kAudioUnitParameterUnit_Rate: return @"×";
        case kAudioUnitParameterUnit_Hertz: return @" Hz";
        case kAudioUnitParameterUnit_Cents: return @" cents";
        case kAudioUnitParameterUnit_RelativeSemiTones: return @" st";
        case kAudioUnitParameterUnit_MIDINoteNumber: return @" note";
        case kAudioUnitParameterUnit_MIDIController: return @" CC";
        case kAudioUnitParameterUnit_Decibels: return @" dB";
        case kAudioUnitParameterUnit_LinearGain: return @"×";
        case kAudioUnitParameterUnit_Degrees: return @"°";
        case kAudioUnitParameterUnit_Meters: return @" m";
        case kAudioUnitParameterUnit_AbsoluteCents: return @" cents";
        case kAudioUnitParameterUnit_Octaves: return @" oct";
        case kAudioUnitParameterUnit_BPM: return @" BPM";
        case kAudioUnitParameterUnit_Beats: return @" beats";
        case kAudioUnitParameterUnit_Milliseconds: return @" ms";
        case kAudioUnitParameterUnit_Ratio: return @":1";
        default: return @"";
    }
}

// Keep edits local until Apply. The field also supplies the spoken slider value.
@interface OssoParameterSlider : NSSlider
@property(nonatomic, strong) NSTextField *readout;
@property(nonatomic, copy) NSString *suffix;
@property(nonatomic) AudioUnitParameterUnit parameterUnit;
@property(nonatomic) float factoryValue;
@property(nonatomic, weak) NSView *tabNext, *tabPrevious;
@end

// AppKit exposes a slider's cell, not its view, to VoiceOver.
@interface OssoParameterCell : NSSliderCell
@end

@implementation OssoParameterSlider
+ (Class)cellClass {
    return OssoParameterCell.class;
}

- (BOOL)acceptsFirstResponder {
    return self.enabled;
}

// Take focus from Tab and clicks even when Keyboard navigation is off in System Settings.
- (BOOL)canBecomeKeyView {
    return self.enabled && !self.hiddenOrHasHiddenAncestor;
}

- (BOOL)becomeFirstResponder {
    if (![super becomeFirstResponder]) return NO;
    [self scrollRectToVisible:self.bounds];
    return YES;
}

- (void)mouseDown:(NSEvent *)event {
    [self.window makeFirstResponder:self];
    [super mouseDown:event];
}

- (void)adjustBy:(int)direction fine:(BOOL)fine {
    BOOL discrete = self.parameterUnit == kAudioUnitParameterUnit_Indexed ||
                    self.parameterUnit == kAudioUnitParameterUnit_Boolean;
    double step = discrete ? 1 : (self.maxValue - self.minValue) / (fine ? 1000 : 100);
    self.doubleValue = MIN(self.maxValue, MAX(self.minValue, self.doubleValue + direction * step));
    [self refresh:nil];
}

- (void)keyDown:(NSEvent *)event {
    NSString *keys = event.charactersIgnoringModifiers;
    // AppKit's own Tab order leaves out sliders scrolled out of view, so move the focus here.
    if (keys.length == 1 && !(event.modifierFlags & (NSEventModifierFlagCommand |
            NSEventModifierFlagControl | NSEventModifierFlagOption))) {
        unichar key = [keys characterAtIndex:0];
        BOOL back = key == NSBackTabCharacter ||
                    (key == NSTabCharacter && (event.modifierFlags & NSEventModifierFlagShift));
        NSView *target = back ? self.tabPrevious : key == NSTabCharacter ? self.tabNext : nil;
        if (target && [self.window makeFirstResponder:target]) return;
    }
    if (keys.length == 1 && !(event.modifierFlags & (NSEventModifierFlagCommand |
            NSEventModifierFlagControl | NSEventModifierFlagShift))) {
        BOOL fine = (event.modifierFlags & NSEventModifierFlagOption) != 0;
        switch ([keys characterAtIndex:0]) {
            case NSLeftArrowFunctionKey: case NSDownArrowFunctionKey:
                [self adjustBy:-1 fine:fine];
                return;
            case NSRightArrowFunctionKey: case NSUpArrowFunctionKey:
                [self adjustBy:1 fine:fine];
                return;
            case '0':
                if (fine) break;
                self.floatValue = self.factoryValue;
                [self refresh:nil];
                return;
        }
    }
    [super keyDown:event];
}

- (void)refresh:(id)sender {
    if (self.parameterUnit == kAudioUnitParameterUnit_Indexed ||
        self.parameterUnit == kAudioUnitParameterUnit_Boolean)
        self.floatValue = roundf(self.floatValue);
    NSString *text = self.parameterUnit == kAudioUnitParameterUnit_Boolean ?
        (self.floatValue ? @"On" : @"Off") :
        [NSString stringWithFormat:@"%.6g%@", self.floatValue, self.suffix];
    self.readout.stringValue = text;
    self.readout.toolTip = text;
    self.cell.accessibilityValueDescription = text;
}
@end

@implementation OssoParameterCell
- (BOOL)accessibilityPerformIncrement {
    [(OssoParameterSlider *)self.controlView adjustBy:1 fine:NO];
    return YES;
}

- (BOOL)accessibilityPerformDecrement {
    [(OssoParameterSlider *)self.controlView adjustBy:-1 fine:NO];
    return YES;
}
@end

// A native parameter sheet avoids assuming a plug-in supplies a custom editor.
static bool configure(Insert *a, Insert *b, NSString *name) {
    UInt32 size = 0;
    if (AudioUnitGetPropertyInfo(a->unit, kAudioUnitProperty_ParameterList, 0, 0, &size, NULL) ||
        !size || size > 65536) return true;
    NSMutableData *data = [NSMutableData dataWithLength:size];
    AudioUnitParameterID *ids = data.mutableBytes;
    if (AudioUnitGetProperty(a->unit, kAudioUnitProperty_ParameterList, 0, 0, ids, &size)) return true;
    NSMutableArray<OssoParameterSlider *> *sliders = [NSMutableArray array];
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0,0,526,0)];
    for (UInt32 i = 0; i < size / sizeof *ids && sliders.count < 48; ++i) {
        AudioUnitParameterInfo info = {0};
        UInt32 n = sizeof info;
        if (AudioUnitGetProperty(a->unit, kAudioUnitProperty_ParameterInfo, 0, ids[i], &info, &n)) continue;
        NSString *title = (info.flags & kAudioUnitParameterFlag_HasCFNameString) ?
            [(__bridge NSString *)info.cfNameString copy] : [NSString stringWithUTF8String:info.name];
        if (info.flags & kAudioUnitParameterFlag_CFNameRelease && info.cfNameString) CFRelease(info.cfNameString);
        NSString *suffix = unitSuffix(info.unit);
        if (info.unit == kAudioUnitParameterUnit_CustomUnit && info.unitName) {
            suffix = [@" " stringByAppendingString:(__bridge NSString *)info.unitName];
            if (info.flags & kAudioUnitParameterFlag_CFNameRelease) CFRelease(info.unitName);
        }
        Float32 value;
        if (!(info.flags & kAudioUnitParameterFlag_IsWritable) || !(info.minValue < info.maxValue) ||
            AudioUnitGetParameter(a->unit, ids[i], 0, 0, &value)) continue;
        CGFloat y = sliders.count * 30;
        NSTextField *label = [NSTextField labelWithString:title ?: @"Parameter"];
        label.frame = NSMakeRect(0, y, 175, 24);
        OssoParameterSlider *slider = [OssoParameterSlider new];
        slider.minValue = info.minValue;
        slider.maxValue = info.maxValue;
        slider.floatValue = value;
        slider.factoryValue = info.defaultValue;
        slider.parameterUnit = info.unit;
        slider.toolTip = @"Arrows to adjust, Option–arrow for fine changes, 0 for the default";
        slider.cell.accessibilityHelp = slider.toolTip;
        slider.suffix = suffix;
        slider.readout = [NSTextField labelWithString:@""];
        slider.readout.frame = NSMakeRect(396, y, 120, 24);
        slider.readout.alignment = NSTextAlignmentRight;
        slider.readout.font = [NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightRegular];
        slider.target = slider;
        slider.action = @selector(refresh:);
        slider.continuous = YES;
        [slider refresh:nil];
        [view addSubview:slider.readout];
        slider.cell.accessibilityLabel = label.stringValue;
        slider.frame = NSMakeRect(180, y, 210, 24);
        slider.tag = ids[i];
        [sliders addObject:slider];
        [view addSubview:label];
        [view addSubview:slider];
    }
    if (!sliders.count) return true;
    view.frame = NSMakeRect(0,0,526,sliders.count * 30);
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(0,0,548,MIN(300,view.frame.size.height))];
    scroll.documentView = view;
    scroll.hasVerticalScroller = YES;
    NSAlert *alert = [NSAlert new];
    alert.messageText = name;
    alert.accessoryView = scroll;
    NSButton *apply = [alert addButtonWithTitle:@"Apply"];
    NSButton *cancel = [alert addButtonWithTitle:@"Cancel"];
    // Tab goes down the list, then through the buttons if Keyboard navigation includes them.
    OssoParameterSlider *top = sliders.lastObject, *bottom = sliders.firstObject;
    for (NSUInteger i = 1; i < sliders.count; ++i) {
        sliders[i].tabNext = sliders[i - 1];
        sliders[i - 1].tabPrevious = sliders[i];
    }
    bottom.tabNext = apply.canBecomeKeyView ? apply : top;
    top.tabPrevious = cancel.canBecomeKeyView ? cancel : bottom;
    alert.window.initialFirstResponder = top;
    if (alert.runModal != NSAlertFirstButtonReturn) return false;
    for (NSSlider *s in sliders) {
        AudioUnitSetParameter(a->unit, (UInt32)s.tag, 0, 0, s.floatValue, 0);
        AudioUnitSetParameter(b->unit, (UInt32)s.tag, 0, 0, s.floatValue, 0);
    }
    return true;
}

// Keep the component handle for this dialog only. Preferences use the AU identity.
@interface OssoAUBrowser : NSView <NSSearchFieldDelegate>
@property(nonatomic,strong) NSSearchField *search;
@property(nonatomic,strong) NSPopUpButton *picker;
@property(nonatomic,strong) NSButton *favorite, *only, *configureButton;
@property(nonatomic,strong) NSMutableArray<NSMenuItem *> *effects;
@property(nonatomic,strong) NSUserDefaults *preferences;
@end

@implementation OssoAUBrowser
- (instancetype)initWithButton:(NSButton *)button preferences:(NSUserDefaults *)preferences {
    if (!(self = [super initWithFrame:NSMakeRect(0,0,360,100)])) return nil;
    _preferences = preferences;
    _configureButton = button;
    _search = [[NSSearchField alloc] initWithFrame:NSMakeRect(0,70,360,26)];
    _search.placeholderString = @"Search installed effects";
    _search.accessibilityLabel = @"Search installed effects";
    _search.delegate = self;
    _picker = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0,35,360,28) pullsDown:NO];
    _picker.accessibilityLabel = @"Master effect";
    _picker.target = self;
    _picker.action = @selector(selectionChanged:);
    _only = [NSButton checkboxWithTitle:@"Favorites only" target:self action:@selector(filter:)];
    _only.frame = NSMakeRect(0,3,155,24);
    _favorite = [NSButton buttonWithTitle:@"Add Favorite" target:self action:@selector(toggleFavorite:)];
    _favorite.frame = NSMakeRect(170,0,190,32);
    for (NSView *view in @[_search, _picker, _only, _favorite]) [self addSubview:view];

    _effects = [NSMutableArray array];
    AudioComponentDescription d = {.componentType = kAudioUnitType_Effect};
    AudioComponent component = NULL;
    while ((component = AudioComponentFindNext(component, &d))) {
        AudioComponentDescription desc;
        CFStringRef name = NULL;
        if (AudioComponentGetDescription(component, &desc) || (desc.componentFlags & kAudioComponentFlag_IsV3AudioUnit) ||
            AudioComponentCopyName(component, &name) || !name) continue;
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:CFBridgingRelease(name) action:NULL keyEquivalent:@""];
        item.identifier = [NSString stringWithFormat:@"Osso.AU.favorite.%08x.%08x.%08x",
            (unsigned)desc.componentType, (unsigned)desc.componentSubType, (unsigned)desc.componentManufacturer];
        item.representedObject = [NSValue valueWithPointer:component];
        [_effects addObject:item];
    }
    [_effects sortUsingComparator:^NSComparisonResult(NSMenuItem *a, NSMenuItem *b) {
        return [a.title localizedStandardCompare:b.title];
    }];
    [self filter:nil];
    return self;
}

- (void)controlTextDidChange:(NSNotification *)notification {
    [self filter:nil];
}

- (void)filter:(id)sender {
    NSMenuItem *previous = _picker.selectedItem;
    [_picker removeAllItems];
    NSString *query = [_search.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    for (NSMenuItem *item in _effects) {
        if (_only.state && ![_preferences boolForKey:item.identifier]) continue;
        if (query.length && ![item.title localizedStandardContainsString:query]) continue;
        [_picker.menu addItem:item];
    }
    _picker.enabled = _picker.numberOfItems > 0;
    if (!_picker.enabled) [_picker addItemWithTitle:@"No matching effects"];
    [_picker selectItemAtIndex:0];
    if (previous && previous.menu == _picker.menu) [_picker selectItem:previous];
    [self selectionChanged:nil];
}

- (void)selectionChanged:(id)sender {
    _configureButton.enabled = _favorite.enabled = _picker.enabled;
    _favorite.title = _picker.enabled && [_preferences boolForKey:_picker.selectedItem.identifier]
        ? @"Remove Favorite" : @"Add Favorite";
}

- (void)toggleFavorite:(id)sender {
    NSString *key = _picker.selectedItem.identifier;
    if (!key) return;
    if ([_preferences boolForKey:key]) [_preferences removeObjectForKey:key];
    else [_preferences setBool:YES forKey:key];
    [self filter:nil];
}
@end

uint64_t daw_au_action(uint32_t action, uint8_t *out, size_t cap) {
    @autoreleasepool {
        NSString *message = nil;
        if (action == 0) {
            if (!atomic_exchange(&failed, false)) return 0;
            message = @"Audio Unit render failed. Bypassed.";
        } else if (action == 35) {
            swapIn(NULL, NULL);
            selectedName = nil;
            savedText = nil;
            message = @"Master Audio Unit removed.";
        } else if (action == 34) {
            if (!live) message = selectedName ? [selectedName stringByAppendingString:@" isn't loaded."] : @"No master Audio Unit loaded.";
            else {
                atomic_store(&bypass, !atomic_load(&bypass));
                message = [NSString stringWithFormat:@"%@ %@", atomic_load(&bypass) ? @"Bypassed" : @"Active", selectedName];
                savedText = describe();
            }
        } else {
            NSAlert *alert = [NSAlert new];
            alert.messageText = @"Master Audio Unit";
            alert.informativeText = @"Choose a trusted stereo AUv2 effect. It runs in Osso on playback and WAV export, and is saved with the song.";
            OssoAUBrowser *browser = [[OssoAUBrowser alloc] initWithButton:[alert addButtonWithTitle:@"Configure"]
                preferences:NSUserDefaults.standardUserDefaults];
            alert.accessoryView = browser;
            alert.window.initialFirstResponder = browser.search;
            [alert addButtonWithTitle:@"Cancel"];
            AudioComponent current = live ? AudioComponentInstanceGetComponent(live->unit) : NULL;
            for (NSMenuItem *item in browser.effects)
                if (current && [item.representedObject pointerValue] == current) [browser.picker selectItem:item];
            [browser selectionChanged:nil];
            if (alert.runModal != NSAlertFirstButtonReturn) return 0;
            NSPopUpButton *picker = browser.picker;
            AudioComponent component = [picker.selectedItem.representedObject pointerValue];
            if (!component) return 0;
            Insert *a = createInsert(component), *b = createInsert(component);
            // Choosing the effect that is loaded goes on from its settings.
            id now = a && b && component == current ? classInfo(bounce) : nil;
            if (now) { setClassInfo(a, now); setClassInfo(b, now); }
            if (!a || !b) {
                dispose(a); dispose(b);
                message = @"Could not load this effect at 48 kHz stereo. Previous routing retained.";
            } else if (!configure(a,b,picker.titleOfSelectedItem)) {
                dispose(a); dispose(b); return 0;
            } else {
                swapIn(a,b);
                selectedName = picker.titleOfSelectedItem;
                savedText = describe();
                message = [NSString stringWithFormat:savedText ? @"Master insert: %@" :
                    @"Master insert: %@. This effect can't be saved with the song.", selectedName];
            }
        }
        return answer(message, out, cap);
    }
}
