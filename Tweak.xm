#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static BOOL IsPrompt(id value) {
    if ([value isKindOfClass:NSAttributedString.class])
        value = [(NSAttributedString *)value string];
    if (![value isKindOfClass:NSString.class]) return NO;
    NSString *s = [(NSString *)value lowercaseString];
    // Normalize line breaks, punctuation and spaces, including Korean spacing.
    s = [[s componentsSeparatedByCharactersInSet:[NSCharacterSet alphanumericCharacterSet].invertedSet] componentsJoinedByString:@""];
    static NSSet *phrases;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        phrases = [NSSet setWithArray:@[
            @"위로쓸어올려서잠금해제", @"위로쓸어올려잠금해제",
            @"위로쓸어올려암호입력하기", @"위로쓸어올려서암호입력하기",
            @"위로쓸어올려암호입력", @"위로쓸어올려서암호입력",
            @"위로쓸어올려열기", @"위로쓸어올려서열기",
            @"swipeuptounlock", @"swipeuptoopen", @"swipeuptoenterpasscode",
            @"swipeuptoenteryourpasscode", @"swipeuptousepasscode"
        ]];
    });
    return [phrases containsObject:s];
}
// Preserve all system strings, views, layout, gestures and authentication state.
// Suppress drawing only when the entire text matches a known swipe prompt.
%hook UILabel
- (void)drawTextInRect:(CGRect)rect {
    if (IsPrompt(self.attributedText) || IsPrompt(self.text)) {
        return;
    }
    %orig;
}
%end

%hook CATextLayer
- (void)drawInContext:(CGContextRef)context {
    if (IsPrompt(self.string)) {
        return;
    }
    %orig;
}
%end

%ctor {
    @autoreleasepool {
        %init;
        NSLog(@"[NoSwipePrompt 1.0.3] rendering-only hooks loaded");
    }
}
