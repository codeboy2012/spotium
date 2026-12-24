// Encore pop-ups: drop dialogs whose text sells Premium or an upsell while Hide upsells is on.
#import "Core/SGCore.h"
#import "AdBlock.h"

static char kSGUpsellPopupKey;

static void markPopup(id object) {
    if (object) objc_setAssociatedObject(object, &kSGUpsellPopupKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL popupMarked(id object) {
    return object && objc_getAssociatedObject(object, &kSGUpsellPopupKey) != nil;
}

// valueForKey: raises on a missing key, so only ask keys the object answers to.
static id readPopupKey(id object, NSString *key) {
    return [object respondsToSelector:NSSelectorFromString(key)] ? [object valueForKey:key] : nil;
}

%hook SPTEncorePopUpDialogModel
- (id)initWithTitle:(NSString *)title description:(NSString *)description image:(id)image primaryButtonTitle:(NSString *)primary secondaryButtonTitle:(NSString *)secondary {
    id model = %orig;
    if (model && (SGAdBlockIsSellingText(title) || SGAdBlockIsSellingText(description)
                  || SGAdBlockIsSellingText(primary) || SGAdBlockIsSellingText(secondary))) markPopup(model);
    return model;
}
%end

%hook SPTEncorePopUpDialog
- (void)update:(id)model {
    if (popupMarked(model)) markPopup(self);
    %orig;
}
%end

%hook SPTEncorePopUpPresenter
- (void)presentPopUp:(id)popUp {
    SGAdBlockSawOne(@"Popups");
    id model = readPopupKey(popUp, @"model") ?: popUp;
    id title = readPopupKey(model, @"title") ?: readPopupKey(model, @"dialogTitle");
    id body = readPopupKey(model, @"descriptionText") ?: readPopupKey(model, @"body") ?: readPopupKey(model, @"subtitle");
    if (popupMarked(popUp) || SGAdBlockIsSellingText(title) || SGAdBlockIsSellingText(body)) {
        SGAdBlockCountOne(@"Popups");
        SGLog(@"dropped upsell pop-up %@", [title isKindOfClass:NSString.class] ? title : @"(marked at its model)");
        return;
    }
    %orig;
}
%end

%ctor {
    if (!SGFlag(SGKeyHideUpsells, YES)) return;
    %init;
    SGRequireClasses(@[@"SPTEncorePopUpDialogModel", @"SPTEncorePopUpDialog", @"SPTEncorePopUpPresenter"]);
}
