// Strips source-location fields from a parsed binding. Every other field,
// including sequence steps, speech text, and defer or feedback settings,
// stays, so a difference in any of them keeps two bindings apart.

#import "BindingMapping.h"

NSDictionary *MGBindingMapping(NSDictionary *binding) {
    NSMutableDictionary *mapping = [[binding mutableCopy] autorelease];
    [mapping removeObjectsForKeys:@[@"Gesture", @"SourceLine", @"SourceText",
                                    @"SourceComment", @"SourceBindingKey"]];
    return mapping;
}
