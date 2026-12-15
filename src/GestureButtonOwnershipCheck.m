// Replays mouse thumb lifts and device resets while the other device holds a numbered button.

#import <ApplicationServices/ApplicationServices.h>

static int middleDowns;
static int middleUps;
static CGPoint middleUpLocation;

static void recordMouseEvent(CGEventTapLocation tap, CGEventRef event) {
    if (CGEventGetIntegerValueField(event, kCGMouseEventButtonNumber) == 2) {
        middleDowns += CGEventGetType(event) == kCGEventOtherMouseDown;
        if (CGEventGetType(event) == kCGEventOtherMouseUp) {
            middleUps++;
            middleUpLocation = CGEventGetLocation(event);
        }
    }
}

// Exercise the engine's private callbacks without installing an event tap or posting input.
#define CGEventSourceKeyState(source, key) false
#define CGEventSourceFlagsState(source) 0
#define CGEventPost recordMouseEvent
#import "jitouch/Jitouch/Gesture.m"
#undef CGEventPost
#undef CGEventSourceFlagsState
#undef CGEventSourceKeyState

static void require(BOOL condition, const char *message) {
    if (!condition) {
        fprintf(stderr, "%s (middle downs=%d, ups=%d)\n", message, middleDowns, middleUps);
        exit(1);
    }
}

static BOOL physicalEdgeIsReplaced(CGEventType type, int64_t eventNumber) {
    CGPoint location = type == kCGEventLeftMouseUp ? CGPointMake(50, 90) : CGPointMake(40, 80);
    CGEventRef event = CGEventCreateMouseEvent(NULL, type, location, kCGMouseButtonLeft);
    CGEventSetIntegerValueField(event, kCGMouseEventNumber, eventNumber);
    CGEventSetDoubleValueField(event, kCGMouseEventPressure, 1);
    BOOL replaced = CGEventCallback(NULL, type, event, NULL) == NULL;
    CFRelease(event);
    return replaced;
}

static void observeThreeTrackpadFingers(void) {
    MGTrackpadContact contacts[] = {
        {1, 0.2f, 0.6f, 4}, {2, 0.4f, 0.6f, 4}, {3, 0.6f, 0.6f, 4},
    };
    MGTrackpadInteractionObserveRawContacts(&trackpadInteraction, contacts, 3, 1.0);
    MGTrackpadInteractionObserveContacts(&trackpadInteraction, contacts, 3, 1.0);
}

int main(void) {
    @autoreleasepool {
        NSDictionary *binding = @{@"Command": @"Middle Click", @"Enable": @YES, @"IsAction": @YES};
        trackpadMap = [@{@"All Applications": @{@"Three-Finger Click": binding}} mutableCopy];
        magicMouseMap = [@{@"All Applications": @{@"Two-Finger Click": binding}} mutableCopy];

        Finger thumb = {.normalized.pos = {.x = 0.12f, .y = 0.15f}};
        require(gestureMagicMouseThumb(&thumb, 1) == 1, "expected the unbound thumb to be classified");

        observeThreeTrackpadFingers();
        require(physicalEdgeIsReplaced(kCGEventLeftMouseDown, 10) && middleDowns == 1,
                "expected a trackpad middle down");
        gestureMagicMouseThumb(NULL, 0);
        require(middleUps == 0, "unbound mouse thumb lift released the trackpad button");
        doCommand(@"Three-Finger Tap", MAGICMOUSE, binding, @"All Applications");
        require(middleDowns == 1 && middleUps == 0,
                "a standalone mouse Middle Click released the trackpad hold");
        turnOffMagicMouse();
        require(middleUps == 0, "mouse reset released the trackpad button");
        require(!physicalEdgeIsReplaced(kCGEventLeftMouseUp, 9) && middleUps == 0,
                "an unrelated physical up released the trackpad hold");
        require(!physicalEdgeIsReplaced(kCGEventLeftMouseDown, 11),
                "expected the second click to stay native");
        require(physicalEdgeIsReplaced(kCGEventLeftMouseUp, 10) && middleUps == 1,
                "expected the trackpad release to post its middle up");
        require(CGPointEqualToPoint(middleUpLocation, CGPointMake(40, 80)),
                "mouse reset lost the held trackpad drag position");
        require(!physicalEdgeIsReplaced(kCGEventLeftMouseUp, 11) && middleUps == 1,
                "expected the second click to keep its native up");

        turnOffTrackpad();
        require(gestureMagicMouseThumb(&thumb, 1) == 1, "expected the thumb on the mouse click");
        MGMouseClickInteractionObserveRawContacts(&magicMouseClickInteraction, 2);
        MGMouseClickInteractionObserveContacts(&magicMouseClickInteraction, 2, CFAbsoluteTimeGetCurrent());
        require(physicalEdgeIsReplaced(kCGEventLeftMouseDown, 12) && middleDowns == 2,
                "expected a Magic Mouse middle down");
        gestureMagicMouseThumb(NULL, 0);
        require(middleUps == 1, "unbound thumb lift released a physical click on the same mouse");
        turnOffTrackpad();
        require(middleUps == 1, "trackpad reset released the mouse button");
        turnOffMagicMouse();
        require(middleUps == 2, "expected the owning mouse reset to post its middle up");
        turnOffMagicMouse();
        require(middleUps == 2, "mouse reset posted a second middle up");

        observeThreeTrackpadFingers();
        require(physicalEdgeIsReplaced(kCGEventLeftMouseDown, 13) && middleDowns == 3,
                "expected a new trackpad press");
        require(!physicalEdgeIsReplaced(kCGEventLeftMouseDown, 14) &&
                    !physicalEdgeIsReplaced(kCGEventLeftMouseUp, 14) && middleUps == 2,
                "releasing the native click first interrupted the trackpad hold");
        turnOffTrackpad();
        turnOffTrackpad();
        require(middleUps == 3, "expected the owning trackpad reset to post exactly one up");

        doCommand(@"Three-Finger Tap", MAGICMOUSE, binding, @"All Applications");
        require(middleDowns == 4 && middleUps == 4,
                "expected a standalone Middle Click after the trackpad released");
        require(!physicalEdgeIsReplaced(kCGEventLeftMouseDown, 15) &&
                    !physicalEdgeIsReplaced(kCGEventLeftMouseDragged, 15) &&
                    !physicalEdgeIsReplaced(kCGEventLeftMouseUp, 15) &&
                    middleDowns == 4 && middleUps == 4,
                "an unconfigured click or drag with no contacts was replaced");

        [trackpadMap release];
        [magicMouseMap release];
        printf("gesture button ownership: all checks passed\n");
        return 0;
    }
}
