// Builds the Current Gestures comparison key from the resolved action and options.

#import "BindingMapping.h"

NSDictionary *MGBindingMapping(NSDictionary *binding) {
    NSMutableDictionary *mapping = [[binding mutableCopy] autorelease];
    // Gesture names the device's recognizer. The row already identifies its
    // motion and scope. SourceLine locates the declaration and SourceText quotes it.
    // Config consumes InheritAction and SourceBindingKey while resolving scopes
    // and indexes SourceComment separately for the menu.
    [mapping removeObjectsForKeys:@[@"Gesture", @"SourceLine", @"SourceText"]];
    if ([binding[@"IsAction"] isEqual:@NO]) {
        // For a keystroke, Command is its original spelling. KeyDisplayName
        // labels the key and ExplicitModifierSides records which sides the user
        // spelled out. KeyCode, HasKey and ModifierFlags determine the events,
        // including which side's modifier is pressed. Built-ins dispatch by Command.
        [mapping removeObjectsForKeys:@[@"Command", @"KeyDisplayName", @"ExplicitModifierSides"]];
    }
    // The dispatcher reads Defer as a boolean. An omitted or false value
    // runs immediately. HapticFeedback, in contrast, inherits when omitted.
    if ([binding[@"Defer"] isEqual:@NO])
        [mapping removeObjectForKey:@"Defer"];
    if (binding[@"Sequence"] != nil) {
        NSMutableArray *steps = [NSMutableArray array];
        for (NSDictionary *step in binding[@"Sequence"])
            [steps addObject:MGBindingMapping(step)];
        mapping[@"Sequence"] = steps;
    }
    return mapping;
}
