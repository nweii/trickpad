// Formats binding-list rows and measures their shared action column without creating a menu.

#import <Foundation/Foundation.h>

@class NSMenuItem;
typedef CGFloat (^MGBindingTextMeasure)(NSString *text);

// Widths are relative to the start of the gesture. Space for the row indent is outside this budget.
CGFloat MGBindingMenuWidth(NSArray<NSDictionary *> *rows, CGFloat availableWidth, MGBindingTextMeasure measure);
NSString *MGBindingMenuLeftText(NSString *gesture, NSString *note, NSString *action,
                                CGFloat availableWidth, MGBindingTextMeasure measure);
NSMenuItem *MGBindingMenuItem(NSDictionary *row, CGFloat availableWidth,
                              MGBindingTextMeasure measure, NSDictionary *dimAttributes);
