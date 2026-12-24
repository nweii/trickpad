// Implements shared contact-quality, physical-click, drag, claiming, and lifecycle rules for trackpad gestures.

#import "TrackpadInteraction.h"

static const float kTrackpadBroadContactMajorAxis = 10.5;
static const float kTrackpadThumbMaximumY = 0.35;
static const float kTrackpadHoldTapMinimumDistanceSquared = 0.0036;
static const float kTrackpadHoldTapMaximumDistanceSquared = 0.0625;
// Lets a one-finger hold-tap reach 0.35 sideways, about 55 mm, where the
// shared limit is 0.25.
static const double kTrackpadOneFingerHoldTapSidewaysRatio = 0.25 / 0.35;
static const float kTrackpadPalmPatchMaximumDistanceSquared = 0.0036;
static const float kTrackpadTapGroupMaximumDistanceSquared = 0.16;
static const float kTrackpadTapGroupThumbMaximumDistanceSquared = 0.4225;
static const float kTrackpadTapGroupThumbMaximumY = 0.35;
static const double kTrackpadPhysicalClickReleaseGrace = 0.5;

const NSSize MGTrackpadHoldTapReferenceMillimeters = {156.0, 110.4};
const NSSize MGTrackpadThreeFingerSwipeReferenceMillimeters = {156.0, 110.4};
const MGTrackpadDistanceScale MGTrackpadNormalizedScale = {1, 1};

static MGTrackpadDistanceScale distanceScale(NSSize millimeters, NSSize reference) {
    // Accept 60–200 mm wide by 40–150 mm high. If either axis is suspect,
    // preserve normalized distances on both axes.
    if (!(millimeters.width >= 60 && millimeters.width <= 200 &&
          millimeters.height >= 40 && millimeters.height <= 150))
        return MGTrackpadNormalizedScale;
    return (MGTrackpadDistanceScale){millimeters.width / reference.width,
                                     millimeters.height / reference.height};
}

MGTrackpadDistanceScale MGTrackpadHoldTapScale(NSSize millimeters) {
    return distanceScale(millimeters, MGTrackpadHoldTapReferenceMillimeters);
}

MGTrackpadDistanceScale MGTrackpadThreeFingerSwipeScale(NSSize millimeters) {
    return distanceScale(millimeters, MGTrackpadThreeFingerSwipeReferenceMillimeters);
}

MGTrackpadSwipeDecision MGTrackpadThreeFingerSwipe(const MGTrackpadSwipeTravel fingers[3],
                                                   int type, MGTrackpadDistanceScale scale) {
    float sumx = 0, sumy = 0;
    int moveDown = 0, moveUp = 0, moveLeft = 0, moveRight = 0;
    for (int i = 0; i < 3; i++) {
        float dx = (fingers[i].x - fingers[i].startX) * scale.x;
        float dy = (fingers[i].y - fingers[i].startY) * scale.y;
        sumx += dx;
        sumy += dy;
        if (dy < -0.08) moveDown++;
        else if (dy > 0.08) moveUp++;
        if (dx < -0.06) moveLeft++;
        else if (dx > 0.06) moveRight++;
    }

    // The first eligible direction owns this frame even before its sum
    // clears the threshold. A repeat skips that direction entirely.
    if (moveDown == 3 && type != MGTrackpadSwipeDown)
        return sumy < -0.35 ? MGTrackpadSwipeDown : MGTrackpadSwipeWait;
    if (moveUp == 3 && type != MGTrackpadSwipeUp)
        return sumy > 0.35 ? MGTrackpadSwipeUp : MGTrackpadSwipeWait;
    if (moveLeft == 3 && type != MGTrackpadSwipeLeft)
        return sumx < -0.30 ? MGTrackpadSwipeLeft : MGTrackpadSwipeWait;
    if (moveRight == 3 && type != MGTrackpadSwipeRight)
        return sumx > 0.30 ? MGTrackpadSwipeRight : MGTrackpadSwipeWait;
    return MGTrackpadSwipeCheckPinch;
}

// Pair and palm distances historically use float arithmetic, drift uses double.
static float contactDistanceSquared(float dx, float dy, MGTrackpadDistanceScale scale) {
    dx *= scale.x;
    dy *= scale.y;
    return dx * dx + dy * dy;
}

BOOL MGTrackpadHoldTapDriftExceeded(double x, double y, double startX, double startY,
                                    MGTrackpadDistanceScale scale) {
    double dx = (x - startX) * scale.x;
    double dy = (y - startY) * scale.y;
    return dx * dx + dy * dy > 0.001;
}

