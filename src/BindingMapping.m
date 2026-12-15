// Builds Current Gestures sections from authored sources and resolved mappings.

#import "BindingMapping.h"

NSDictionary *MGBindingMapping(NSDictionary *binding) {
    NSMutableDictionary *mapping = [[binding mutableCopy] autorelease];
    // Gesture names the device's recognizer. The row already identifies its
    // motion and scope. SourceLine locates the declaration and SourceText quotes it.
    // Config consumes InheritAction while resolving scopes and indexes the
    // source declaration separately for the menu.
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

NSDictionary *MGBindingMenuRow(NSString *application, NSString *gesture, NSDictionary *binding,
                               NSDictionary *source, NSString *action, NSString *detail) {
    NSString *label = [application isEqualToString:@"All Applications"] ? gesture :
        [NSString stringWithFormat:@"%@ · %@", application, gesture];
    NSDictionary *mapping = binding != nil ? MGBindingMapping(binding) : @{};
    return @{@"Gesture": label, @"Action": action, @"Detail": detail,
             @"Comment": source[@"Comment"] ?: @"", @"Source": source ?: @{},
             @"Key": @[label, mapping]};
}

static id pairingKey(NSDictionary *row) {
    NSDictionary *source = row[@"Source"];
    return [source[@"Table"] isEqual:@"SHARED"] ? source : row[@"Key"];
}

static NSString *pairedText(NSString *mouse, NSString *trackpad, NSString *separator) {
    if ([mouse isEqualToString:trackpad])
        return mouse;
    NSMutableArray *parts = [NSMutableArray array];
    if ([mouse length] > 0)
        [parts addObject:[@"Mouse: " stringByAppendingString:mouse]];
    if ([trackpad length] > 0)
        [parts addObject:[@"Trackpad: " stringByAppendingString:trackpad]];
    return [parts componentsJoinedByString:separator];
}

NSArray *MGBindingSections(NSArray *mouseRows, NSArray *trackpadRows,
                           NSDictionary *skippedByDevice) {
    NSMutableDictionary *trackpadByKey = [NSMutableDictionary dictionary];
    for (NSDictionary *row in trackpadRows)
        [trackpadByKey setObject:row forKey:pairingKey(row)];
    NSMutableArray *sharedRows = [NSMutableArray array];
    NSMutableArray *mouseOnly = [NSMutableArray array];
    NSMutableArray *trackpadOnly = [NSMutableArray array];
    NSMutableSet *sharedKeys = [NSMutableSet set];
    for (NSDictionary *row in mouseRows) {
        id key = pairingKey(row);
        NSDictionary *twin = [trackpadByKey objectForKey:key];
        if (twin == nil) {
            [mouseOnly addObject:row];
            continue;
        }
        [sharedKeys addObject:key];
        // The two lines may carry different notes. The row shows the mouse
        // line's note, or the trackpad's when the mouse line has none, and
        // the tooltip names both when they differ.
        NSString *mouseNote = row[@"Source"][@"Comment"];
        NSString *trackpadNote = twin[@"Source"][@"Comment"];
        NSMutableDictionary *merged = [[row mutableCopy] autorelease];
        if ([mouseNote length] == 0 && [trackpadNote length] > 0) {
            merged[@"Source"] = twin[@"Source"];
            merged[@"Comment"] = trackpadNote;
        }
        else if ([trackpadNote length] > 0 && ![mouseNote isEqualToString:trackpadNote])
            [merged setObject:[NSString stringWithFormat:@"Mouse: %@\nTrackpad: %@",
                               mouseNote, trackpadNote]
                       forKey:@"Tooltip"];
        if ([row[@"Source"][@"Table"] isEqual:@"SHARED"]) {
            merged[@"Action"] = pairedText(row[@"Action"], twin[@"Action"], @" · ");
            merged[@"Detail"] = pairedText(row[@"Detail"], twin[@"Detail"], @"\n");
        }
        [sharedRows addObject:merged];
    }
    for (NSDictionary *row in trackpadRows) {
        if (![sharedKeys containsObject:pairingKey(row)])
            [trackpadOnly addObject:row];
    }

    NSArray *sharedSkipped = skippedByDevice[@"Shared"] ?: @[];
    NSArray *mouseSkipped = skippedByDevice[@"Mouse"] ?: @[];
    NSArray *trackpadSkipped = skippedByDevice[@"Trackpad"] ?: @[];
    // A binding both devices carry appears once. The rest fall under the
    // device that has them. With nothing shared, the devices keep their plain
    // names, since "only" would have nothing to contrast with.
    return [sharedRows count] > 0 || [sharedSkipped count] > 0
        ? @[@[@"Mouse and Trackpad", sharedRows, sharedSkipped],
            @[@"Mouse only", mouseOnly, mouseSkipped],
            @[@"Trackpad only", trackpadOnly, trackpadSkipped]]
        : @[@[@"Mouse", mouseRows, mouseSkipped],
            @[@"Trackpad", trackpadRows, trackpadSkipped]];
}
