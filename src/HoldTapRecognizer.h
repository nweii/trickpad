// Recognizes a one-finger hold-tap on the trackpad from the order in which two contacts land and lift.
//
// The contact that lands first is the anchor. The tap is the second contact,
// which must lift while the anchor stays down. Contacts are matched by
// identifier, so their order in the frame carries no meaning.

#import "TrackpadInteraction.h"

typedef enum {
    MGHoldTapNone = 0,
    MGHoldTapLeft,
    MGHoldTapRight,
} MGHoldTapResult;

typedef enum {
    MGHoldTapIdle = 0,
    MGHoldTapHolding,
    MGHoldTapTapping,
    MGHoldTapConfirming,
    MGHoldTapRejected,
} MGHoldTapPhase;

// Zero-initialized state is ready to use.
typedef struct {
    MGHoldTapPhase phase;
    MGTrackpadContact anchor;
    MGTrackpadContact tap;
    double anchorLandedAt;
    double tapLandedAt;
    double tapLiftedAt;
} MGHoldTapRecognizer;

// Pass every frame, including empty ones. Left and right follow the x axis of
// the contacts, so a caller that mirrors x swaps them back.
//
// A tap that lands more than `simultaneousInterval` after the anchor is
// recognized on the frame where it lifts. A closer pair could also be a
// two-finger tap whose fingers lifted unevenly, so it is recognized only once
// the anchor has outlasted the tap.
MGHoldTapResult MGHoldTapRecognizerUpdate(MGHoldTapRecognizer *recognizer,
                                          const MGTrackpadContact *contacts,
                                          int contactCount,
                                          double timestamp,
                                          double simultaneousInterval,
                                          double maximumTapDuration,
                                          MGTrackpadDistanceScale scale);
