// Checks Current Gestures sections and mapping comparisons against a parsed
// configuration, including shared declarations and per-device overrides.

#import <Foundation/Foundation.h>
#import "BindingMapping.h"
#import "Config.h"

static int failures = 0;

static void expect(BOOL condition, const char *message) {
    if (condition)
        return;
    fprintf(stderr, "FAIL  %s\n", message);
    failures++;
}

// Each slug's first engine name is present even when it also has near/far aliases.
static NSDictionary *bindingFor(NSDictionary *settings, NSString *deviceKey,
                                NSString *application, NSString *gesture) {
    for (NSDictionary *app in [settings objectForKey:deviceKey]) {
        if (![[app objectForKey:@"Application"] isEqualToString:application])
            continue;
        for (NSDictionary *g in [app objectForKey:@"Gestures"]) {
            if ([g[@"Gesture"] isEqual:gesture])
                return g;
        }
    }
    return nil;
}

static BOOL sameMapping(NSDictionary *settings, NSString *application, NSString *slug) {
    NSString *mouseName = [[[Config mouseGestureSlugs] objectForKey:slug] firstObject];
    NSString *trackpadName = [[[Config trackpadGestureSlugs] objectForKey:slug] firstObject];
    NSDictionary *mouse = bindingFor(settings, @"MagicMouseCommands", application, mouseName);
    NSDictionary *trackpad = bindingFor(settings, @"TrackpadCommands", application, trackpadName);
    if (mouse == nil || trackpad == nil) {
        fprintf(stderr, "FAIL  %s is missing a %s binding\n", [application UTF8String], [slug UTF8String]);
        failures++;
        return NO;
    }
    return [MGBindingMapping(mouse) isEqual:MGBindingMapping(trackpad)];
}

static NSDictionary *checkRow(ConfigResult *result, NSString *device, NSString *scope,
                             NSString *name, NSString *action) {
    NSString *commands = [device isEqual:@"Mouse"] ? @"MagicMouseCommands" : @"TrackpadCommands";
    NSDictionary *binding = bindingFor(result.settings, commands, scope, name);
    NSDictionary *source = [result sourceForDevice:device application:scope gesture:name];
    return MGBindingMenuRow(scope, [Config humanNameForGesture:name], binding, source,
                            action, binding[@"OpenURL"] ?: @"");
}

