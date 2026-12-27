// Phase 21 simulator UI checks. Runs the real SGLook/SGModPage/SGPageStyle/Licenses sources in a
// small UIKit app on the iOS simulator and writes a result file into the app's tmp directory:
//   - dependent rows stay in the table, dimmed and disabled, while their switch is off
//   - tapping one nudges the controlling switch and exposes a localized accessibility hint
//   - enabling the switch re-enables the rows in place
//   - long switch notes, slider subtitles, native subtitles and section footers wrap fully
//   - Licenses lists Spotium and every third-party component and opens each full embedded text
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGLook.h"
#import "Settings/SGPageStyle.h"
#import "App/About/About.h"
#import "Shared/Legal/SGLicenseCatalog.h"
#import "Shared/Localization/SGLocalization.h"
#import "Shared/Gestures/Gestures.h"

static int gFailures = 0;
static int gChecks = 0;
static NSMutableArray<NSString *> *gLog;

static void check(BOOL condition, NSString *format, ...) NS_FORMAT_FUNCTION(2, 3);
static void check(BOOL condition, NSString *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:arguments];
    va_end(arguments);
    gChecks++;
    if (!condition) {
        gFailures++;
        [gLog addObject:[@"FAIL: " stringByAppendingString:message]];
        NSLog(@"[phase21ui] FAIL: %@", message);
    } else {
        [gLog addObject:[@"ok: " stringByAppendingString:message]];
    }
}

