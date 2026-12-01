// Reduces a parsed binding to what it does, so Current Gestures can tell when
// the mouse and the trackpad carry the same mapping. Pure Foundation, so the
// comparison is checked in isolation.

#import <Foundation/Foundation.h>

// The binding without the fields that record where the configuration wrote it
// (gesture name, source line, text, and comment). Two bindings with equal
// mappings do exactly the same thing when their gesture is performed.
NSDictionary *MGBindingMapping(NSDictionary *binding);
