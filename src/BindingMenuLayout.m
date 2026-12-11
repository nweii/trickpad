// Fits each note beside its own action and preserves the original text for accessibility and help.

#import "BindingMenuLayout.h"
#import <AppKit/AppKit.h>
#import <math.h>

static const CGFloat actionGap = 24;

// A tab or line break in user text must not start a new column or row.
// Each separator becomes one space in the display only.
static NSString *columnText(NSString *text) {
    NSCharacterSet *breaks = [NSCharacterSet characterSetWithCharactersInString:@"\t\r\n\u2028\u2029"];
    if ([text rangeOfCharacterFromSet:breaks].location == NSNotFound)
        return text;
    return [[text componentsSeparatedByCharactersInSet:breaks] componentsJoinedByString:@" "];
}

static NSString *leftText(NSString *gesture, NSString *note) {
    return columnText(note.length ? [NSString stringWithFormat:@"%@  %@", gesture, note] : gesture);
}

CGFloat MGBindingMenuWidth(NSArray<NSDictionary *> *rows, CGFloat availableWidth, MGBindingTextMeasure measure) {
    CGFloat widest = 0;
    for (NSDictionary *row in rows) {
        NSString *gesture = row[@"Gesture"];
        CGFloat reserved = actionGap + measure(columnText(row[@"Action"]));
        CGFloat natural = measure(leftText(gesture, row[@"Comment"])) + reserved;
        // A long application name or action can exceed the cap even with the note removed.
        CGFloat width = natural <= availableWidth ? natural : MAX(availableWidth, measure(columnText(gesture)) + reserved);
        widest = MAX(widest, width);
    }
    return ceil(widest);
}

NSString *MGBindingMenuLeftText(NSString *gesture, NSString *note, NSString *action,
                                CGFloat availableWidth, MGBindingTextMeasure measure) {
    if (note.length == 0)
        return columnText(gesture);
    CGFloat leftWidth = availableWidth - actionGap - measure(columnText(action));
    NSString *full = leftText(gesture, note);
    if (measure(full) <= leftWidth)
        return full;
    if (measure(leftText(gesture, @"…")) > leftWidth)
        return columnText(gesture);

    // Find the longest prefix that fits with an ellipsis. Both bounds stay
    // between composed characters, including multi-code-point emoji.
    NSUInteger low = 0, high = note.length;
    while (low < high) {
        NSRange character = [note rangeOfComposedCharacterSequenceAtIndex:low + (high - low) / 2];
        NSString *prefix = [note substringToIndex:NSMaxRange(character)];
        if (measure(leftText(gesture, [prefix stringByAppendingString:@"…"])) <= leftWidth)
            low = NSMaxRange(character);
        else
            high = character.location;
    }
    return leftText(gesture, [[note substringToIndex:low] stringByAppendingString:@"…"]);
}

static NSString *plainTitle(NSDictionary *row) {
    NSString *gesture = row[@"Gesture"];
    NSString *note = row[@"Comment"];
    NSString *label = note.length ? [NSString stringWithFormat:@"%@, %@", gesture, note] : gesture;
    return [NSString stringWithFormat:@"%@ → %@", label, row[@"Action"]];
}

static NSString *tooltip(NSDictionary *row) {
    // Shared rows can carry a separate note for each device.
    NSString *note = row[@"Tooltip"] ?: row[@"Comment"];
    NSString *detail = row[@"Detail"];
    if (note.length && detail.length)
        return [NSString stringWithFormat:@"%@\n%@", note, detail];
    return note.length ? note : (detail.length ? detail : nil);
}

NSMenuItem *MGBindingMenuItem(NSDictionary *row, CGFloat availableWidth,
                              MGBindingTextMeasure measure, NSDictionary *dimAttributes) {
    NSString *gesture = row[@"Gesture"];
    NSString *action = columnText(row[@"Action"]);
    NSString *left = MGBindingMenuLeftText(gesture, row[@"Comment"], action, availableWidth, measure);
    NSMutableAttributedString *display = [[[NSMutableAttributedString alloc]
        initWithString:[NSString stringWithFormat:@"%@\t%@", left, action] attributes:dimAttributes] autorelease];
    [display addAttribute:NSForegroundColorAttributeName value:[NSColor labelColor]
                    range:NSMakeRange(0, gesture.length)];

    NSMenuItem *item = [[[NSMenuItem alloc] initWithTitle:@"" action:NULL keyEquivalent:@""] autorelease];
    [item setAttributedTitle:display];
    // AppKit copies the attributed string into the plain title. Restore the
    // full wording after assigning the display text, including for VoiceOver.
    NSString *title = plainTitle(row);
    [item setTitle:title];
    [item setAccessibilityLabel:title];
    [item setToolTip:tooltip(row)];
    return item;
}
