// Checks note fitting, shared column sizing, and the text exposed by a native binding item.

#import <AppKit/AppKit.h>
#import "BindingMenuLayout.h"

static int failures = 0;

static void check(BOOL passed, const char *message) {
    if (!passed) {
        fprintf(stderr, "FAIL  %s\n", message);
        failures++;
    }
}

int main(void) {
    @autoreleasepool {
        MGBindingTextMeasure measure = ^CGFloat(NSString *text) { return text.length * 4; };
        NSString *gesture = @"Ghostty · Hold 1, tap right";
        NSString *note = @"Submit the prompt after reviewing the full command";
        NSString *left = [NSString stringWithFormat:@"%@  %@", gesture, note];
        NSString *action = @"↩";
        CGFloat natural = measure(left) + 24 + measure(action);
        check([MGBindingMenuLeftText(gesture, note, action, 520, measure) isEqual:left],
              "a fitting note longer than 40 characters is shown in full");
        check([MGBindingMenuLeftText(gesture, note, action, natural, measure) isEqual:left],
              "a row that fits exactly keeps its note");
        check([MGBindingMenuLeftText(gesture, nil, action, 520, measure) isEqual:gesture],
              "a row without a note has no trailing spaces");

        CGFloat budget = natural - 16;
        NSString *shortActionLeft = MGBindingMenuLeftText(gesture, note, action, budget, measure);
        NSString *longAction = @"Open in Terminal";
        NSString *longActionLeft = MGBindingMenuLeftText(gesture, note, longAction, budget, measure);
        check([shortActionLeft hasSuffix:@"…"] && [longActionLeft hasSuffix:@"…"] &&
              shortActionLeft.length > longActionLeft.length,
              "a short action leaves room for more of the same note");
        check(measure(shortActionLeft) + 24 + measure(action) == budget &&
              measure(longActionLeft) + 24 + measure(longAction) == budget,
              "each truncated row fits its own action and the full column gap");

        NSString *emojiNote = @"a👩🏽‍💻bcdef";
        CGFloat emojiBudget = measure(@"Tap  a…") + 24 + measure(action);
        check([MGBindingMenuLeftText(@"Tap", emojiNote, action, emojiBudget + 4, measure) isEqual:@"Tap  a…"],
              "a partially fitting emoji is omitted as one composed character");
        check([MGBindingMenuLeftText(@"Tap", note, action, measure(@"Tap  …") + 24 + measure(action), measure)
               isEqual:@"Tap  …"], "an ellipsis alone can mark a shortened note");

        NSDictionary *row = @{@"Gesture": gesture, @"Comment": note, @"Action": action};
        NSDictionary *other = @{@"Gesture": @"Tap", @"Action": longAction};
        check(MGBindingMenuWidth(@[row, other], 520, measure) == natural,
              "the widest real row sets the column across different left and action widths");
        check(MGBindingMenuWidth(@[other, row], budget, measure) == budget,
              "an overlong note caps the shared column");

        NSString *url = @"example://host/full/path";
        NSDictionary *link = @{@"Gesture": gesture, @"Comment": note, @"Action": longAction, @"Detail": url};
        NSDictionary *dim = @{NSForegroundColorAttributeName: [NSColor secondaryLabelColor]};
        NSMenuItem *item = MGBindingMenuItem(link, budget, measure, dim);
        NSString *expectedTitle = [NSString stringWithFormat:@"%@, %@ → %@", gesture, note, longAction];
        check([item.title isEqual:expectedTitle] && [item.accessibilityLabel isEqual:expectedTitle],
              "the plain and accessible titles keep the scope, gesture, full note and action");
        check([item.toolTip isEqual:[NSString stringWithFormat:@"%@\n%@", note, url]],
              "a truncated note and the URL behind its action survive in the tooltip");
        check([item.attributedTitle.string isEqual:[NSString stringWithFormat:@"%@\t%@", longActionLeft, longAction]],
              "the visible title keeps the whole action after one tab");
        check([[item.attributedTitle attribute:NSForegroundColorAttributeName atIndex:0 effectiveRange:NULL]
               isEqual:[NSColor labelColor]] &&
              [[item.attributedTitle attribute:NSForegroundColorAttributeName atIndex:gesture.length + 2 effectiveRange:NULL]
               isEqual:[NSColor secondaryLabelColor]], "the note is dim and the scoped gesture uses label color");

        CGFloat required = measure(gesture) + 24 + measure(longAction);
        check(MGBindingMenuWidth(@[link], required - 1, measure) == required,
              "an overwide gesture and action have enough room in the column");
        NSMenuItem *overwide = MGBindingMenuItem(link, required - 1, measure, dim);
        check([overwide.attributedTitle.string isEqual:[NSString stringWithFormat:@"%@\t%@", gesture, longAction]],
              "even an impossibly small budget preserves the gesture and action");
        NSMutableDictionary *merged = [link mutableCopy];
        NSString *both = [NSString stringWithFormat:@"Mouse: %@\nTrackpad: Submit prompt", note];
        merged[@"Tooltip"] = both;
        check([MGBindingMenuItem(merged, budget, measure, dim).toolTip isEqual:
               [NSString stringWithFormat:@"%@\n%@", both, url]], "a merged tooltip keeps both notes and the URL");
        [merged release];
        NSMenuItem *noNote = MGBindingMenuItem(other, 520, measure, dim);
        check([noNote.title isEqual:@"Tap → Open in Terminal"] && noNote.toolTip == nil,
              "a row without a note omits the comma and the tooltip");
        NSDictionary *withTab = @{@"Gesture": @"Tap", @"Comment": @"Name\tvalue", @"Action": @"↩"};
        NSMenuItem *tabbed = MGBindingMenuItem(withTab, 520, measure, dim);
        check([tabbed.attributedTitle.string isEqual:@"Tap  Name value\t↩"] &&
              [tabbed.toolTip isEqual:@"Name\tvalue"] && [tabbed.title isEqual:@"Tap, Name\tvalue → ↩"],
              "a tab inside a note remains verbatim in help and cannot displace the action");
    }
    if (failures)
        return 1;
    puts("binding menu layout: ok");
    return 0;
}
