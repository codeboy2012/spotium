// Spotify's sleep timer writes its one-minute choice as "1 minutes" in English. Fix that one label
// to "1 minute" in the context menu sheet and the options sheet; leave its font and color alone and
// leave every other string and language untouched.
#import "Core/SGCore.h"

static void fixMinuteLabel(UIView *view) {
    if ([view isKindOfClass:UILabel.class]) {
        UILabel *label = (UILabel *)view;
        if (label.text.length == 9 && [label.text isEqualToString:@"1 minutes"]) {
            NSMutableAttributedString *text = [label.attributedText mutableCopy];
            if (!text) text = [[NSMutableAttributedString alloc] initWithString:@"1 minute" attributes:@{NSFontAttributeName: label.font ?: [UIFont systemFontOfSize:17]}];
            else [text replaceCharactersInRange:NSMakeRange(0, text.length) withString:@"1 minute"];
            label.attributedText = text;
        }
    }
    for (UIView *child in view.subviews) fixMinuteLabel(child);
}

%hook _TtC24ContextMenu_InternalImpl24ContextMenuTableViewCell
- (void)layoutSubviews {
    %orig;
    fixMinuteLabel((UIView *)self);
}
%end

%hook _TtC30PlaybackControl_SleepTimerImpl10OptionCell
- (void)layoutSubviews {
    %orig;
    fixMinuteLabel((UIView *)self);
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"_TtC24ContextMenu_InternalImpl24ContextMenuTableViewCell", @"_TtC30PlaybackControl_SleepTimerImpl10OptionCell"]);
}