static void observePalmPatchClusters(MGTrackpadInteraction *interaction,
                                     const MGTrackpadContact *contacts, int contactCount,
                                     MGTrackpadDistanceScale holdTapScale) {
    // A patch in any raw frame vetoes the whole sequence. Keep the original
    // normalized veto for every gesture except the one-finger hold-tap.
    for (int i = 0; i < contactCount; i++) {
        for (int j = i + 1; j < contactCount; j++) {
            float dx = contacts[i].x - contacts[j].x;
            float dy = contacts[i].y - contacts[j].y;
            if (contactDistanceSquared(dx, dy, MGTrackpadNormalizedScale) <= kTrackpadPalmPatchMaximumDistanceSquared)
                interaction->palmPatch = YES;
            if (contactDistanceSquared(dx, dy, holdTapScale) <= kTrackpadPalmPatchMaximumDistanceSquared)
                interaction->holdTapPalmPatch = YES;
            if (interaction->palmPatch && interaction->holdTapPalmPatch)
                return;
        }
    }
}

// Counts contacts at fingertip scale, so a resting palm inflates no
// finger-count decision that reads this instead of the raw count.
int MGTrackpadInteractionFingertipScaleContactCount(const MGTrackpadContact *contacts,
                                                    int contactCount) {
    int fingertips = 0;
    for (int i = 0; i < contactCount; i++) {
        if (contacts[i].majorAxis <= kTrackpadBroadContactMajorAxis)
            fingertips++;
    }
    return fingertips;
}

BOOL MGTrackpadInteractionContactsAreEligible(const float *majorAxes,
                                              int contactCount) {
    for (int i = 0; i < contactCount; i++) {
        if (majorAxes[i] > kTrackpadBroadContactMajorAxis)
            return NO;
    }
    return YES;
}

BOOL MGTrackpadInteractionContactsFormHoldTapPair(float firstX,
                                                  float firstY,
                                                  float secondX,
                                                  float secondY) {
    float distanceSquared = contactDistanceSquared(firstX - secondX, firstY - secondY,
                                                   MGTrackpadNormalizedScale);
    return distanceSquared > kTrackpadHoldTapMinimumDistanceSquared &&
           distanceSquared <= kTrackpadHoldTapMaximumDistanceSquared;
}

// Fingers spread farther apart sideways than up and down, so the limit is an
// ellipse. Its height keeps a thumb resting below the fingers from pairing
// with a tap above it.
BOOL MGTrackpadInteractionContactsFormOneFingerHoldTapPair(float firstX,
                                                           float firstY,
                                                           float secondX,
                                                           float secondY,
                                                           MGTrackpadDistanceScale scale) {
    float dx = firstX - secondX;
    float dy = firstY - secondY;
    MGTrackpadDistanceScale sideways = {scale.x * kTrackpadOneFingerHoldTapSidewaysRatio, scale.y};
    return contactDistanceSquared(dx, dy, scale) > kTrackpadHoldTapMinimumDistanceSquared &&
           contactDistanceSquared(dx, dy, sideways) <= kTrackpadHoldTapMaximumDistanceSquared;
}

BOOL MGTrackpadInteractionContactsFormTapGroup(const MGTrackpadContact *contacts,
                                               int contactCount) {
    int thumbCount = 0;
    for (int i = 0; i < contactCount; i++) {
        if (contacts[i].y <= kTrackpadTapGroupThumbMaximumY)
            thumbCount++;
    }
    if (thumbCount > 1)
        return NO;

    for (int i = 0; i < contactCount; i++) {
        for (int j = i + 1; j < contactCount; j++) {
            float dx = contacts[i].x - contacts[j].x;
            float dy = contacts[i].y - contacts[j].y;
            BOOL includesThumb = contacts[i].y <= kTrackpadTapGroupThumbMaximumY ||
                contacts[j].y <= kTrackpadTapGroupThumbMaximumY;
            float maximumDistanceSquared = includesThumb
                ? kTrackpadTapGroupThumbMaximumDistanceSquared
                : kTrackpadTapGroupMaximumDistanceSquared;
            if (dx * dx + dy * dy > maximumDistanceSquared)
                return NO;
        }
    }
    return YES;
}

BOOL MGTrackpadInteractionFiveFingerContactsAreEligible(const float *majorAxes,
                                                        const float *ys,
                                                        int contactCount) {
    int broadContactCount = 0;
    for (int i = 0; i < contactCount; i++) {
        if (majorAxes[i] > kTrackpadBroadContactMajorAxis) {
            broadContactCount++;
            if (broadContactCount > 1 || ys[i] > kTrackpadThumbMaximumY)
                return NO;
        }
    }
    return YES;
}