static void checkMenuSections(ConfigResult *result) {
    NSString *global = @"All Applications";
    NSMutableArray *deviceRows = [NSMutableArray array];
    for (NSString *device in @[@"Mouse", @"Trackpad"]) {
        BOOL mouse = [device isEqual:@"Mouse"];
        [deviceRows addObject:@[
            checkRow(result, device, global, @"Three-Finger Click", @"Return"),
            checkRow(result, device, global, @"Three-Swipe-Left", @"Escape"),
            checkRow(result, device, global, @"Three-Swipe-Right", mouse ? @"Tab" : @"Off"),
            checkRow(result, device, @"Finder", @"Three-Swipe-Up", @"Open in Browser"),
            checkRow(result, device, @"Finder", @"Three-Finger Tap", mouse ? @"Say Next Tab" : @"Next Tab"),
            checkRow(result, device, global, mouse ? @"Middle-Fix Index-Near-Tap" : @"One-Fix Left-Tap", @"Escape"),
            checkRow(result, device, global, mouse ? @"Index-Fix Middle-Near-Tap" : @"One-Fix Right-Tap", @"Run sequence (1 action)"),
            checkRow(result, device, global, @"Two-Finger Double-Tap", @"Run sequence (2 actions)"),
            checkRow(result, device, @"Finder", @"Three-Finger Click", @"Space"),
        ]];
    }
    NSArray *skipped = @[@{@"Device": @"Shared", @"Title": @"four-finger-tap", @"Reason": @"trackpad gesture"}];
    NSArray *sections = MGBindingSections(deviceRows[0], deviceRows[1], @{@"Shared": skipped});
    NSArray *shared = sections[0][1];
    NSArray *mouse = sections[1][1];
    NSArray *trackpad = [sections count] == 3 ? sections[2][1] : @[];
    expect([sections[0][0] isEqual:@"Mouse and Trackpad"] && [shared count] == 5 &&
           [[shared valueForKeyPath:@"Source.Comment"] isEqual:@[@"enter", @"link", @"announce", @"close it", @"repeat"]],
           "shared declarations and identical device mappings appear once, in file order, with their source comments");
    expect([mouse count] == 4 && [trackpad count] == 4 &&
           [mouse[0][@"Action"] isEqual:@"Escape"] && [mouse[1][@"Action"] isEqual:@"Tab"] &&
           [trackpad[0][@"Action"] isEqual:@"Escape"] && [trackpad[1][@"Action"] isEqual:@"Off"] &&
           [mouse[0][@"Source"][@"Comment"] length] == 0 && [mouse[1][@"Source"][@"Comment"] isEqual:@"forward"] &&
           [trackpad[0][@"Source"][@"Comment"] isEqual:@"back"] && [trackpad[1][@"Source"][@"Comment"] isEqual:@"native"] &&
           [mouse[3][@"Gesture"] isEqual:@"Finder · Click with three fingers"] &&
           [mouse[3][@"Source"][@"Comment"] isEqual:@"Finder space"] && [trackpad[3][@"Source"][@"Comment"] length] == 0,
           "same-action and Off overrides split onto their devices, each with its own comment");
    expect([mouse count] > 2 && [trackpad count] > 2 &&
           [mouse[2][@"Action"] isEqual:@"Run sequence (1 action)"] && [trackpad[2][@"Action"] isEqual:mouse[2][@"Action"]],
           "different device sequences with the same menu summary stay separate");
    expect([shared count] > 2 && [shared[1][@"Gesture"] isEqual:@"Finder · Swipe up with three fingers"] &&
           [shared[1][@"Action"] isEqual:@"Open in Browser"] &&
           [shared[1][@"Detail"] isEqual:@"Mouse: https://example.com/m\nTrackpad: https://example.com/t"] &&
           [shared[2][@"Action"] isEqual:@"Mouse: Say Next Tab · Trackpad: Next Tab"],
           "a shared app row identifies different inherited actions and URL details");
    expect([shared count] >= 4 && [shared[3][@"Tooltip"] isEqual:@"Mouse: close it\nTrackpad: dismiss it"],
           "merged device lines retain both different comments in the tooltip");

    NSArray *skippedWithLiveRows = sections[0][2];
    sections = MGBindingSections(@[], @[], @{@"Shared": skipped});
    expect([skippedWithLiveRows isEqual:skipped] && [sections count] == 3 && [sections[0][0] isEqual:@"Mouse and Trackpad"] &&
           [sections[0][1] count] == 0 && [sections[0][2] isEqual:skipped] &&
           [sections[1][0] isEqual:@"Mouse only"] && [sections[2][0] isEqual:@"Trackpad only"],
           "skipped shared lines have a shared section even without a live pair");
    sections = MGBindingSections(mouse, @[], @{});
    expect([sections count] == 2 && [sections[0][0] isEqual:@"Mouse"] && [sections[1][0] isEqual:@"Trackpad"],
           "without shared bindings or skipped shared lines the device titles are Mouse and Trackpad");
}

