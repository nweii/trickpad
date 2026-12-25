// Replays synthetic touch sequences through the one-finger hold-tap recognizer.
//
// Each finger is described in millimeters and seconds, then sampled into
// frames the way the trackpad reports them. Every sequence runs on a Magic
// Trackpad and a 14-inch MacBook Pro surface, at two frame rates, and with the
// contacts swapping places in the frame.

#import "HoldTapRecognizer.h"

typedef struct {
    double lands, lifts;
    double x, y;          // where it lands
    double moveX, moveY;  // total travel, spread evenly between moveFrom and lift
    double moveFrom;
} Finger;

static const double kSimultaneousInterval = 0.05;
static const double kMaximumTapDuration = 0.40;
static int failures = 0;

typedef struct {
    int left, right;
    double lastAt;
} Outcome;

static Outcome replay(const Finger *fingers, int fingerCount, NSSize surface, double interval) {
    MGHoldTapRecognizer recognizer = {0};
    MGTrackpadDistanceScale scale = MGTrackpadHoldTapScale(surface);
    Outcome outcome = {0};
    double end = 0;
    for (int i = 0; i < fingerCount; i++)
        end = MAX(end, fingers[i].lifts);

    for (int frame = 0; frame * interval < end + 0.2; frame++) {
        double now = frame * interval;
        MGTrackpadContact contacts[4];
        int count = 0;
        for (int slot = 0; slot < fingerCount; slot++) {
            int i = frame % 2 ? fingerCount - 1 - slot : slot;
            Finger finger = fingers[i];
            if (now < finger.lands || now >= finger.lifts)
                continue;
            double from = MAX(finger.lands, finger.moveFrom);
            double progress = now > from ? (now - from) / (finger.lifts - from) : 0;
            contacts[count++] = (MGTrackpadContact){
                i + 1, (finger.x + finger.moveX * progress) / surface.width,
                (finger.y + finger.moveY * progress) / surface.height, 8,
            };
        }
        MGHoldTapResult result = MGHoldTapRecognizerUpdate(
            &recognizer, contacts, count, now, kSimultaneousInterval, kMaximumTapDuration, scale);
        outcome.left += result == MGHoldTapLeft;
        outcome.right += result == MGHoldTapRight;
        if (result != MGHoldTapNone)
            outcome.lastAt = now;
    }
    return outcome;
}

// `latest` bounds when the last recognition may arrive; pass 0 to skip it.
static void expect(NSString *name, const Finger *fingers, int fingerCount,
                   int left, int right, double latest) {
    NSSize surfaces[] = {{156.0, 110.4}, {119.6, 72.0}};
    double intervals[] = {0.008, 0.011};
    for (int s = 0; s < 2; s++) {
        for (int r = 0; r < 2; r++) {
            Outcome outcome = replay(fingers, fingerCount, surfaces[s], intervals[r]);
            BOOL late = latest > 0 && outcome.lastAt > latest + intervals[r];
            if (outcome.left == left && outcome.right == right && !late)
                continue;
            failures++;
            NSLog(@"%@ (%.0f mm wide, %.0f ms frames): expected %d left and %d right, got %d and %d%@",
                  name, surfaces[s].width, intervals[r] * 1000, left, right,
                  outcome.left, outcome.right, late ? @", too late" : @"");
        }
    }
}

static void checkHoldTaps(void) {
    double leads[] = {0.016, 0.03, 0.045, 0.08, 0.3, 2};
    double durations[] = {0.05, 0.1, 0.2, 0.35};
    double spacings[] = {12, 20, 35, 50};
    for (int a = 0; a < 6; a++) {
        for (int b = 0; b < 4; b++) {
            for (int c = 0; c < 4; c++) {
                double tapLifts = leads[a] + durations[b];
                // Only a tap that lands almost with the anchor waits past its lift.
                double latest = leads[a] > 0.07 ? tapLifts : tapLifts + 0.1 + 0.011;
                NSString *name = [NSString stringWithFormat:@"tap %.0f ms after the anchor, %.0f ms long, %.0f mm away",
                                  leads[a] * 1000, durations[b] * 1000, spacings[c]];
                Finger left[] = {{0, tapLifts + 0.15, 60, 40}, {leads[a], tapLifts, 60 - spacings[c], 40}};
                Finger right[] = {{0, tapLifts + 0.15, 50, 40}, {leads[a], tapLifts, 50 + spacings[c], 40}};
                expect([name stringByAppendingString:@", left"], left, 2, 1, 0, latest);
                expect([name stringByAppendingString:@", right"], right, 2, 0, 1, latest);
            }
        }
    }

    Finger rolling[] = {{0, 0.6, 60, 40, 2, 1}, {0.2, 0.3, 40, 40, 1, 2}};
    expect(@"fingers that roll slightly", rolling, 2, 1, 0, 0);
    Finger repeated[] = {{0, 1, 60, 40}, {0.2, 0.28, 40, 40}, {0.4, 0.48, 40, 40}, {0.6, 0.68, 80, 40}};
    expect(@"repeated taps during one hold", repeated, 4, 2, 1, 0);
    Finger rapid[] = {{0, 0.6, 60, 40}, {0.03, 0.09, 40, 40}, {0.15, 0.21, 40, 40}};
    expect(@"a second tap before the first is confirmed", rapid, 3, 2, 0, 0);
    Finger afterScroll[] = {{0, 1.2, 60, 30, 0, 0}, {0.01, 0.5, 40, 30, 0, 30}, {0.8, 0.88, 40, 30}};
    expect(@"a tap after a scroll that leaves one finger down", afterScroll, 3, 1, 0, 0);
}

