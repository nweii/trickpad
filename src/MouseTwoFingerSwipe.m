// Recognizes a Magic Mouse two-finger swipe in one of four directions from normalized contact positions.

#import "MouseTwoFingerSwipe.h"

#include <math.h>

static const double kMaximumStrokeDuration = 0.60;

// Contact positions run 0 to 1 on each axis of a surface about 51.5 mm wide and
// 90.6 mm tall, so one distance is a smaller fraction vertically. Each vertical
// value below is its horizontal counterpart in the same millimeters: about 4 mm
// for each finger and 11 mm for both together.
static const float kMinimumFingerTravelX = 0.08;
static const float kMinimumCombinedTravelX = 0.22;
static const float kMinimumFingerTravelY = 0.045;
static const float kMinimumCombinedTravelY = 0.125;

// How far either finger may stray across the stroke. A vertical stroke strays
// less than the travel a horizontal one needs, so no stroke satisfies both. A
// stroke that strays on both axes is diagonal and starts over from where it is.
static const float kMaximumDriftY = 0.08;
static const float kMaximumDriftX = 0.08;

void MGMouseTwoFingerSwipeReset(MGMouseTwoFingerSwipe *swipe) {
    swipe->tracking = NO;
    swipe->recognized = NO;
}

static void beginStroke(MGMouseTwoFingerSwipe *swipe,
                        const MGMouseSwipeContact contacts[2], double timestamp) {
    swipe->tracking = YES;
    swipe->startTime = timestamp;
    swipe->start[0] = contacts[0];
    swipe->start[1] = contacts[1];
}

MGMouseSwipeDirection MGMouseTwoFingerSwipeUpdate(MGMouseTwoFingerSwipe *swipe,
                                                  const MGMouseSwipeContact contacts[2],
                                                  double timestamp) {
    if (swipe->recognized)
        return MGMouseSwipeNone;

    if (!swipe->tracking) {
        beginStroke(swipe, contacts, timestamp);
        return MGMouseSwipeNone;
    }

    // The device may report the same two fingers in either order.
    BOOL swapped = contacts[0].identifier == swipe->start[1].identifier;
    const MGMouseSwipeContact *first = &contacts[swapped ? 1 : 0];
    const MGMouseSwipeContact *second = &contacts[swapped ? 0 : 1];
    if (first->identifier != swipe->start[0].identifier ||
        second->identifier != swipe->start[1].identifier ||
        timestamp - swipe->startTime > kMaximumStrokeDuration) {
        beginStroke(swipe, contacts, timestamp);
        return MGMouseSwipeNone;
    }

    float dx[2] = {first->x - swipe->start[0].x, second->x - swipe->start[1].x};
    float dy[2] = {first->y - swipe->start[0].y, second->y - swipe->start[1].y};
    BOOL steadyX = fabsf(dx[0]) < kMaximumDriftX && fabsf(dx[1]) < kMaximumDriftX;
    BOOL steadyY = fabsf(dy[0]) <= kMaximumDriftY && fabsf(dy[1]) <= kMaximumDriftY;

    MGMouseSwipeDirection direction = MGMouseSwipeNone;
    if (steadyY && dx[0] <= -kMinimumFingerTravelX && dx[1] <= -kMinimumFingerTravelX &&
        dx[0] + dx[1] <= -kMinimumCombinedTravelX)
        direction = MGMouseSwipeLeft;
    else if (steadyY && dx[0] >= kMinimumFingerTravelX && dx[1] >= kMinimumFingerTravelX &&
             dx[0] + dx[1] >= kMinimumCombinedTravelX)
        direction = MGMouseSwipeRight;
    else if (steadyX && dy[0] >= kMinimumFingerTravelY && dy[1] >= kMinimumFingerTravelY &&
             dy[0] + dy[1] >= kMinimumCombinedTravelY)
        direction = MGMouseSwipeUp;
    else if (steadyX && dy[0] <= -kMinimumFingerTravelY && dy[1] <= -kMinimumFingerTravelY &&
             dy[0] + dy[1] <= -kMinimumCombinedTravelY)
        direction = MGMouseSwipeDown;

    if (direction != MGMouseSwipeNone)
        swipe->recognized = YES;
    else if (!steadyX && !steadyY)
        beginStroke(swipe, contacts, timestamp);
    return direction;
}
