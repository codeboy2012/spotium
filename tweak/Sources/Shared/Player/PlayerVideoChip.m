#import <objc/runtime.h>
#import "PlayerVideoChip.h"

// Remember what a chip looked like before the helper hid it, so restoring does not overwrite a
// later layout change or another feature's state.
@interface SGVideoChipState : NSObject
@property (nonatomic) CGFloat alpha;
@property (nonatomic) BOOL interactionEnabled;
@property (nonatomic) BOOL accessibilityHidden;
@end

@implementation SGVideoChipState
@end

static char kSGVideoChipStateKey;

static NSString *SGNormalizedVideoText(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return @"";
    NSString *folded = [text stringByFoldingWithOptions:NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch
                                                 locale:[NSLocale localeWithLocaleIdentifier:@"en_US"]];
    NSCharacterSet *letters = NSCharacterSet.alphanumericCharacterSet;
    NSMutableString *clean = [NSMutableString string];
    BOOL space = NO;
    for (NSUInteger i = 0; i < folded.length; i++) {
        unichar c = [folded characterAtIndex:i];
        if ([letters characterIsMember:c]) {
            if (space && clean.length) [clean appendString:@" "];
            space = NO;
            [clean appendFormat:@"%C", c];
        } else {
            space = YES;
        }
    }
    return clean.lowercaseString;
}

static BOOL SGTextIsSwitchToVideo(NSString *raw) {
    NSString *text = SGNormalizedVideoText(raw);
    if (!text.length) return NO;
    if ([text containsString:@"switch to video"]) return YES;
    if ([text containsString:@"switch"] && [text containsString:@"video"]) return YES;
    if ([text containsString:@"video switcher"] || [text containsString:@"video chip"]) return YES;
    return NO;
}

static BOOL SGViewOwnTextMatches(UIView *view) {
    NSMutableArray<NSString *> *labels = [NSMutableArray array];
    if ([view isKindOfClass:UILabel.class]) {
        NSString *text = ((UILabel *)view).text;
        if (text.length) [labels addObject:text];
    }
    if ([view isKindOfClass:UIButton.class]) {
        UIButton *button = (UIButton *)view;
        if (button.currentTitle.length) [labels addObject:button.currentTitle];
        NSString *attributed = [button attributedTitleForState:UIControlStateNormal].string;
        if (attributed.length) [labels addObject:attributed];
        // titleLabel.text can lag behind a reused button's new title until the next layout pass.
        if (!button.currentTitle.length && button.titleLabel.text.length) [labels addObject:button.titleLabel.text];
    }
    if (view.accessibilityLabel.length) [labels addObject:view.accessibilityLabel];
    if (view.accessibilityIdentifier.length) [labels addObject:view.accessibilityIdentifier];
    for (NSString *raw in labels) {
        if (SGTextIsSwitchToVideo(raw)) return YES;
    }
    return NO;
}

// Whether `container` is small and self-contained enough to be the chip itself rather than a whole
// title row or stack of chips. Anything with unrelated text or controls inside is too broad.
static BOOL SGIsChipContainer(UIView *container, UIView *matched, UIView *root) {
    if (!container || container == root) return NO;
    if (container.subviews.count > 6 || container.bounds.size.width > 520 || container.bounds.size.height > 120) return NO;
    for (UIView *v in container.subviews) {
        // Check the whole subtree below the container, including siblings of a matched label.
        NSMutableArray<UIView *> *pending = [NSMutableArray arrayWithObject:v];
        while (pending.count) {
            UIView *item = [pending lastObject];
            [pending removeLastObject];
            if (item != matched) {
                if ([item isKindOfClass:UILabel.class] && ((UILabel *)item).text.length && !SGViewOwnTextMatches(item)) return NO;
                if ([item isKindOfClass:UIControl.class] && !SGViewOwnTextMatches(item)) return NO;
            }
            [pending addObjectsFromArray:item.subviews];
        }
    }
    return YES;
}

static UIView *SGTargetForMatchedView(UIView *view, UIView *root) {
    if (!view || view == root) return nil;
    if ([view isKindOfClass:UIControl.class]) return view;
    NSString *identifier = view.accessibilityIdentifier;
    if (identifier.length && SGTextIsSwitchToVideo(identifier)) return view;
    if ([view isKindOfClass:UILabel.class]) {
        UIView *ancestor = view.superview;
        while (ancestor && ancestor != root) {
            if ([ancestor isKindOfClass:UIControl.class]) return ancestor;
            if (SGIsChipContainer(ancestor, view, root)) return ancestor;
            ancestor = ancestor.superview;
        }
        return view;
    }
    if (!view.subviews.count) return view;
    if (SGIsChipContainer(view, view, root)) return view;
    // A broad container may carry the accessibility label of a chip inside it; ignore the label
    // here so its sibling controls are not hidden, and let the walk below find the real chip.
    return nil;
}

static void SGCollectVideoTargets(UIView *view, UIView *root, NSMutableArray<UIView *> *targets) {
    UIView *target = SGViewOwnTextMatches(view) ? SGTargetForMatchedView(view, root) : nil;
    if (target) {
        BOOL exists = NO;
        for (UIView *existing in targets) {
            if (existing == target) { exists = YES; break; }
        }
        if (!exists) [targets addObject:target];
        return;
    }
    for (UIView *sub in view.subviews) SGCollectVideoTargets(sub, root, targets);
}

static BOOL SGRestoreChip(UIView *view) {
    SGVideoChipState *state = objc_getAssociatedObject(view, &kSGVideoChipStateKey);
    if (!state) return NO;
    view.alpha = state.alpha;
    view.userInteractionEnabled = state.interactionEnabled;
    view.accessibilityElementsHidden = state.accessibilityHidden;
    objc_setAssociatedObject(view, &kSGVideoChipStateKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return YES;
}

static BOOL SGHideChip(UIView *view) {
    SGVideoChipState *state = objc_getAssociatedObject(view, &kSGVideoChipStateKey);
    BOOL changed = NO;
    if (!state) {
        state = [SGVideoChipState new];
        state.alpha = view.alpha;
        state.interactionEnabled = view.userInteractionEnabled;
        state.accessibilityHidden = view.accessibilityElementsHidden;
        objc_setAssociatedObject(view, &kSGVideoChipStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        changed = YES;
    }
    if (view.alpha != 0 || view.userInteractionEnabled || !view.accessibilityElementsHidden) {
        view.alpha = 0;
        view.userInteractionEnabled = NO;
        view.accessibilityElementsHidden = YES;
        changed = YES;
    }
    return changed;
}

static BOOL SGReconcileChipTree(UIView *view, NSSet<UIView *> *targets, BOOL hide) {
    BOOL changed = NO;
    if (hide && [targets containsObject:view]) {
        changed |= SGHideChip(view);
    } else if (objc_getAssociatedObject(view, &kSGVideoChipStateKey)) {
        // Off, or the view was reused for something else since the last pass.
        changed |= SGRestoreChip(view);
    }
    for (UIView *sub in view.subviews) changed |= SGReconcileChipTree(sub, targets, hide);
    return changed;
}

BOOL SGApplyHideSwitchToVideo(UIView *root, BOOL hide) {
    if (!root) return NO;
    if (!hide) return SGReconcileChipTree(root, nil, NO);
    NSMutableArray<UIView *> *targets = [NSMutableArray array];
    SGCollectVideoTargets(root, root, targets);
    return SGReconcileChipTree(root, [NSSet setWithArray:targets], YES);
}
