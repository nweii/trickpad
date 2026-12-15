// Runs parsed bindings through the gesture engine with recording keyboard and speech outputs.

#import <AVFAudio/AVFAudio.h>
#import <Foundation/Foundation.h>
#import <ApplicationServices/ApplicationServices.h>

static NSMutableArray *utterances;
static NSUInteger controlTabs;

@interface RecordingSynthesizer : NSObject
@end

@implementation RecordingSynthesizer
- (BOOL)isSpeaking { return NO; }
- (BOOL)stopSpeakingAtBoundary:(AVSpeechBoundary)boundary { return YES; }
- (void)speakUtterance:(AVSpeechUtterance *)utterance {
    [utterances addObject:[utterance speechString]];
}
@end

#define CGEventSourceKeyState(source, key) false
#define AVSpeechSynthesizer RecordingSynthesizer
#import "jitouch/Jitouch/Gesture.m"
#undef AVSpeechSynthesizer
#undef CGEventSourceKeyState

@interface RecordingKeyboard : NSObject
@end

@implementation RecordingKeyboard
- (void)simulateKey:(NSString *)key ShftDown:(BOOL)shift CtrlDown:(BOOL)control
            AltDown:(BOOL)option CmdDown:(BOOL)command {
    if (![key isEqual:@"Tab"] || !control || shift || option || command) {
        fprintf(stderr, "unexpected shortcut for key %s\n", [key UTF8String]);
        exit(1);
    }
    controlTabs++;
}
@end

static BOOL rewritesClick(NSString *gesture, int device) {
    NSString *command = commandForGesture(gesture, device);
    if (command == nil) {
        NSLog(@"Missing %@ binding for %@", gesture, deviceTypeName[device]);
        exit(1);
    }
    MGMouseButtonLifecycle lifecycle;
    MGMouseButtonLifecycleInitialize(&lifecycle);
    return MGMouseButtonLifecycleShouldRewriteMouseDown(&lifecycle,
        MGMouseButtonDeviceFromEngineDevice(device), command);
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc != 2)
            return 1;
        NSArray *problems = nil;
        NSDictionary *parsed = [Config settingsFromFile:@(argv[1]) problems:&problems];
        if (!parsed || problems.count) {
            NSLog(@"Invalid speech fixture: %@", problems);
            return 1;
        }
        [Settings loadSettings2:parsed];
        utterances = [[NSMutableArray alloc] init];
        keyUtil = (id)[[[RecordingKeyboard alloc] init] autorelease];
        NSString *tap = @"Three-Finger Tap";
        doCommand(tap, TRACKPAD, bindingForGesture(tap, TRACKPAD), @"All Applications");
        if (controlTabs != 1) {
            fprintf(stderr, "next-tab requested %lu Control-Tab shortcuts\n", (unsigned long)controlTabs);
            return 1;
        }
        controlTabs = 0;
        doCommand(tap, MAGICMOUSE, bindingForGesture(tap, MAGICMOUSE), @"All Applications");
        BOOL clicksOK = YES;
        for (int device = TRACKPAD; device <= MAGICMOUSE; device++) {
            if (rewritesClick(@"Three-Finger Click", device)) {
                fprintf(stderr, "%s speech binding rewrote the physical click\n",
                        [deviceTypeName[device] UTF8String]);
                clicksOK = NO;
            }
            NSString *button = device == TRACKPAD ? @"Four-Finger Click" : @"Two-Finger Click";
            if (!rewritesClick(button, device)) {
                fprintf(stderr, "%s button binding missed the physical click\n",
                        [deviceTypeName[device] UTF8String]);
                clicksOK = NO;
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            BOOL spokenOnce = [utterances isEqual:@[@"Next Tab"]];
            printf("say:Next Tab: Control-Tab=%lu, utterances=%lu [%s]\n",
                   (unsigned long)controlTabs, (unsigned long)utterances.count,
                   [[utterances componentsJoinedByString:@", "] UTF8String]);
            exit(controlTabs == 0 && spokenOnce && clicksOK ? 0 : 1);
        });
        dispatch_main();
    }
}
