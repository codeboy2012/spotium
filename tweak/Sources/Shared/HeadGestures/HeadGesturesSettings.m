// The AirPods gestures page: the switch and status, each gesture's action, then teaching, sensitivity,
// Try it and Forget, adapted to Spotium's existing SGModPage rows and look.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "HeadGestures.h"

static const double kTrySeconds = 6;

static NSArray<NSString *> *actionNames(void) {
    return @[@"Nothing", @"Back 15 seconds", @"Forward 15 seconds", @"Play or pause", @"Next track",
             @"Previous track", @"Shuffle", @"Repeat", @"Like"];
}

static void showAlert(NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    UIViewController *top = SGTopController();
    [top presentViewController:alert animated:YES completion:nil];
}

static BOOL headphonesAvailable(void) {
    if (SGDesignedForIPadOnMac()) {
        showAlert(@"AirPods gestures are not available", @"AirPods gestures need iOS device hardware and are not available on Mac.");
        return NO;
    }
    if (SGHeadGesturesAvailable()) return YES;
    showAlert(@"No head tracking", @"This device cannot read the motion of headphones.");
    return NO;
}

static BOOL hasLearned(void) {
    return SGInt(SGKeyHeadNod, 0) > 0 || SGInt(SGKeyHeadShake, 0) > 0;
}

static NSString *learnedSummary(void) {
    BOOL nod = SGInt(SGKeyHeadNod, 0) > 0, shake = SGInt(SGKeyHeadShake, 0) > 0;
    if (nod && shake) return @"Learned";
    if (nod) return @"Nod learned";
    if (shake) return @"Shake learned";
    return @"";
}

static void confirmForget(void (^done)(void)) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Forget your nod and shake?"
        message:@"Both go back to the default sizes. You can teach them again." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Forget" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        SGSetInt(SGKeyHeadNod, 0);
        SGSetInt(SGKeyHeadShake, 0);
        SGHeadGesturesSettingsChanged();
        done();
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

