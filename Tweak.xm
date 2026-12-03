#import <UIKit/UIKit.h>
#import <objc/runtime.h>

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
static void LogHit(NSString *stage, id object) {
    NSLog(@"[NoSwipePrompt 1.0.2] blocked %@ (%@)", stage, NSStringFromClass([object class]));
}
static BOOL IsSystemPromptBundle(NSBundle *bundle) {
    NSString *p = bundle.bundlePath.lastPathComponent;
    return [@[@"SpringBoard.app", @"CoverSheet.framework", @"SpringBoardUI.framework", @"SpringBoardFoundation.framework"] containsObject:p];
}
%hook NSBundle
- (NSString *)localizedStringForKey:(NSString *)key value:(NSString *)value table:(NSString *)table {
    NSString *result = %orig;
    if (IsSystemPromptBundle(self) && (IsPrompt(result) ||
        [@[@"SWIPE_UP_TO_OPEN", @"SWIPE_UP_TO_UNLOCK", @"SWIPE_UP_TO_ENTER_PASSCODE"] containsObject:key ?: @""])) {
        LogHit(@"localization", self);
        return @"";
    }
    return result;
}
%end
%hook UILabel
- (void)setText:(NSString *)text {
    if (IsPrompt(text)) {
        LogHit(@"label text", self);
        %orig(@"");
    } else { %orig; }
}
- (void)setAttributedText:(NSAttributedString *)text {
    if (IsPrompt(text)) {
        LogHit(@"attributed label text", self);
        %orig([[NSAttributedString alloc] initWithString:@""]);
    } else { %orig; }
}
%end
%group DateSubtitle
%hook SBFLockScreenDateSubtitleView
- (void)setString:(NSString *)text {
    if (IsPrompt(text)) { LogHit(@"date subtitle", self); %orig(@""); }
    else { %orig; }
}
%end
%end
%group Legibility
%hook SBUILegibilityLabel
- (void)setString:(NSString *)text {
    if (IsPrompt(text)) { LogHit(@"legibility label", self); %orig(@""); }
    else { %orig; }
}
%end
%end
%group CallToAction
%hook SBUICallToActionLabel
- (void)setText:(id)text forLanguage:(id)language animated:(BOOL)animated {
    if (IsPrompt(text)) { LogHit(@"call to action", self); %orig(@"", language, NO); }
    else { %orig; }
}
%end
%end

%ctor {
    @autoreleasepool {
        %init;
        Class date = NSClassFromString(@"SBFLockScreenDateSubtitleView");
        Class legibility = NSClassFromString(@"SBUILegibilityLabel");
        Class action = NSClassFromString(@"SBUICallToActionLabel");
        if (date && class_getInstanceMethod(date, @selector(setString:))) { %init(DateSubtitle); }
        if (legibility && class_getInstanceMethod(legibility, @selector(setString:))) { %init(Legibility); }
        if (action && class_getInstanceMethod(action, @selector(setText:forLanguage:animated:))) { %init(CallToAction); }
        NSLog(@"[NoSwipePrompt 1.0.2] loaded; date=%@ legibility=%@ action=%@", date, legibility, action);
    }
}
