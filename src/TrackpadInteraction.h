// Classifies a trackpad contact sequence and arbitrates among recognizers that could claim it.

#import <Foundation/Foundation.h>
#import "ContactOnsetTracker.h"
#import "GestureSequence.h"

typedef struct {
    int identifier;
    float x;
    float y;
    float majorAxis;
} MGTrackpadContact;

typedef struct {
    double x;
    double y;
} MGTrackpadDistanceScale;

extern const NSSize MGTrackpadHoldTapReferenceMillimeters;
extern const NSSize MGTrackpadThreeFingerSwipeReferenceMillimeters;
extern const MGTrackpadDistanceScale MGTrackpadNormalizedScale;
MGTrackpadDistanceScale MGTrackpadHoldTapScale(NSSize millimeters);
BOOL MGTrackpadHoldTapDriftExceeded(double x, double y, double startX, double startY,
                                    MGTrackpadDistanceScale scale);

typedef struct {
    float startX, startY;
    float x, y;
} MGTrackpadSwipeTravel;

// Direction values match the recognizer's repeat guards. Types 5 and 6 are pinches.
typedef enum {
    MGTrackpadSwipeCheckPinch = -1,
    MGTrackpadSwipeWait = 0,
    MGTrackpadSwipeDown = 1,
    MGTrackpadSwipeUp = 2,
    MGTrackpadSwipeLeft = 3,
    MGTrackpadSwipeRight = 4,
} MGTrackpadSwipeDecision;

MGTrackpadDistanceScale MGTrackpadThreeFingerSwipeScale(NSSize millimeters);
MGTrackpadSwipeDecision MGTrackpadThreeFingerSwipe(const MGTrackpadSwipeTravel fingers[3],
                                                   int type, MGTrackpadDistanceScale scale);

typedef struct {
    BOOL broadContact;
    BOOL palmPatch;
    BOOL holdTapPalmPatch;
    BOOL physicalClick;
    BOOL physicalDrag;
    BOOL rawContactsObserved;
    MGGestureSequence sequence;
    int previousContactCount;
    int previousActiveContactCount;
    int currentContactCount;
    int maximumContactCount;
    int pendingClickContactCount;
    float lastContactX;
    float lastContactY;
    float pendingClickX;
    float pendingClickY;
    double physicalClickContactsLiftedAt;
    MGContactOnsetTracker rawContactOnsets;
} MGTrackpadInteraction;

void MGTrackpadInteractionInitialize(MGTrackpadInteraction *interaction);
void MGTrackpadInteractionObserveRawContacts(MGTrackpadInteraction *interaction,
                                             const MGTrackpadContact *contacts,
                                             int contactCount,
                                             double timestamp,
                                             MGTrackpadDistanceScale holdTapScale);
void MGTrackpadInteractionObserveContacts(MGTrackpadInteraction *interaction,
                                          const MGTrackpadContact *contacts,
                                          int contactCount,
                                          double timestamp);
int MGTrackpadInteractionFingertipScaleContactCount(const MGTrackpadContact *contacts,
                                                    int contactCount);
BOOL MGTrackpadInteractionContactsAreEligible(const float *majorAxes,
                                              int contactCount);
BOOL MGTrackpadInteractionContactsFormHoldTapPair(float firstX,
                                                  float firstY,
                                                  float secondX,
                                                  float secondY);
BOOL MGTrackpadInteractionContactsFormOneFingerHoldTapPair(float firstX,
                                                           float firstY,
                                                           float secondX,
                                                           float secondY,
                                                           MGTrackpadDistanceScale scale);
BOOL MGTrackpadInteractionContactsFormTapGroup(const MGTrackpadContact *contacts,
                                               int contactCount);
BOOL MGTrackpadInteractionFiveFingerContactsAreEligible(const float *majorAxes,
                                                        const float *ys,
                                                        int contactCount);
BOOL MGTrackpadInteractionBeginPhysicalClick(MGTrackpadInteraction *interaction,
                                             double pressure,
                                             NSUInteger owner);
BOOL MGTrackpadInteractionHasPhysicalClick(const MGTrackpadInteraction *interaction);
BOOL MGTrackpadInteractionShouldPreservePrimaryClick(const MGTrackpadInteraction *interaction,
                                                     BOOL threeFingerBindingAvailable,
                                                     BOOL fourFingerBindingAvailable);
BOOL MGTrackpadInteractionPendingSingleContactClickPosition(const MGTrackpadInteraction *interaction,
                                                            float *outX,
                                                            float *outY);
void MGTrackpadInteractionRecordPhysicalDrag(MGTrackpadInteraction *interaction);
int MGTrackpadInteractionFinishPhysicalClick(MGTrackpadInteraction *interaction);
BOOL MGTrackpadInteractionContactsArrivedWithin(const MGTrackpadInteraction *interaction,
                                                const int *identifiers, int contactCount,
                                                double maximumInterval);
BOOL MGTrackpadInteractionClaimGesture(MGTrackpadInteraction *interaction,
                                       NSUInteger owner);
BOOL MGTrackpadInteractionClaimPalmSafeGesture(MGTrackpadInteraction *interaction,
                                               NSUInteger owner);
BOOL MGTrackpadInteractionClaimTap(MGTrackpadInteraction *interaction,
                                   NSUInteger owner, BOOL oneFingerHoldTap);
void MGTrackpadInteractionObserveBoundScrollFamily(MGTrackpadInteraction *interaction,
                                                   int activeContactCount,
                                                   int requiredContactCount,
                                                   BOOL (^resolveBinding)(void));
BOOL MGTrackpadInteractionSuppressesNativeScroll(const MGTrackpadInteraction *interaction);
BOOL MGTrackpadInteractionSuppressesScrollEvent(MGTrackpadInteraction *interaction,
                                                int64_t scrollPhase,
                                                int64_t momentumPhase);
void MGTrackpadInteractionFinishFrame(MGTrackpadInteraction *interaction,
                                      int activeContactCount);
void MGTrackpadInteractionExpireStalePhysicalClick(MGTrackpadInteraction *interaction,
                                                   double timestamp);
