// Declares the Magic Mouse two-finger swipe recognizer, which turns one two-contact stroke into at most one direction.

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, MGMouseSwipeDirection) {
    MGMouseSwipeNone = 0,
    MGMouseSwipeLeft,
    MGMouseSwipeRight,
    MGMouseSwipeUp,
    MGMouseSwipeDown,
};

typedef struct {
    int identifier;
    float x;
    float y;
} MGMouseSwipeContact;

typedef struct {
    BOOL tracking;
    BOOL recognized;
    double startTime;
    MGMouseSwipeContact start[2];
} MGMouseTwoFingerSwipe;

// Forgets the stroke. Call it on any frame without exactly two swipe contacts.
void MGMouseTwoFingerSwipeReset(MGMouseTwoFingerSwipe *swipe);

// Reports a direction on the one frame that completes a stroke. After that the
// recognizer stays silent until it is reset, so one stroke acts once.
MGMouseSwipeDirection MGMouseTwoFingerSwipeUpdate(MGMouseTwoFingerSwipe *swipe,
                                                  const MGMouseSwipeContact contacts[2],
                                                  double timestamp);