UIViewController *SGHeadGesturesSettingsPage(void) {
    if (SGDesignedForIPadOnMac()) {
        SGModRow *unavailable = SGStatRow(@"AirPods gestures", ^NSString *{ return @"Not available on Mac"; });
        return [[SGModPage alloc] initWithTitle:@"AirPods gestures" intro:@"AirPods gestures are not available on Mac."
            sections:@[SGSection(nil, @[unavailable])] footer:nil];
    }
    SGModRow *toggle = SGOptionRow(@"AirPods gestures", @"Nod twice or shake your head to control the music", SGKeyHeadGestures);
    toggle.noRestart = YES;
    toggle.changed = ^(BOOL on) { SGHeadGesturesSettingsChanged(); };
    SGModRow *status = SGStatRow(@"Status", ^NSString *{ return SGHeadGestureStatus(); });

    SGModRow *nodAction = SGChoiceRow(@"Double nod", nil, SGKeyHeadNodAction, actionNames(), SGHeadActionLike);
    nodAction.chosen = ^(NSInteger index) { SGHeadGesturesSettingsChanged(); };
    nodAction = SGWithSymbol(nodAction, @"arrow.up.and.down");

    SGModRow *shakeAction = SGChoiceRow(@"Shake", nil, SGKeyHeadShakeAction, actionNames(), SGHeadActionNext);
    shakeAction.chosen = ^(NSInteger index) { SGHeadGesturesSettingsChanged(); };
    shakeAction = SGWithSymbol(shakeAction, @"arrow.left.and.right");
    SGModRow *chime = SGSwitchRow(@"Chime on activation", @"Play the cue tone when a gesture is picked up", SGKeyHeadChime);
    chime.noRestart = YES;
    chime = SGWithSymbol(chime, @"speaker.wave.2");

    __block __weak SGModPage *weakPage;
    SGModRow *teach = SGStatActionRow(@"Teach your gestures", @"Five of each, one after each tone", ^NSString *{ return learnedSummary(); }, ^{
        if (!headphonesAvailable()) return;
        SGPresentHeadGesturesTeaching(weakPage, ^{ [weakPage refreshVisibility]; });
    });
    teach = SGWithSymbol(teach, @"waveform");

    SGModRow *sensitivity = SGSliderRow(@"Sensitivity", @"Higher counts a smaller move",
        SGHeadSensitivityMin, SGHeadSensitivityMax, SGHeadSensitivityStep,
        ^double { return MAX(SGHeadSensitivityMin, MIN(SGHeadSensitivityMax, SGInt(SGKeyHeadSensitivity, 100))); },
        ^(double value) {
            SGSetInt(SGKeyHeadSensitivity, lround(value));
            SGHeadGesturesSettingsChanged();
        },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%ld%%", lround(value)]; });
    sensitivity = SGWithSymbol(sensitivity, @"dial.medium");

    __block NSString *tried = @"";
    __block BOOL trying = NO;
    SGModRow *tryRow = SGStatActionRow(@"Try it", @"Listens after the cue and says what it picked up", ^NSString *{ return tried; }, ^{
        if (trying || !headphonesAvailable()) return;
        trying = YES;
        tried = @"Listening…";
        [weakPage.tableView reloadData];
        SGHeadGesturesCue(SGHeadCueReady);
        SGHeadGesturesTry(kTrySeconds, ^(SGHeadGesture gesture, BOOL heard) {
            trying = NO;
            tried = gesture == SGHeadGestureDoubleNod ? @"Double nod" : gesture == SGHeadGestureShake ? @"Shake"
                    : heard ? @"Nothing" : @"No motion";
            SGHeadGesturesCue(gesture != SGHeadGestureNone ? SGHeadCueWorked : SGHeadCueFailed);
            NSString *spoken = gesture != SGHeadGestureNone ? [@"Picked up: " stringByAppendingString:tried]
                : heard ? @"Picked up nothing. Try a bigger move, or raise Sensitivity."
                       : @"No motion came. Put in AirPods that track head motion.";
            UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, spoken);
            [weakPage.tableView reloadData];
        });
    });
    tryRow = SGWithSymbol(tryRow, @"ear");

    SGModRow *forgetRow = SGActionRow(@"Forget what it learned", nil, ^{
        confirmForget(^{ [weakPage refreshVisibility]; });
    });
    forgetRow.color = SGRed();
    forgetRow = SGWithSymbol(forgetRow, @"trash");

    BOOL (^enabled)(void) = ^BOOL { return SGFlag(SGKeyHeadGestures, NO); };
    for (SGModRow *row in @[nodAction, shakeAction, chime, sensitivity]) {
        row.visible = enabled;
        row.controllingRow = toggle;
    }
    for (SGModRow *row in @[teach, tryRow, forgetRow]) {
        row.visible = enabled;
        row.hidesWhenUnavailable = YES;
    }
    forgetRow.visible = ^BOOL { return SGFlag(SGKeyHeadGestures, NO) && hasLearned(); };

    SGModPage *page = [[SGModPage alloc] initWithTitle:@"AirPods gestures" intro:nil sections:@[
        SGSection(nil, @[toggle, status]),
        SGNotedSection(@"Gestures", @[nodAction, shakeAction, chime],
            @"They work while Spotify plays through headphones that track head motion: AirPods Pro, AirPods 3 or later, "
            "AirPods Max and some Beats. Set to Play or pause, they listen with a song paused too. A cue tone in the music "
            "confirms each: a rising pair when it worked and a low one when it did not. Chime on activation turns the tone off."),
        SGNotedSection(@"Fit to you", @[teach, sensitivity, tryRow, forgetRow],
            @"Teaching sets how big a move counts from five of your own. Sensitivity scales that for both. Try it does "
            "nothing to the music, so you can tune it while a song plays."),
    ] footer:nil];
    weakPage = page;
    return page;
}