static void spin(NSTimeInterval seconds) {
    [[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}


static void findViews(UIView *root, Class kind, NSMutableArray *found) {
    if ([root isKindOfClass:kind]) [found addObject:root];
    for (UIView *sub in root.subviews) findViews(sub, kind, found);
}

static UIView *firstView(UIView *root, Class kind) {
    NSMutableArray *found = [NSMutableArray array];
    findViews(root, kind, found);
    return found.firstObject;
}

static NSString *cellText(UITableViewCell *cell) {
    if (!cell) return nil;
    if ([cell.contentConfiguration isKindOfClass:UIListContentConfiguration.class]) {
        UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
        if (content.text.length) return content.text;
        if (content.secondaryText.length) return content.secondaryText;
    }
    NSMutableArray *labels = [NSMutableArray array];
    findViews(cell.contentView, UILabel.class, labels);
    for (UILabel *label in labels) if (label.text.length) return label.text;
    return nil;
}

static UILabel *labelWithText(UIView *root, NSString *text) {
    NSMutableArray *labels = [NSMutableArray array];
    findViews(root, UILabel.class, labels);
    for (UILabel *label in labels) if ([label.text isEqualToString:text]) return label;
    return nil;
}

static void scrollTo(UITableView *table, NSIndexPath *path) {
    if ([table numberOfSections] <= path.section || [table numberOfRowsInSection:path.section] <= path.row) return;
    [table scrollToRowAtIndexPath:path atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
    [table layoutIfNeeded];
}

static UITableViewCell *cellAt(UITableView *table, NSInteger section, NSInteger row) {
    NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
    scrollTo(table, path);
    UITableViewCell *cell = [table cellForRowAtIndexPath:path];
    [cell setNeedsLayout];
    [cell layoutIfNeeded];
    return cell;
}

static UIView *hitAtCenter(UIView *view, UIView *container) {
    [container layoutIfNeeded];
    CGPoint point = [view convertPoint:CGPointMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds)) toView:container];
    return [container hitTest:point withEvent:nil];
}

static const NSString *kLongNote = @"This deliberately long settings note explains every part of the option in enough detail that it cannot fit on two lines on an iPhone. It should wrap onto as many lines as the text needs, stay fully readable, and push the rows below it down instead of clipping or ending with an ellipsis.";

@interface Phase21AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UINavigationController *nav;
@end

@implementation Phase21AppDelegate

- (NSString *)resultPath {
    return [NSTemporaryDirectory() stringByAppendingPathComponent:@"phase21-ui-result.txt"];
}

- (void)finish {
    NSString *summary = [NSString stringWithFormat:@"phase21 UI tests: %d/%d checks passed, %d failures", gChecks - gFailures, gChecks, gFailures];
    [gLog addObject:summary];
    NSString *text = [[gLog componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"];
    [text writeToFile:self.resultPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
    NSLog(@"[phase21ui] %@", summary);
    exit(gFailures ? 1 : 0);
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    gLog = [NSMutableArray array];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    for (NSString *key in defaults.dictionaryRepresentation.allKeys) {
        if ([key hasPrefix:@"phase21."] || [key hasPrefix:@"spotifyglass."]) [defaults removeObjectForKey:key];
    }
    [defaults setInteger:1 forKey:SGKeyAppLanguage];   // English, so expected copy is deterministic.
    SGSetEnabled(SGKeyRedesign, YES);

    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window.backgroundColor = UIColor.blackColor;
    SGModPage *root = [[SGModPage alloc] initWithTitle:@"Root" intro:nil sections:@[] footer:nil];
    root.look = YES;
    self.nav = [[UINavigationController alloc] initWithRootViewController:root];
    self.window.rootViewController = self.nav;
    [self.window makeKeyAndVisible];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self run];
    });
    return YES;
}

- (void)run {
    // ---- preference and gesture guards ----
    [NSUserDefaults.standardUserDefaults setObject:@[@"bad"] forKey:@"phase21.corrupt"];
    check(SGFlag(@"phase21.corrupt", YES) == YES, @"a corrupt scalar switch uses its fallback");
    check(SGInt(@"phase21.corrupt", 7) == 7, @"a corrupt scalar integer uses its fallback");
    [NSUserDefaults.standardUserDefaults removeObjectForKey:@"phase21.corrupt"];
    [NSUserDefaults.standardUserDefaults setInteger:99 forKey:SGKeyGestureSplit];
    check(SGGestureSplit() == 1, @"an out-of-range gesture split clamps to three columns");
    NSInteger columns = 0, rows = 0;
    SGGestureGrid(&columns, &rows);
    check(columns == 3 && rows == 1, @"the clamped split gives a 3x1 grid");
    [NSUserDefaults.standardUserDefaults setObject:@{@"3x1": @[@999, @1, @2]} forKey:SGKeyGestureZones];
    NSArray<NSNumber *> *zones = SGGestureZones();
    check(zones.count == 3 && zones[0].integerValue == SGGestureSeekBack,
          @"an out-of-range gesture action falls back to the default grid");
    SGSetGestureZone(0, (SGGestureAction)999);
    check(SGGestureZones()[0].integerValue == SGGestureSeekBack, @"an invalid gesture action cannot be stored");
    SGSetGestureZone(0, SGGestureNextTrack);
    check(SGGestureZones()[0].integerValue == SGGestureNextTrack, @"a valid gesture action is stored");
    for (NSString *k in @[SGKeyGestureSplit, SGKeyGestureZones]) [NSUserDefaults.standardUserDefaults removeObjectForKey:k];

    // ---- dependent rows ----
    NSString *parentKey = @"phase21.parent";
    NSString *depSwitchKey = @"phase21.dependentSwitch";
    NSString *depSliderKey = @"phase21.dependentSlider";
    NSString *cardParentKey = @"phase21.cardParent";
    NSString *cardDepKey = @"phase21.cardDependent";
    SGSetEnabled(parentKey, NO);
    SGSetEnabled(depSwitchKey, NO);
    SGSetEnabled(depSliderKey, NO);
    SGSetEnabled(cardParentKey, NO);
    SGSetEnabled(cardDepKey, NO);

    __block __weak SGModPage *weakPage = nil;
    SGModRow *parent = SGSwitchRow(@"Parent feature", @"Enables the other controls", parentKey);
    parent.noRestart = YES;
    SGModRow *depSwitch = SGOptionRow(@"Dependent switch", @"Only works with Parent feature on", depSwitchKey);
    depSwitch.noRestart = YES;
    depSwitch.visible = ^BOOL { return SGEnabled(parentKey); };
    __block double sliderValue = 3;
    SGModRow *depSlider = SGSliderRow(@"Dependent slider", @"Only works with Parent feature on", 0, 10, 1,
        ^double { return sliderValue; }, ^(double value) { sliderValue = value; },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%.0f", value]; });
    depSlider.visible = ^BOOL { return SGEnabled(parentKey); };
    SGModRow *hiddenStatus = SGStatRow(@"Transient status", ^NSString *{ return @"Only while Parent feature is on"; });
    hiddenStatus.visible = ^BOOL { return SGEnabled(parentKey); };
    hiddenStatus.hidesWhenUnavailable = YES;

    __block BOOL cardParentOn = NO;
    SGModRow *cardParent = SGLookSwitchRow(@"Card parent", @"Controls the card dependent row", ^BOOL { return cardParentOn; }, ^(BOOL on) {
        cardParentOn = on;
        SGSetEnabled(cardParentKey, on);
        [weakPage reloadLook];
    });
    SGModRow *cardDep = SGOptionRow(@"Card dependent", @"Only works with Card parent on", cardDepKey);
    cardDep.noRestart = YES;
    cardDep.visible = ^BOOL { return cardParentOn; };
    cardDep.controllingRow = cardParent;

    SGModRow *longCardSwitch = SGLookSwitchRow(@"Long note switch", (NSString *)kLongNote, ^BOOL { return YES; }, ^(BOOL on) {});
    SGModRow *longLookSlider = SGSliderRow(@"Long note slider", (NSString *)kLongNote, 0, 10, 1,
        ^double { return 4; }, ^(double value) {}, ^NSString *(double value) { return @"4"; });
    SGModRow *longNativeRow = SGSwitchRow(@"Long native subtitle", (NSString *)kLongNote, @"phase21.nativeLong");
    longNativeRow.noRestart = YES;

    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Dependent fixture" intro:nil sections:@[
        SGSection(@"Feature", @[parent, depSwitch, depSlider, hiddenStatus]),
        SGSection(@"Card feature", @[cardParent, cardDep]),
        SGNotedSection(@"Long notes", @[longCardSwitch, longLookSlider, longNativeRow], (NSString *)kLongNote),
    ] footer:(NSString *)kLongNote];
    page.look = YES;
    weakPage = page;
    [self.nav pushViewController:page animated:NO];
    spin(0.2);
    UITableView *table = page.tableView;
    [table layoutIfNeeded];

    check(table.numberOfSections == 3, @"fixture keeps three sections");
    check([table numberOfRowsInSection:0] == 3, @"dependent switch and slider stay in the table while off, status row hides");
    check([table numberOfRowsInSection:1] == 2, @"card-dependent row stays in the table while its parent is off");
    check([table numberOfRowsInSection:2] == 3, @"long-note rows are present");

    UITableViewCell *parentCell = cellAt(table, 0, 0);
    UISwitch *parentSwitch = (UISwitch *)firstView(parentCell, UISwitch.class);
    check(parentSwitch != nil && !parentSwitch.isOn, @"parent switch starts off");
    check([parentSwitch.accessibilityLabel isEqualToString:@"Parent feature"], @"switch control carries the row title for VoiceOver");
    UITableViewCell *depCell = cellAt(table, 0, 1);
    UISwitch *depToggle = (UISwitch *)firstView(depCell, UISwitch.class);
    check(depCell != nil && fabs(depCell.contentView.alpha - 0.42) < 0.01, @"disabled dependent switch is dimmed");
    check(depToggle != nil && !depToggle.isEnabled && !depToggle.userInteractionEnabled, @"disabled dependent switch cannot be toggled");
    check(depCell.selectionStyle == UITableViewCellSelectionStyleDefault, @"disabled dependent row accepts a tap for the nudge");
    NSString *expectedHint = @"Turn on Parent feature to change this setting.";
    check([depCell.accessibilityHint isEqualToString:expectedHint], @"disabled switch exposes the localized hint (%@)", depCell.accessibilityHint);
    check([depToggle.accessibilityHint isEqualToString:expectedHint], @"disabled switch control also exposes the hint");
    UIView *switchHit = hitAtCenter(depToggle, depCell);
    check(switchHit != depToggle && [switchHit isDescendantOfView:depCell],
          @"disabled switch lets the row receive hit-testing");

    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:0]];
    parentCell = cellAt(table, 0, 0);
    check([parentCell.contentView.layer animationKeys].count > 0, @"tapping a disabled switch row nudges the controlling switch cell");
    check([[parentCell.contentView.layer animationKeys] containsObject:@"sg.dependent.nudge"], @"nudge uses the dedicated keyframe animation");

    UITableViewCell *sliderCell = cellAt(table, 0, 2);
    UISlider *depUISlider = (UISlider *)firstView(sliderCell, UISlider.class);
    check(depUISlider != nil && !depUISlider.isEnabled, @"disabled dependent slider cannot be moved");
    check(depUISlider != nil && !depUISlider.userInteractionEnabled, @"disabled dependent slider lets taps through to the row");
    check(fabs(sliderCell.contentView.alpha - 0.42) < 0.01, @"disabled dependent slider is dimmed");
    check([sliderCell.accessibilityHint isEqualToString:expectedHint], @"disabled slider exposes the localized hint (%@)", sliderCell.accessibilityHint);
    check([depUISlider.accessibilityHint isEqualToString:expectedHint], @"disabled slider control exposes the localized hint (%@)", depUISlider.accessibilityHint);
    UIView *sliderHit = hitAtCenter(depUISlider, sliderCell);
    check(sliderHit != depUISlider && [sliderHit isDescendantOfView:sliderCell],
          @"disabled slider row receives hit-testing instead of the slider");
    [parentCell.contentView.layer removeAllAnimations];
    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:2 inSection:0]];
    parentCell = cellAt(table, 0, 0);
    check([[parentCell.contentView.layer animationKeys] containsObject:@"sg.dependent.nudge"], @"tapping a disabled slider row nudges the controlling switch");

    // Turning the parent on re-enables both rows in place without adding rows.
    parentSwitch = (UISwitch *)firstView(parentCell, UISwitch.class);
    [parentSwitch setOn:YES animated:NO];
    [parentSwitch sendActionsForControlEvents:UIControlEventValueChanged];
    spin(0.2);
    check(SGFlag(parentKey, NO) == YES, @"parent switch stores its new value");
    check([table numberOfRowsInSection:0] == 4, @"enabling the parent keeps dependent rows and shows the status row");
    depCell = cellAt(table, 0, 1);
    depToggle = (UISwitch *)firstView(depCell, UISwitch.class);
    check(fabs(depCell.contentView.alpha - 1) < 0.01, @"enabled dependent switch is no longer dimmed");
    check(depToggle.isEnabled && depToggle.userInteractionEnabled, @"enabled dependent switch can be toggled");
    check(depCell.accessibilityHint.length == 0, @"enabled row clears the dependent hint");
    sliderCell = cellAt(table, 0, 2);
    depUISlider = (UISlider *)firstView(sliderCell, UISlider.class);
    check(depUISlider.isEnabled && fabs(sliderCell.contentView.alpha - 1) < 0.01, @"enabled dependent slider works again");
    check(depUISlider.userInteractionEnabled && [depUISlider.accessibilityHint isEqualToString:@"Only works with Parent feature on"],
          @"enabled dependent slider accepts touches and restores its subtitle hint");
    UIView *enabledSliderHit = hitAtCenter(depUISlider, sliderCell);
    check(enabledSliderHit == depUISlider, @"enabled slider receives hit-testing itself");

    parentCell = cellAt(table, 0, 0);
    parentSwitch = (UISwitch *)firstView(parentCell, UISwitch.class);
    [parentSwitch setOn:NO animated:NO];
    [parentSwitch sendActionsForControlEvents:UIControlEventValueChanged];
    spin(0.2);
    depCell = cellAt(table, 0, 1);
    depToggle = (UISwitch *)firstView(depCell, UISwitch.class);
    check([table numberOfRowsInSection:0] == 3 && !depToggle.isEnabled && fabs(depCell.contentView.alpha - 0.42) < 0.01,
          @"turning the parent off disables the rows again in place");

    // Card parent nudge and control.
    UITableViewCell *cardParentCell = cellAt(table, 1, 0);
    UITableViewCell *cardDepCell = cellAt(table, 1, 1);
    check(cardDepCell != nil && fabs(cardDepCell.contentView.alpha - 0.42) < 0.01, @"card-dependent row is dimmed while off");
    UIView *cardDepHit = hitAtCenter(cardDepCell, cardDepCell);
    check(cardDepHit != nil && [cardDepHit isDescendantOfView:cardDepCell],
          @"disabled card-dependent row receives hit-testing for the nudge");
    check([cardDepCell.accessibilityHint isEqualToString:@"Turn on Card parent to change this setting."],
          @"card-dependent row names the custom switch in its hint (%@)", cardDepCell.accessibilityHint);
    [table.delegate tableView:table didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:1]];
    cardParentCell = cellAt(table, 1, 0);
    check([[cardParentCell.contentView.layer animationKeys] containsObject:@"sg.dependent.nudge"], @"card switch cell receives the nudge animation");
    UISwitch *cardToggle = (UISwitch *)firstView(cardParentCell, UISwitch.class);
    check(cardToggle != nil, @"custom card switch has a UISwitch");
    if (cardToggle) {
        [cardToggle setOn:YES animated:NO];
        [cardToggle sendActionsForControlEvents:UIControlEventValueChanged];
        spin(0.2);
        cardDepCell = cellAt(table, 1, 1);
        check(fabs(cardDepCell.contentView.alpha - 1) < 0.01, @"custom card switch enables its dependent row");
        check(cardParentOn, @"custom card switch updates its own state");
    }

    // ---- long notes wrap ----
    CGFloat width = MAX(120, table.bounds.size.width - table.layoutMargins.left - table.layoutMargins.right);
    CGFloat longSwitchHeight = SGLookSwitchRowHeight((NSString *)kLongNote, NO, width);
    check(longSwitchHeight > 72, @"long card switch calculates a taller row (%.0fpt)", longSwitchHeight);
    check(SGLookSwitchRowHeight(@"Short note", NO, width) == 72, @"short card switch keeps the minimum height");
    UITableViewCell *longCardCell = cellAt(table, 2, 0);
    CGRect longCardRect = [table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:2]];
    check(longCardRect.size.height >= longSwitchHeight - 1, @"long card switch row gets the calculated height (%.0fpt)", longCardRect.size.height);
    UILabel *longCardNote = labelWithText(longCardCell, (NSString *)kLongNote);
    check(longCardNote != nil && longCardNote.numberOfLines == 0, @"long card switch note has unlimited lines");
    if (longCardNote) {
        CGFloat needed = ceil([longCardNote sizeThatFits:CGSizeMake(longCardNote.bounds.size.width, CGFLOAT_MAX)].height);
        check(longCardNote.bounds.size.height >= needed - 1, @"long card note frame is tall enough for all its text (%.0f >= %.0f)",
              longCardNote.bounds.size.height, needed);
        check(CGRectGetMaxY(longCardNote.frame) <= longCardCell.bounds.size.height + 0.5, @"long card note stays inside its row");
    }

    UITableViewCell *longSliderCell = cellAt(table, 2, 1);
    CGRect longSliderRect = [table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:1 inSection:2]];
    check(longSliderRect.size.height > 88, @"long slider note grows the slider row (%.0fpt)", longSliderRect.size.height);
    NSMutableArray *sliderLabels = [NSMutableArray array];
    findViews(longSliderCell, UILabel.class, sliderLabels);
    UILabel *longSliderLabel = nil;
    for (UILabel *label in sliderLabels) if ([label.text isEqualToString:(NSString *)kLongNote]) longSliderLabel = label;
    UISlider *longSlider = (UISlider *)firstView(longSliderCell, UISlider.class);
    check(longSliderLabel != nil && longSliderLabel.numberOfLines == 0, @"long slider subtitle has unlimited lines");
    if (longSliderLabel && longSlider) {
        CGFloat needed = ceil([longSliderLabel sizeThatFits:CGSizeMake(longSliderLabel.bounds.size.width, CGFLOAT_MAX)].height);
        check(longSliderLabel.bounds.size.height >= needed - 1, @"long slider subtitle frame covers all its text (%.0f >= %.0f)",
              longSliderLabel.bounds.size.height, needed);
        check(CGRectGetMaxY(longSliderLabel.frame) <= longSlider.frame.origin.y + 0.5, @"slider sits below the wrapped subtitle");
    }

    NSMutableArray *footers = [NSMutableArray array];
    UIView *footer = [table.delegate tableView:table viewForFooterInSection:2];
    [footer setNeedsLayout];
    [footer layoutIfNeeded];
    if (footer) findViews(footer, UILabel.class, footers);
    UILabel *footerLabel = footers.firstObject;
    CGFloat footerHeight = [table.delegate tableView:table heightForFooterInSection:2];
    check(footerLabel != nil && footerLabel.numberOfLines == 0, @"long section footer has unlimited lines");
    check(footerHeight > 30, @"long section footer is taller than one line (%.0fpt)", footerHeight);
    if (footerLabel) {
        CGFloat needed = ceil([footerLabel sizeThatFits:CGSizeMake(MAX(100, footerLabel.bounds.size.width), CGFLOAT_MAX)].height);
        check(footerLabel.bounds.size.height >= needed - 1, @"long section footer frame covers all its text (%.0f >= %.0f)",
              footerLabel.bounds.size.height, needed);
    }
    check([table.delegate tableView:table heightForFooterInSection:2] > 30, @"section footer stays wrapped as well");

    // Long native subtitle on a non-look page: the cell's own configuration wraps it.
    SGModPage *native = [[SGModPage alloc] initWithTitle:@"Native fixture" intro:nil sections:@[
        SGSection(nil, @[SGSwitchRow(@"Native switch", (NSString *)kLongNote, @"phase21.nativeLongSwitch")]),
    ] footer:nil];
    [self.nav pushViewController:native animated:NO];
    spin(0.2);
    [native.tableView layoutIfNeeded];
    UITableViewCell *nativeCell = cellAt(native.tableView, 0, 0);
    UIListContentConfiguration *nativeContent = [nativeCell.contentConfiguration isKindOfClass:UIListContentConfiguration.class]
        ? (UIListContentConfiguration *)nativeCell.contentConfiguration : nil;
    check(nativeContent != nil && nativeContent.secondaryTextProperties.numberOfLines == 0,
          @"native row subtitle configuration wraps without a line limit");
    CGRect nativeRect = [native.tableView rectForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]];
    check(nativeRect.size.height > 60, @"native long subtitle row grows to fit (%.0fpt)", nativeRect.size.height);

    // ---- switch row tap, choice fallback, modal close ----
    [self.nav popViewControllerAnimated:NO];
    NSString *choiceKey = @"phase21.choice";
    [NSUserDefaults.standardUserDefaults setInteger:99 forKey:choiceKey];
    SGModRow *choice = SGChoiceRow(@"Choice row", nil, choiceKey, @[@"First", @"Second", @"Third"], 2);
    SGModRow *tapRow = SGOptionRow(@"Row tap switch", nil, @"phase21.rowTap");
    tapRow.noRestart = YES;
    SGModPage *fixture = [[SGModPage alloc] initWithTitle:@"Control fixture" intro:nil
                                                   sections:@[SGSection(nil, @[choice, tapRow])] footer:nil];
    fixture.look = YES;
    [self.nav pushViewController:fixture animated:NO];
    spin(0.2);
    [fixture.tableView layoutIfNeeded];
    UITableViewCell *choiceCell = cellAt(fixture.tableView, 0, 0);
    check([choiceCell.accessibilityValue isEqualToString:@"Third"],
          @"an invalid choice index shows the row's fallback value (%@)", choiceCell.accessibilityValue);
    NSIndexPath *tapPath = [NSIndexPath indexPathForRow:1 inSection:0];
    [fixture.tableView.delegate tableView:fixture.tableView didSelectRowAtIndexPath:tapPath];
    spin(0.1);
    check(SGFlag(@"phase21.rowTap", NO) == YES, @"selecting a switch row toggles its switch");
    UITableViewCell *tapCell = cellAt(fixture.tableView, 0, 1);
    UISwitch *tapSwitch = (UISwitch *)firstView(tapCell, UISwitch.class);
    check(tapSwitch.isOn, @"the switch control shows the row-selected value");
    [fixture.tableView.delegate tableView:fixture.tableView didSelectRowAtIndexPath:tapPath];
    spin(0.1);
    check(SGFlag(@"phase21.rowTap", NO) == NO, @"selecting the row again toggles the switch back");
    UIViewController *choiceTop = choice.page ? choice.page() : nil;
    check([NSStringFromClass(choiceTop.class) isEqualToString:@"SGChoicePage"],
          @"the choice row builds its choice list");
    if ([choiceTop isKindOfClass:UITableViewController.class]) {
        [self.nav pushViewController:choiceTop animated:NO];
        spin(0.2);
        UITableView *choiceTable = ((UITableViewController *)choiceTop).tableView;
        [choiceTable layoutIfNeeded];
        UITableViewCell *fallbackCell = cellAt(choiceTable, 0, 2);
        check((fallbackCell.accessibilityTraits & UIAccessibilityTraitSelected) != 0 &&
              [fallbackCell.accessoryView isKindOfClass:UIImageView.class],
              @"an invalid stored index marks the fallback choice as selected");
        [self.nav popViewControllerAnimated:NO];
        spin(0.1);
    }
    [self.nav popViewControllerAnimated:NO];
    spin(0.1);
    for (NSString *k in @[choiceKey, @"phase21.rowTap"]) [NSUserDefaults.standardUserDefaults removeObjectForKey:k];

    // ---- licenses page ----
    [self.nav popViewControllerAnimated:NO];
    UIViewController *licenses = SGLicensesPage();
    [self.nav pushViewController:licenses animated:NO];
    spin(0.2);
    UITableView *licenseTable = [licenses isKindOfClass:UITableViewController.class] ? ((UITableViewController *)licenses).tableView : (UITableView *)firstView(licenses.view, UITableView.class);
    [licenseTable layoutIfNeeded];
    check([licenses.title isEqualToString:@"Licenses"], @"licenses page uses the localized title (%@)", licenses.title);
    check(licenseTable.numberOfSections == 2, @"licenses page has an own-license section and a third-party section");
    check([licenseTable numberOfRowsInSection:0] == 1, @"own-license section lists Spotium once");
    check([licenseTable numberOfRowsInSection:1] == 6, @"third-party section lists all six components");
    UITableViewCell *spotCell = cellAt(licenseTable, 0, 0);
    check([cellText(spotCell) isEqualToString:@"Spotium"], @"Spotium row has its component name");
    NSMutableArray *licenseLabels = [NSMutableArray array];
    findViews(spotCell.contentView, UILabel.class, licenseLabels);
    BOOL sawGPL = NO;
    for (UILabel *label in licenseLabels) if ([label.text containsString:@"GNU General Public License v3.0"]) sawGPL = YES;
    check(sawGPL, @"Spotium row shows its localized license subtitle");
    NSArray<SGLicenseDocument *> *docs = SGLicenseDocuments();
    check(docs.count == 7, @"seven license documents are available in the UI harness");
    // The license rows push with animated:YES. UIKit transitions do not advance while a nested
    // run loop pumps inside this GCD block, so the remaining steps are scheduled with
    // dispatch_after on the top-level main run loop instead.
    [self runLicenseAtIndex:0 licenses:licenses table:licenseTable docs:docs];
}