// Everything the interaction owns itself, leaving the sequence alone. Split out
// because a full lift resets these fields while the sequence keeps state that
// deliberately outlives the contacts.
static void resetInteractionFields(MGTrackpadInteraction *interaction) {
    interaction->broadContact = NO;
    interaction->palmPatch = NO;
    interaction->holdTapPalmPatch = NO;
    interaction->physicalClick = NO;
    interaction->physicalDrag = NO;
    interaction->rawContactsObserved = NO;
    interaction->previousContactCount = 0;
    interaction->previousActiveContactCount = 0;
    interaction->currentContactCount = 0;
    interaction->maximumContactCount = 0;
    interaction->pendingClickContactCount = 0;
    interaction->lastContactX = 0;
    interaction->lastContactY = 0;
    interaction->pendingClickX = 0;
    interaction->pendingClickY = 0;
    interaction->physicalClickContactsLiftedAt = -1;
    interaction->rawContactOnsets = (MGContactOnsetTracker){0};
}

void MGTrackpadInteractionInitialize(MGTrackpadInteraction *interaction) {
    resetInteractionFields(interaction);
    MGGestureSequenceInitialize(&interaction->sequence);
}

void MGTrackpadInteractionObserveRawContacts(MGTrackpadInteraction *interaction,
                                             const MGTrackpadContact *contacts,
                                             int contactCount,
                                             double timestamp,
                                             MGTrackpadDistanceScale holdTapScale) {
    if (interaction->previousActiveContactCount == 0 && contactCount > 0)
        MGTrackpadInteractionInitialize(interaction);

    interaction->rawContactsObserved = YES;
    int identifiers[16];
    int limitedCount = MIN(contactCount, 16);
    for (int i = 0; i < limitedCount; i++)
        identifiers[i] = contacts[i].identifier;
    MGContactOnsetTrackerObserve(&interaction->rawContactOnsets, identifiers,
                                 limitedCount, timestamp);
    observePalmPatchClusters(interaction, contacts, contactCount, holdTapScale);
    for (int i = 0; i < contactCount; i++) {
        if (contacts[i].majorAxis > kTrackpadBroadContactMajorAxis)
            interaction->broadContact = YES;
    }
}

void MGTrackpadInteractionObserveContacts(MGTrackpadInteraction *interaction,
                                          const MGTrackpadContact *contacts,
                                          int contactCount,
                                          double timestamp) {
    BOOL rawContactsObserved = interaction->rawContactsObserved;
    if (!rawContactsObserved && interaction->previousActiveContactCount == 0 && contactCount > 0) {
        MGTrackpadInteractionInitialize(interaction);
        rawContactsObserved = NO;
    }
    if (contactCount > interaction->maximumContactCount)
        interaction->maximumContactCount = contactCount;

    if (!rawContactsObserved) {
        for (int i = 0; i < contactCount; i++) {
            if (contacts[i].majorAxis > kTrackpadBroadContactMajorAxis)
                interaction->broadContact = YES;
        }
    }
    if (contactCount > 0) {
        interaction->lastContactX = contacts[0].x;
        interaction->lastContactY = contacts[0].y;
    }
    interaction->previousContactCount = contactCount;
    interaction->currentContactCount = contactCount;
    interaction->rawContactsObserved = NO;
}

BOOL MGTrackpadInteractionBeginPhysicalClick(MGTrackpadInteraction *interaction,
                                             double pressure,
                                             NSUInteger owner) {
    if (interaction->currentContactCount <= 0 || pressure <= 0 ||
        interaction->broadContact || interaction->palmPatch ||
        !MGGestureSequenceTryClaim(&interaction->sequence, owner))
        return NO;

    interaction->physicalClick = YES;
    interaction->physicalDrag = NO;
    interaction->physicalClickContactsLiftedAt = -1;
    interaction->pendingClickContactCount = MAX(interaction->currentContactCount,
                                                 interaction->maximumContactCount);
    interaction->pendingClickX = interaction->lastContactX;
    interaction->pendingClickY = interaction->lastContactY;
    return YES;
}

// Reports the normalized position of a physical click whose whole contact
// sequence has held one contact, the shape an area-click recognizer needs.
BOOL MGTrackpadInteractionPendingSingleContactClickPosition(const MGTrackpadInteraction *interaction,
                                                            float *outX,
                                                            float *outY) {
    if (!interaction->physicalClick || interaction->pendingClickContactCount != 1)
        return NO;
    *outX = interaction->pendingClickX;
    *outY = interaction->pendingClickY;
    return YES;
}

BOOL MGTrackpadInteractionHasPhysicalClick(const MGTrackpadInteraction *interaction) {
    return interaction->physicalClick;
}

