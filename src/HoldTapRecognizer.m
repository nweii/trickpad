// Recognizes a one-finger hold-tap on the trackpad from the order in which two contacts land and lift.

#import "HoldTapRecognizer.h"

// A shorter contact is a graze rather than a tap.
static const double kMinimumTapDuration = 0.020;
// How long the anchor must outlast a tap that landed almost together with it.
static const double kAnchorConfirmation = 0.100;

static int indexOfContact(const MGTrackpadContact *contacts, int contactCount, int identifier) {
    for (int i = 0; i < contactCount; i++) {
        if (contacts[i].identifier == identifier)
            return i;
    }
    return -1;
}

static BOOL hasDrifted(MGTrackpadContact contact, MGTrackpadContact start,
                       MGTrackpadDistanceScale scale) {
    return MGTrackpadHoldTapDriftExceeded(contact.x, contact.y, start.x, start.y, scale);
}

static void beginHolding(MGHoldTapRecognizer *recognizer, MGTrackpadContact anchor,
                         double landedAt) {
    recognizer->phase = MGHoldTapHolding;
    recognizer->anchor = anchor;
    recognizer->anchorLandedAt = landedAt;
}

// The diagonal follows the slant of a hand's fingertips, which puts a finger
// on the right higher as well.
static MGHoldTapResult tapSide(const MGHoldTapRecognizer *recognizer) {
    float anchor = recognizer->anchor.x + recognizer->anchor.y;
    float tap = recognizer->tap.x + recognizer->tap.y;
    return tap < anchor ? MGHoldTapLeft : MGHoldTapRight;
}

// A lone contact is always the anchor of the next tap. It keeps its landing
// time through earlier taps, so tapping can repeat while it stays down.
static MGHoldTapResult observeOneContact(MGHoldTapRecognizer *recognizer,
                                         MGTrackpadContact contact, double timestamp,
                                         double simultaneousInterval, double maximumTapDuration,
                                         MGTrackpadDistanceScale scale) {
    BOOL isAnchor = recognizer->phase != MGHoldTapIdle &&
        contact.identifier == recognizer->anchor.identifier;
    if (!isAnchor) {
        BOOL isTap = recognizer->phase == MGHoldTapTapping &&
            contact.identifier == recognizer->tap.identifier;
        beginHolding(recognizer, contact, isTap ? recognizer->tapLandedAt : timestamp);
        return MGHoldTapNone;
    }

    if (recognizer->phase == MGHoldTapTapping) {
        double duration = timestamp - recognizer->tapLandedAt;
        recognizer->tapLiftedAt = timestamp;
        recognizer->phase = duration >= kMinimumTapDuration && duration <= maximumTapDuration
            ? MGHoldTapConfirming : MGHoldTapHolding;
    }
    if (recognizer->phase != MGHoldTapConfirming) {
        recognizer->phase = MGHoldTapHolding;
        return MGHoldTapNone;
    }

    if (hasDrifted(contact, recognizer->anchor, scale)) {
        recognizer->phase = MGHoldTapHolding;
        return MGHoldTapNone;
    }
    BOOL anchorLed = recognizer->tapLandedAt - recognizer->anchorLandedAt > simultaneousInterval;
    if (!anchorLed && timestamp - recognizer->tapLiftedAt < kAnchorConfirmation)
        return MGHoldTapNone;
    recognizer->phase = MGHoldTapHolding;
    return tapSide(recognizer);
}

static void observeTwoContacts(MGHoldTapRecognizer *recognizer,
                               const MGTrackpadContact *contacts, double timestamp,
                               double maximumTapDuration, MGTrackpadDistanceScale scale) {
    int anchor = recognizer->phase == MGHoldTapIdle ? -1 :
        indexOfContact(contacts, 2, recognizer->anchor.identifier);
    if (anchor < 0 || recognizer->phase == MGHoldTapRejected) {
        recognizer->phase = MGHoldTapRejected;
        return;
    }

    MGTrackpadContact tap = contacts[1 - anchor];
    if (recognizer->phase != MGHoldTapTapping) {
        recognizer->phase = MGHoldTapTapping;
        recognizer->anchor = contacts[anchor];
        recognizer->tap = tap;
        recognizer->tapLandedAt = timestamp;
        if (!MGTrackpadInteractionContactsFormOneFingerHoldTapPair(
                contacts[anchor].x, contacts[anchor].y, tap.x, tap.y, scale))
            recognizer->phase = MGHoldTapRejected;
        return;
    }

    if (tap.identifier != recognizer->tap.identifier ||
        timestamp - recognizer->tapLandedAt > maximumTapDuration ||
        hasDrifted(tap, recognizer->tap, scale))
        recognizer->phase = MGHoldTapRejected;
}

MGHoldTapResult MGHoldTapRecognizerUpdate(MGHoldTapRecognizer *recognizer,
                                          const MGTrackpadContact *contacts,
                                          int contactCount,
                                          double timestamp,
                                          double simultaneousInterval,
                                          double maximumTapDuration,
                                          MGTrackpadDistanceScale scale) {
    if (contactCount == 0) {
        recognizer->phase = MGHoldTapIdle;
        return MGHoldTapNone;
    }
    if (contactCount == 1)
        return observeOneContact(recognizer, contacts[0], timestamp,
                                 simultaneousInterval, maximumTapDuration, scale);

    // A two-finger tap never puts a finger back down while the other stays, so
    // a second tap confirms the first.
    BOOL tapRepeated = recognizer->phase == MGHoldTapConfirming && contactCount == 2 &&
        indexOfContact(contacts, 2, recognizer->anchor.identifier) >= 0;
    MGHoldTapResult result = tapRepeated ? tapSide(recognizer) : MGHoldTapNone;
    if (contactCount == 2)
        observeTwoContacts(recognizer, contacts, timestamp, maximumTapDuration, scale);
    else
        recognizer->phase = MGHoldTapRejected;
    return result;
}
