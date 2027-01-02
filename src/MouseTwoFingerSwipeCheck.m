// Checks two-finger swipe directions, travel, drift, pacing, and the one-action-per-stroke rule.

#import <Foundation/Foundation.h>

#import "MouseTwoFingerSwipe.h"

static void require(BOOL condition, NSString *message) {
    if (!condition) {
        NSLog(@"%@", message);
        exit(1);
    }
}

// Moves two fingers in a straight line over ten frames and returns how many
// frames reported a direction. The last direction reported lands in `direction`.
static int stroke(MGMouseTwoFingerSwipe *swipe, double start, double duration,
                  float dx0, float dy0, float dx1, float dy1,
                  MGMouseSwipeDirection *direction) {
    int reports = 0;
    *direction = MGMouseSwipeNone;
    for (int i = 0; i <= 10; i++) {
        float t = i / 10.0f;
        MGMouseSwipeContact contacts[2] = {
            {7, 0.35f + dx0 * t, 0.60f + dy0 * t},
            {9, 0.60f + dx1 * t, 0.62f + dy1 * t},
        };
        MGMouseSwipeDirection result =
            MGMouseTwoFingerSwipeUpdate(swipe, contacts, start + duration * t);
        if (result != MGMouseSwipeNone) {
            *direction = result;
            reports++;
        }
    }
    return reports;
}

static MGMouseSwipeDirection freshStroke(double duration, float dx0, float dy0,
                                         float dx1, float dy1) {
    MGMouseTwoFingerSwipe swipe;
    MGMouseTwoFingerSwipeReset(&swipe);
    MGMouseSwipeDirection direction;
    stroke(&swipe, 1.0, duration, dx0, dy0, dx1, dy1, &direction);
    return direction;
}

int main(void) {
    @autoreleasepool {
        require(freshStroke(0.2, -0.20, 0, -0.20, 0) == MGMouseSwipeLeft,
                @"a two-finger swipe left was not recognized");
        require(freshStroke(0.2, 0.20, 0, 0.20, 0) == MGMouseSwipeRight,
                @"a two-finger swipe right was not recognized");
        require(freshStroke(0.2, 0, 0.12, 0, 0.12) == MGMouseSwipeUp,
                @"a two-finger swipe up was not recognized");
        require(freshStroke(0.2, 0, -0.12, 0, -0.12) == MGMouseSwipeDown,
                @"a two-finger swipe down was not recognized");

        require(freshStroke(0.2, 0, -0.05, 0, -0.05) == MGMouseSwipeNone,
                @"a short vertical movement became a swipe");
        require(freshStroke(0.2, 0, -0.20, 0, 0) == MGMouseSwipeNone,
                @"one moving finger beside a resting one became a swipe");
        require(freshStroke(0.2, 0, 0.12, 0, -0.12) == MGMouseSwipeNone,
                @"fingers moving apart vertically became a swipe");
        require(freshStroke(6.0, 0, -0.30, 0, -0.30) == MGMouseSwipeNone,
                @"a slow slide became a swipe");
        require(freshStroke(0.2, 0, -0.17, 0, -0.07) == MGMouseSwipeDown,
                @"a swipe down with one finger leading was not recognized");
        require(freshStroke(0.2, 0.03, -0.12, 0.03, -0.12) == MGMouseSwipeDown,
                @"a swipe down with slight sideways drift was not recognized");
        require(freshStroke(0.2, -0.20, 0.05, -0.20, 0.05) == MGMouseSwipeLeft,
                @"a swipe left with slight vertical drift changed direction");

        // A stroke that keeps going, or turns, must not act twice: a repeated
        // Minimize would take a second window with it.
        MGMouseTwoFingerSwipe swipe;
        MGMouseSwipeDirection direction;
        MGMouseTwoFingerSwipeReset(&swipe);
        require(stroke(&swipe, 1.0, 0.2, 0, -0.12, 0, -0.12, &direction) == 1,
                @"one swipe down did not report exactly once");
        require(stroke(&swipe, 2.0, 0.2, 0, -0.12, 0, -0.12, &direction) == 0,
                @"a continued touch reported a second swipe");
        require(stroke(&swipe, 3.0, 0.2, -0.20, 0, -0.20, 0, &direction) == 0,
                @"a turn within one touch reported a second direction");
        MGMouseTwoFingerSwipeReset(&swipe);
        require(stroke(&swipe, 4.0, 0.2, 0, -0.12, 0, -0.12, &direction) == 1,
                @"lifting did not allow another swipe");

        // The device does not promise to keep the two contacts in order.
        MGMouseTwoFingerSwipeReset(&swipe);
        MGMouseSwipeContact before[2] = {{7, 0.35, 0.60}, {9, 0.60, 0.62}};
        MGMouseSwipeContact after[2] = {{9, 0.60, 0.52}, {7, 0.35, 0.50}};
        MGMouseTwoFingerSwipeUpdate(&swipe, before, 1.0);
        require(MGMouseTwoFingerSwipeUpdate(&swipe, after, 1.1) == MGMouseSwipeDown,
                @"reordered contacts hid a swipe");

        // A replaced finger starts a new stroke instead of reading as travel.
        MGMouseTwoFingerSwipeReset(&swipe);
        MGMouseSwipeContact replaced[2] = {{7, 0.35, 0.50}, {11, 0.60, 0.40}};
        MGMouseTwoFingerSwipeUpdate(&swipe, before, 1.0);
        require(MGMouseTwoFingerSwipeUpdate(&swipe, replaced, 1.1) == MGMouseSwipeNone,
                @"a replaced finger was read as movement");

        NSLog(@"mouse two-finger swipe: all checks passed");
    }
    return 0;
}
