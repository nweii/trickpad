// Checks that Current Gestures treats a mouse and a trackpad binding as one
// only when they map the gesture to the same thing. Parses a real
// configuration, so the comparison sees every field the parser produces.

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

int main(void) {
    @autoreleasepool {
        NSString *toml =
            @"[GENERAL]\n"
            @"config-version = 3\n"
            @"\n"
            @"[MOUSE]\n"
            @"hold-left-tap-right = [\"escape\"]\n"
            @"hold-right-tap-left = \"escape\"   # close it\n"
            @"two-finger-tap = { action = \"middle-click\", defer = true }\n"
            @"three-finger-tap = \"say:Next Tab\"\n"
            @"two-finger-double-tap = [\"left-cmd+esc\", \"wait:15\", \"next-tab\"]\n"
            @"hold-two-tap-left = \"escape\"\n"
            @"hold-two-tap-right = \"left-cmd+a\"\n"
            @"\n"
            @"[TRACKPAD]\n"
            @"\n"
            @"hold-left-tap-right = [\"space\"]\n"
            @"hold-right-tap-left = \"esc\"  # dismiss it\n"
            @"two-finger-tap = \"middle-click\"\n"
            @"three-finger-tap = \"next-tab\"\n"
            @"two-finger-double-tap = [\"⌘escape\", \"wait:15\", \"next-tab\"]\n"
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
        NSArray *problems = nil;
        NSDictionary *settings = [Config settingsFromFile:path problems:&problems];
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
