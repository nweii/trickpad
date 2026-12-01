// Reduces a parsed binding to what it does, so Current Gestures can tell when
// the mouse and the trackpad carry the same mapping. Pure Foundation, so the
// comparison is checked in isolation.

#import <Foundation/Foundation.h>

// Compares resolved actions and per-binding options across devices. The
// caller supplies the scoped gesture label as the other part of the row key.
NSDictionary *MGBindingMapping(NSDictionary *binding);
