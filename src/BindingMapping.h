// Compares parsed bindings and groups the rows of Current Gestures.
// Pure Foundation, so both operations are checked in isolation.

#import <Foundation/Foundation.h>

// Compares resolved actions and per-binding options across devices. The
// caller supplies the scoped gesture label as the other part of the row key.
NSDictionary *MGBindingMapping(NSDictionary *binding);

// A nil binding represents the "Inherited bindings" row for an app scope.
NSDictionary *MGBindingMenuRow(NSString *application, NSString *gesture, NSDictionary *binding,
                               NSDictionary *source, NSString *action, NSString *detail);

// Each section is [title, live rows, skipped rows]. Shared declaration sources
// take precedence over the resolved mapping key when pairing live rows.
NSArray *MGBindingSections(NSArray *mouseRows, NSArray *trackpadRows,
                           NSDictionary *skippedByDevice);