BOOL MGTrackpadInteractionShouldPreservePrimaryClick(const MGTrackpadInteraction *interaction,
                                                     BOOL threeFingerBindingAvailable,
                                                     BOOL fourFingerBindingAvailable) {
    return interaction->physicalClick &&
        ((interaction->pendingClickContactCount == 3 && threeFingerBindingAvailable) ||
         (interaction->pendingClickContactCount == 4 && fourFingerBindingAvailable));
}

void MGTrackpadInteractionRecordPhysicalDrag(MGTrackpadInteraction *interaction) {
    if (interaction->physicalClick)
        interaction->physicalDrag = YES;
}

int MGTrackpadInteractionFinishPhysicalClick(MGTrackpadInteraction *interaction) {
    int contactCount = interaction->physicalClick && !interaction->physicalDrag
        ? interaction->pendingClickContactCount
        : 0;
    BOOL contactsAlreadyLifted = interaction->previousActiveContactCount == 0;
    interaction->physicalClick = NO;
    interaction->physicalDrag = NO;
    interaction->maximumContactCount = interaction->currentContactCount;
    interaction->pendingClickContactCount = 0;
    if (contactsAlreadyLifted)
        MGTrackpadInteractionInitialize(interaction);
    return contactCount;
}

BOOL MGTrackpadInteractionContactsArrivedWithin(const MGTrackpadInteraction *interaction,
                                                const int *identifiers, int contactCount,
                                                double maximumInterval) {
    return MGContactOnsetTrackerContactsArrivedWithin(&interaction->rawContactOnsets,
                                                      identifiers, contactCount,
                                                      maximumInterval);
}

BOOL MGTrackpadInteractionClaimGesture(MGTrackpadInteraction *interaction,
                                       NSUInteger owner) {
    return MGGestureSequenceTryClaim(&interaction->sequence, owner);
}

BOOL MGTrackpadInteractionClaimPalmSafeGesture(MGTrackpadInteraction *interaction,
                                               NSUInteger owner) {
    return MGTrackpadInteractionClaimTap(interaction, owner, NO);
}

BOOL MGTrackpadInteractionClaimTap(MGTrackpadInteraction *interaction,
                                   NSUInteger owner, BOOL oneFingerHoldTap) {
    BOOL patch = oneFingerHoldTap ? interaction->holdTapPalmPatch : interaction->palmPatch;
    if (interaction->broadContact || patch || interaction->physicalClick)
        return NO;
    return MGTrackpadInteractionClaimGesture(interaction, owner);
}

void MGTrackpadInteractionObserveBoundScrollFamily(MGTrackpadInteraction *interaction,
                                                   int activeContactCount,
                                                   int requiredContactCount,
                                                   BOOL (^resolveBinding)(void)) {
    MGGestureSequenceObserveBoundScrollFamily(&interaction->sequence,
                                              activeContactCount,
                                              requiredContactCount,
                                              resolveBinding);
}

BOOL MGTrackpadInteractionSuppressesNativeScroll(const MGTrackpadInteraction *interaction) {
    return MGGestureSequenceSuppressesNativeScroll(&interaction->sequence);
}

BOOL MGTrackpadInteractionSuppressesScrollEvent(MGTrackpadInteraction *interaction,
                                                int64_t scrollPhase,
                                                int64_t momentumPhase) {
    return MGGestureSequenceSuppressesScrollEvent(&interaction->sequence,
                                                  scrollPhase,
                                                  momentumPhase);
}

void MGTrackpadInteractionFinishFrame(MGTrackpadInteraction *interaction,
                                      int activeContactCount) {
    interaction->previousActiveContactCount = activeContactCount;
    if (activeContactCount == 0 && !interaction->physicalClick &&
        interaction->pendingClickContactCount == 0) {
        // The interaction's own fields reset here, but what survives a lift is
        // the sequence's business, so that transition is delegated rather than
        // repeated. Doing both by hand is how the momentum latch got cleared a
        // frame after it was set.
        resetInteractionFields(interaction);
        MGGestureSequenceFinishFrame(&interaction->sequence, 0);
    }
}

void MGTrackpadInteractionExpireStalePhysicalClick(MGTrackpadInteraction *interaction,
                                                   double timestamp) {
    if (!interaction->physicalClick || interaction->previousActiveContactCount > 0) {
        interaction->physicalClickContactsLiftedAt = -1;
        return;
    }
    if (interaction->physicalClickContactsLiftedAt < 0) {
        interaction->physicalClickContactsLiftedAt = timestamp;
        return;
    }
    if (timestamp - interaction->physicalClickContactsLiftedAt >=
        kTrackpadPhysicalClickReleaseGrace) {
        MGTrackpadInteractionInitialize(interaction);
    }
}
