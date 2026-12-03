#import <UIKit/UIKit.h>
#import <objc/runtime.h>
%group PromptText
%hook SBUICallToActionLabel
- (void)setText:(id)text forLanguage:(id)language animated:(BOOL)animated {
    %orig(@"", language, NO);
}
%end
%end
static void SuppressPrompt(UIView *container) {
    Ivar ivar = class_getInstanceVariable([container class], "_callToActionLabel");
    if (!ivar) return;
    id label = object_getIvar(container, ivar);
    if (![label isKindOfClass:[UIView class]]) return;
    UIView *view = (UIView *)label;
    view.hidden = YES;
    view.alpha = 0.0;
    view.accessibilityElementsHidden = YES;
}
%group PromptLayout
%hook CSTeachableMomentsContainerView
- (void)_layoutCallToActionLabel {
    SuppressPrompt((UIView *)self);
    %orig;
    SuppressPrompt((UIView *)self);
}
%end
%end
%ctor {
    @autoreleasepool {
        Class label = NSClassFromString(@"SBUICallToActionLabel");
        Class container = NSClassFromString(@"CSTeachableMomentsContainerView");
        if (label && class_getInstanceMethod(label, @selector(setText:forLanguage:animated:))) {
            %init(PromptText);
        }
        if (container && class_getInstanceMethod(container, @selector(_layoutCallToActionLabel))) {
            %init(PromptLayout);
        }
    }
}