// Continue on the top-level main run loop until `condition` holds or the deadline passes.
- (void)waitUntil:(BOOL (^)(void))condition deadline:(NSDate *)deadline then:(void (^)(void))then {
    // Always let one main-loop turn pass before the first check, so an animated push has started
    // and installed its transition coordinator on every OS version.
    __weak Phase21AppDelegate *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.03 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        Phase21AppDelegate *strongSelf = weakSelf;
        if (!strongSelf) return;
        if (condition() || deadline.timeIntervalSinceNow <= 0) {
            then();
            return;
        }
        [strongSelf waitUntil:condition deadline:deadline then:then];
    });
}

- (void)runLicenseAtIndex:(NSUInteger)index licenses:(UIViewController *)licenses
                    table:(UITableView *)licenseTable docs:(NSArray<SGLicenseDocument *> *)docs {
    if (index >= docs.count) {
        [self runLocalizedLicenseCheckWithLicenses:licenses];
        return;
    }
    SGLicenseDocument *doc = docs[index];
    NSInteger section = index == 0 ? 0 : 1;
    NSInteger row = index == 0 ? 0 : (NSInteger)index - 1;
    UITableViewCell *rowCell = cellAt(licenseTable, section, row);
    check([cellText(rowCell) isEqualToString:doc.name], @"license row %lu is %@", (unsigned long)index, doc.name);
    [licenseTable.delegate tableView:licenseTable didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:section]];
    __weak Phase21AppDelegate *weakSelf = self;
    [self waitUntil:^BOOL{
        UIViewController *candidate = weakSelf.nav.topViewController;
        return candidate != licenses && candidate.isViewLoaded && weakSelf.nav.transitionCoordinator == nil;
    } deadline:[NSDate dateWithTimeIntervalSinceNow:3.0] then:^{
        Phase21AppDelegate *strongSelf = weakSelf;
        if (!strongSelf) return;
        UIViewController *top = strongSelf.nav.topViewController;
        check(top != licenses && [top.title isEqualToString:doc.name], @"selecting %@ opens its text page", doc.name);
        UITextView *textView = (UITextView *)firstView(top.view, UITextView.class);
        check(textView != nil, @"%@ text page has a text view", doc.name);
        if (textView) {
            check([textView.text isEqualToString:doc.text], @"%@ text page shows the complete embedded text (%lu chars)",
                  doc.name, (unsigned long)textView.text.length);
            check(!textView.editable && textView.selectable, @"%@ text view is readable and selectable", doc.name);
            check(CGColorGetAlpha(textView.backgroundColor.CGColor) == 0, @"%@ text view has a clear dark-page background", doc.name);
        }
        NSMutableArray *topLabels = [NSMutableArray array];
        findViews(top.view, UILabel.class, topLabels);
        BOOL sawSubtitle = NO;
        for (UILabel *label in topLabels) if ([label.text isEqualToString:SGLocalized(doc.subtitleKey)]) sawSubtitle = YES;
        check(sawSubtitle, @"%@ text page shows its localized subtitle", doc.name);
        [strongSelf.nav popViewControllerAnimated:NO];
        [strongSelf waitUntil:^BOOL{
            return strongSelf.nav.topViewController == licenses && strongSelf.nav.transitionCoordinator == nil;
        } deadline:[NSDate dateWithTimeIntervalSinceNow:2.0] then:^{
            [strongSelf runLicenseAtIndex:index + 1 licenses:licenses table:licenseTable docs:docs];
        }];
    }];
}

