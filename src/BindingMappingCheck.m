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

// The device's global binding for an engine gesture name.
static NSDictionary *bindingFor(NSDictionary *settings, NSString *deviceKey, NSString *gesture) {
    for (NSDictionary *app in [settings objectForKey:deviceKey]) {
        if (![[app objectForKey:@"Application"] isEqualToString:@"All Applications"])
            continue;
        for (NSDictionary *g in [app objectForKey:@"Gestures"]) {
            if ([[Config canonicalGestureName:[g objectForKey:@"Gesture"]
                                      inSlugs:[deviceKey isEqualToString:@"MagicMouseCommands"]
                                                  ? [Config mouseGestureSlugs]
                                                  : [Config trackpadGestureSlugs]]
                    isEqualToString:gesture])
                return g;
        }
    }
    return nil;
}

static BOOL sameMapping(NSDictionary *settings, NSString *slug) {
    NSString *mouseName = [[[Config mouseGestureSlugs] objectForKey:slug] firstObject];
    NSString *trackpadName = [[[Config trackpadGestureSlugs] objectForKey:slug] firstObject];
    NSDictionary *mouse = bindingFor(settings, @"MagicMouseCommands", mouseName);
    NSDictionary *trackpad = bindingFor(settings, @"TrackpadCommands", trackpadName);
    if (mouse == nil || trackpad == nil) {
        fprintf(stderr, "FAIL  %s is bound on both devices\n", [slug UTF8String]);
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
            @"\n"
            @"[TRACKPAD]\n"
            @"\n"
            @"hold-left-tap-right = [\"space\"]\n"
            @"hold-right-tap-left = \"escape\"\n"
            @"two-finger-tap = \"middle-click\"\n"
            @"three-finger-tap = \"next-tab\"\n";
        NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"binding-mapping-check.toml"];
        [toml writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:NULL];
        NSArray *problems = nil;
        NSDictionary *settings = [Config settingsFromFile:path problems:&problems];
        expect([problems count] == 0, "the check configuration parses without problems");
        for (id problem in problems)
            fprintf(stderr, "      %s\n", [[problem description] UTF8String]);

        expect(!sameMapping(settings, @"hold-left-tap-right"),
               "sequences with different steps are different mappings");
        expect(sameMapping(settings, @"hold-right-tap-left"),
               "the same action on different lines with different notes is one mapping");
        expect(!sameMapping(settings, @"two-finger-tap"),
               "a deferred action differs from the same action fired immediately");
        expect(!sameMapping(settings, @"three-finger-tap"),
               "speaking a built-in action's name differs from performing it");
    }
    if (failures > 0)
        return 1;
    printf("binding mapping: all checks passed\n");
    return 0;
}
