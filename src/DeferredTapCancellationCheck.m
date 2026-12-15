// Checks that settings reload and Turn Trickpad Off retire pending tap actions
// before their double-tap windows expire.

#import <Cocoa/Cocoa.h>
#import "ScriptRunner.h"

static NSMutableArray *timers;
static NSMutableArray *launchedScripts;

static void scheduleTimer(dispatch_time_t deadline, dispatch_queue_t queue, dispatch_block_t block) {
    [timers addObject:[[block copy] autorelease]];
}

#define dispatch_after scheduleTimer
#define CGEventSourceKeyState(source, key) false
#define CGEventSourceFlagsState(source) ((CGEventFlags)0)
#import "jitouch/Jitouch/Gesture.m"
#undef dispatch_after
#undef CGEventSourceKeyState
#undef CGEventSourceFlagsState

CursorWindow *cursorWindow;

@implementation ScriptRunner
+ (BOOL)launchScriptAtPath:(NSString *)path error:(NSError **)error
        terminationHandler:(MGScriptTerminationHandler)handler {
    [launchedScripts addObject:path];
    return YES;
}
@end

static NSDictionary *tapSettings(NSString *path) {
    NSDictionary *binding = @{@"Gesture": @"One-Finger Tap", @"Command": path, @"ScriptPath": path,
                              @"Enable": @YES, @"IsAction": @YES, @"Defer": @YES};
    return @{@"enAll": @YES, @"MagicMouseCommands": @[@{@"Application": @"All Applications",
                                                         @"Gestures": @[binding]}]};
}

static int expireTimers(const char *label, NSUInteger expectedTimers, NSArray *expected) {
    NSUInteger count = [timers count];
    BOOL firedEarly = [launchedScripts count] > 0;
    for (dispatch_block_t timer in timers)
        timer();
    [timers removeAllObjects];
    BOOL passed = !firedEarly && count == expectedTimers && [launchedScripts isEqualToArray:expected];
    if (!passed)
        fprintf(stderr, "FAIL  %s: timer count %lu (expected %lu), scripts expected [%s], got [%s]%s\n",
                label, (unsigned long)count, (unsigned long)expectedTimers,
                [[expected componentsJoinedByString:@", "] UTF8String],
                [[launchedScripts componentsJoinedByString:@", "] UTF8String],
                firedEarly ? " (script requested before expiry)" : "");
    [launchedScripts removeAllObjects];
    return passed ? 0 : 1;
}

int main(void) {
    @autoreleasepool {
        timers = [NSMutableArray array];
        launchedScripts = [NSMutableArray array];
        NSString *path = @"/retired-tap";
        NSDictionary *configured = tapSettings(path);

        [Settings loadSettings2:configured];
        dispatchCommand(@"One-Finger Tap", MAGICMOUSE);
        int failures = expireTimers("configured tap", 1, @[path]);

        dispatchCommand(@"One-Finger Tap", MAGICMOUSE);
        [Settings loadSettings2:@{@"enAll": @YES}];
        if (bindingForGesture(@"One-Finger Tap", MAGICMOUSE) != nil) {
            fputs("FAIL  removed binding still resolves after reload\n", stderr);
            failures++;
        }
        failures += expireTimers("removed binding after reload", 1, @[]);

        [Settings loadSettings2:configured];
        dispatchCommand(@"One-Finger Tap", MAGICMOUSE);
        enAll = NO;
        turnOffGestures();
        failures += expireTimers("tap after Turn Trickpad Off", 1, @[]);

        [Settings loadSettings2:configured];
        dispatchCommand(@"One-Finger Tap", MAGICMOUSE);
        NSString *replacement = @"/replacement-tap";
        [Settings loadSettings2:tapSettings(replacement)];
        dispatchCommand(@"One-Finger Tap", MAGICMOUSE);
        failures += expireTimers("first tap of the replacement binding", 2, @[replacement]);

        if (failures)
            return 1;
        puts("deferred tap cancellation: all checks passed");
        return 0;
    }
}
