// The redesign's copy of Native/Appearance/EdgeEffect.x.
// Soft top edge: iOS 27 resolves a scroll view's automatic top edge effect to the hard style, the
// flat dark band under the navigation bar (UIKit.ScrollEdgeEffectView in trees/continuous/1.txt).
// Setting the soft style brings back iOS 26's thin fading blur. Set on every layout pass as well as
// on arrival, in case UIKit resolves the style again after the page appears. Core/SGGlass.m's
// SGSoftenScrollEdge owns the iOS 26 availability check and is a no-op on iOS 18.
#import "Core/SGCore.h"

%hook UIScrollView
- (void)didMoveToWindow {
    %orig;
    if (self.window) SGSoftenScrollEdge(self);
}

- (void)layoutSubviews {
    %orig;
    if (self.window) SGSoftenScrollEdge(self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    if (!SGLiquidGlassScrollEdgeAvailable()) return;
    %init;
}