static void checkOtherTouches(void) {
    for (int land = 0; land <= 40; land += 8) {
        for (int lift = -60; lift <= 60; lift += 12) {
            for (int duration = 60; duration <= 240; duration += 60) {
                double second = land / 1000.0;
                double lifts = second + duration / 1000.0;
                Finger pair[] = {{0, lifts + MAX(lift, 0) / 1000.0, 40, 40},
                                 {second, lifts + MAX(-lift, 0) / 1000.0, 60, 42}};
                expect([NSString stringWithFormat:@"two-finger tap landing %d ms and lifting %d ms apart, %d ms long",
                        land, lift, duration], pair, 2, 0, 0, 0);
            }
        }
    }
    for (int lead = 0; lead <= 300; lead += 50) {
        for (int travel = 10; travel <= 40; travel += 15) {
            double second = lead / 1000.0;
            // The finger that landed second lifts first, as a tap would.
            Finger scroll[] = {{0, second + 0.4, 40, 20, 0, travel, second},
                               {second, second + 0.25, 60, 22, 0, travel}};
            expect([NSString stringWithFormat:@"%d mm scroll whose fingers land %d ms apart", travel, lead],
                   scroll, 2, 0, 0, 0);
        }
    }

    Finger resting[] = {{0, 2, 40, 40}, {0.2, 1.2, 60, 40}};
    expect(@"a second finger that rests for a second", resting, 2, 0, 0, 0);
    Finger anchorLifts[] = {{0, 0.3, 40, 40}, {0.2, 0.8, 60, 40}};
    expect(@"the held finger lifts first", anchorLifts, 2, 0, 0, 0);
    Finger bothLift[] = {{0, 0.3, 40, 40}, {0.2, 0.3, 60, 40}};
    expect(@"both fingers lift together", bothLift, 2, 0, 0, 0);
    Finger pointing[] = {{0, 0.6, 40, 40, 60, 0}, {0.2, 0.3, 90, 20}};
    expect(@"a touch while the first finger moves the pointer", pointing, 2, 0, 0, 0);
    Finger slide[] = {{0, 0.6, 60, 40}, {0.2, 0.4, 40, 40, -10, 0}};
    expect(@"a second finger that slides beside a held one", slide, 2, 0, 0, 0);
    Finger anchorSlides[] = {{0, 0.5, 60, 40, 30, 0, 0.2}, {0.2, 0.4, 40, 40}};
    expect(@"a held finger that slides during the tap", anchorSlides, 2, 0, 0, 0);
    Finger movesOff[] = {{0, 0.6, 60, 40, 60, 0, 0.12}, {0.03, 0.12, 40, 40}};
    expect(@"a finger that moves off right after a two-finger touch", movesOff, 2, 0, 0, 0);
    Finger graze[] = {{0, 0.6, 40, 40}, {0.2, 0.21, 60, 40}};
    expect(@"a graze shorter than a tap", graze, 2, 0, 0, 0);
    Finger thumb[] = {{0, 0.8, 60, 15}, {0.3, 0.38, 50, 50}};
    expect(@"a tap above a resting thumb", thumb, 2, 0, 0, 0);
    Finger palm[] = {{0, 0.8, 60, 30}, {0.3, 0.38, 65, 30}};
    expect(@"two patches of one palm", palm, 2, 0, 0, 0);
    Finger three[] = {{0, 0.8, 40, 40}, {0.2, 0.3, 60, 42}, {0.21, 0.3, 78, 40}};
    expect(@"two fingers tapping beside a held one", three, 3, 0, 0, 0);
}

int main(void) {
    @autoreleasepool {
        checkHoldTaps();
        checkOtherTouches();
        if (failures > 0) {
            NSLog(@"hold-tap replay: %d failures", failures);
            return 1;
        }
    }
    return 0;
}