int main(void) {
    @autoreleasepool {
        NSString *toml =
            @"[GENERAL]\n"
            @"config-version = 3\n"
            @"\n"
            @"[SHARED]\n"
            @"three-finger-click = { action = \"return\", haptic = false } # enter\n"
            @"three-finger-swipe-left = \"escape\" # back\n"
            @"three-finger-swipe-right = \"tab\" # forward\n"
            @"[SHARED.\"Finder\"]\n"
            @"three-finger-click = \"space\" # Finder space\n"
            @"three-finger-swipe-up = { say = \"Done\" } # link\n"
            @"three-finger-tap = { say = \"Done\" } # announce\n"
            @"[MOUSE]\n"
            @"three-finger-swipe-left = \"esc\"\n"
            @"three-finger-swipe-up = \"url:https://example.com/m\"\n"
            @"hold-left-tap-right = [\"escape\"]\n"
            @"hold-right-tap-left = \"escape\"   # close it\n"
            @"two-finger-tap = { action = \"middle-click\", defer = true }\n"
            @"three-finger-tap = \"say:Next Tab\"\n"
            @"two-finger-double-tap = [\"left-cmd+esc\", \"wait:15\", \"next-tab\"]\n"
            @"hold-two-tap-left = \"escape\"\n"
            @"hold-two-tap-right = \"left-cmd+a\"\n"
            @"\n"
            @"[TRACKPAD]\n"
            @"three-finger-swipe-right = \"off\" # native\n"
            @"three-finger-swipe-up = \"url:https://example.com/t\"\n"
            @"\n"
            @"hold-left-tap-right = [\"space\"]\n"
            @"hold-right-tap-left = \"esc\"  # dismiss it\n"
            @"two-finger-tap = \"middle-click\"\n"
            @"three-finger-tap = \"next-tab\"\n"
            @"two-finger-double-tap = [\"⌘escape\", \"wait:15\", \"next-tab\"] # repeat\n"
            @"hold-two-tap-left = { action = \"escape\", haptic = false }\n"
            @"hold-two-tap-right = \"right-cmd+a\"\n"
            @"[MOUSE.\"Notes\"]\n"
            @"hold-left-tap-right = { say = \"Done\" }\n"
            @"hold-right-tap-left = { say = \"Ready\" }\n"
            @"two-finger-double-tap = { say = \"Done\" }\n"
            @"two-finger-tap = { defer = false }\n"
            @"three-finger-tap = { action = \"escape\", sound = \"Glass\" }\n"
            @"hold-two-tap-left = \"next-tab\"\n"
            @"hold-two-tap-right = [\"escape\", \"wait:10\", \"space\"]\n"
            @"[TRACKPAD.\"Finder\"]\n"
            @"three-finger-click = \"space\"\n"
            @"[TRACKPAD.\"Notes\"]\n"
            @"hold-left-tap-right = { say = \"Done\" }\n"
            @"hold-right-tap-left = { say = \"Done\" }\n"
            @"two-finger-double-tap = { action = [\"⌘escape\", \"wait:15\", \"next-tab\"], say = \"Done\" }\n"
            @"two-finger-tap = \"middle-click\"\n"
            @"three-finger-tap = { action = \"escape\", sound = \"Pop\" }\n"
            @"hold-two-tap-left = \"previous-tab\"\n"
            @"hold-two-tap-right = [\"escape\", \"wait:20\", \"space\"]\n";
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:[[NSUUID UUID] UUIDString]];
        NSError *error = nil;
        if (![toml writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&error]) {
            fprintf(stderr, "cannot write check configuration: %s\n", [[error description] UTF8String]);
            return 1;
        }
        ConfigResult *result = [Config resultFromFile:path];
        NSDictionary *settings = result.settings;
        NSArray *problems = [result.diagnostics valueForKey:@"Message"];
        [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
        expect([problems count] == 0, "the check configuration parses without problems");
        for (id problem in problems)
            fprintf(stderr, "      %s\n", [[problem description] UTF8String]);

        NSString *global = @"All Applications";
        expect(!sameMapping(settings, global, @"hold-left-tap-right"),
               "sequences with different steps are different mappings");
        expect(sameMapping(settings, global, @"hold-right-tap-left"),
               "the same action on different lines with different notes is one mapping");
        expect(!sameMapping(settings, global, @"two-finger-tap"),
               "a deferred action differs from the same action fired immediately");
        expect(!sameMapping(settings, global, @"three-finger-tap"),
               "speaking a built-in action's name differs from performing it");
        expect(sameMapping(settings, global, @"two-finger-double-tap"),
               "identical sequence steps match across keystroke spellings");
        expect(!sameMapping(settings, global, @"hold-two-tap-left"),
               "an explicit trackpad haptic override stays device-specific");
        expect(!sameMapping(settings, global, @"hold-two-tap-right"),
               "opposite modifier sides are different keystrokes");
        expect(!sameMapping(settings, @"Notes", @"hold-left-tap-right"),
               "equal app overrides preserve different inherited sequences");
        expect(!sameMapping(settings, @"Notes", @"hold-right-tap-left"),
               "different confirmation phrases on the same inherited action stay separate");
        expect(sameMapping(settings, @"Notes", @"two-finger-double-tap"),
               "an inherited sequence matches an identical explicit sequence in the same app");
        expect(sameMapping(settings, @"Notes", @"two-finger-tap"),
               "disabling inherited deferral matches an immediate app binding");
        expect(!sameMapping(settings, @"Notes", @"three-finger-tap"),
               "different confirmation sounds on the same action stay separate");
        expect(!sameMapping(settings, @"Notes", @"hold-two-tap-left"),
               "different built-ins keep their command names");
        expect(!sameMapping(settings, @"Notes", @"hold-two-tap-right"),
               "sequence wait durations are part of the mapping");

        checkMenuSections(result);

        NSString *fnHold = [Config canonicalGestureName:@"Fn+Index-Fix Middle-Far-Tap"
                                                inSlugs:[Config mouseGestureSlugs]];
        expect([fnHold isEqual:@"Fn+Index-Fix Middle-Near-Tap"],
               "a Fn hold has one menu gesture and keeps its Fn qualifier");
    }
    if (failures > 0)
        return 1;
    printf("binding mapping: all checks passed\n");
    return 0;
}