- (void)runLocalizedLicenseCheckWithLicenses:(UIViewController *)licenses {
    // App Language switch rebuilds the licenses page in the chosen language.
    [NSUserDefaults.standardUserDefaults setInteger:2 forKey:SGKeyAppLanguage];   // zh-Hans
    UIViewController *chinese = SGLicensesPage();
    check([chinese.title isEqualToString:@"许可证"], @"licenses page follows the App Language setting (%@)", chinese.title);
    [self.nav pushViewController:chinese animated:NO];
    __weak Phase21AppDelegate *weakSelf = self;
    [self waitUntil:^BOOL{
        return weakSelf.nav.topViewController == chinese && chinese.isViewLoaded && weakSelf.nav.transitionCoordinator == nil;
    } deadline:[NSDate dateWithTimeIntervalSinceNow:2.0] then:^{
        Phase21AppDelegate *strongSelf = weakSelf;
        if (!strongSelf) return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            UITableView *chineseTable = (UITableView *)firstView(chinese.view, UITableView.class);
            UITableViewCell *chineseSpot = cellAt(chineseTable, 0, 0);
            NSMutableArray *chineseLabels = [NSMutableArray array];
            findViews(chineseSpot.contentView, UILabel.class, chineseLabels);
            BOOL sawChineseSubtitle = NO;
            for (UILabel *label in chineseLabels) if ([label.text containsString:@"GNU 通用公共许可证"]) sawChineseSubtitle = YES;
            check(sawChineseSubtitle, @"localized Chinese license subtitle is shown");
            [NSUserDefaults.standardUserDefaults setInteger:1 forKey:SGKeyAppLanguage];

            // ---- modal navigation fallback ----
            SGModPage *modal = [[SGModPage alloc] initWithTitle:@"Modal fixture" intro:nil sections:@[] footer:nil];
            modal.look = YES;
            UINavigationController *modalNav = [[UINavigationController alloc] initWithRootViewController:modal];
            [strongSelf.nav presentViewController:modalNav animated:NO completion:nil];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                check([modal.navigationItem.leftBarButtonItem.accessibilityLabel isEqualToString:@"Close"],
                      @"a page presented as a modal root gets a Close button");
                [modalNav dismissViewControllerAnimated:NO completion:nil];
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    [strongSelf finish];
                });
            });
        });
    }];
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(Phase21AppDelegate.class));
    }
}
