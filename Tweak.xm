#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static BOOL IsPrompt(UIView *view) {
    Class cls = NSClassFromString(@"SBUICallToActionLabel");
    if (cls && [view isKindOfClass:cls]) return YES;
    for (UIView *parent = view.superview; parent; parent = parent.superview) {
        if (![NSStringFromClass(parent.class) isEqualToString:@"CSTeachableMomentsContainerView"]) continue;
        Ivar ivar = class_getInstanceVariable(parent.class, "_callToActionLabel");
        if (ivar && object_getIvar(parent, ivar) == view) return YES;
    }
    return NO;
}

static void Suppress(UIView *view) {
    if (IsPrompt(view)) {
        view.hidden = YES;
        view.alpha = 0;
        return;
    }
    for (UIView *child in view.subviews) Suppress(child);
}

%hook UIView
- (void)setHidden:(BOOL)hidden {
    %orig(IsPrompt(self) ? YES : hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    %orig(IsPrompt(self) ? 0.0 : alpha);
}
- (void)didMoveToSuperview {
    %orig;
    if (IsPrompt(self)) {
        self.hidden = YES;
        self.alpha = 0;
    }
}
%end

%group Container
%hook CSTeachableMomentsContainerView
- (void)layoutSubviews {
    %orig;
    Suppress((UIView *)self);
}
%end
%end

%group Text
%hook SBUICallToActionLabel
- (void)setText:(id)text forLanguage:(id)language animated:(BOOL)animated {
    %orig(@"", language, NO);
}
%end
%end

%ctor {
    @autoreleasepool {
        %init;
        Class container = NSClassFromString(@"CSTeachableMomentsContainerView");
        Class label = NSClassFromString(@"SBUICallToActionLabel");
        if (container) { %init(Container); }
        if (label && class_getInstanceMethod(label, @selector(setText:forLanguage:animated:))) {
            %init(Text);
        }
        NSLog(@"[NoSwipePrompt] loaded; container=%@ label=%@", container, label);
    }
}
