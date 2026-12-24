// The teaching sheet, written for Spotium: five double nods then five shakes, each after a cue tone.
// A ring and dot follow the head live. A sample that holds no gesture is not counted; the user can
// tap Try again or Redo last. Five good nods are learned and saved before the shake starts, and five
// good shakes finish the lesson. The sheet keeps motion held while it is up and stops all listening
// when it goes.
#import <QuartzCore/QuartzCore.h>
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "HeadGestures.h"

static const NSInteger kNeededSamples = 5;
static const double kLeadIn = 0.5;     // after the tone, before recording starts
static const double kRecordSeconds = 2.5;
static const double kBetweenSamples = 0.7;
static const double kRestSeconds = 1.2;
static const double kPitchReach = 0.3, kYawReach = 0.22;
static NSString *const kTeachListener = @"spotifyglass.headgestures.teach";

static UILabel *makeLabel(UIFontTextStyle style, UIFontWeight weight, UIColor *color) {
    UILabel *label = [UILabel new];
    UIFont *base = [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:style].pointSize weight:weight];
    label.font = [[UIFontMetrics metricsForTextStyle:style] scaledFontForFont:base];
    label.adjustsFontForContentSizeCategory = YES;
    label.textColor = color;
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 0;
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

static void announce(NSString *text) {
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, text);
}

#pragma mark - live head view

@interface SGHeadTeachOrb : UIView
@property (nonatomic, assign) CGPoint offset;   // -1..1 on each axis
- (void)resetRest;
@end

@implementation SGHeadTeachOrb {
    CAShapeLayer *_ring;
    UIView *_dot;
    double _restPitch, _restYaw, _lastTime;
    BOOL _hasRest;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = UIColor.clearColor;
    _ring = [CAShapeLayer layer];
    _ring.fillColor = [UIColor colorWithWhite:1 alpha:0.04].CGColor;
    _ring.strokeColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
    _ring.lineWidth = 3;
    [self.layer addSublayer:_ring];
    _dot = [UIView new];
    _dot.backgroundColor = SGGreen();
    _dot.layer.cornerRadius = 9;
    _dot.userInteractionEnabled = NO;
    [self addSubview:_dot];
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = @"Head movement";
    return self;
}

- (void)setOffset:(CGPoint)offset {
    _offset = offset;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect bounds = self.bounds;
    _ring.frame = bounds;
    CGFloat inset = 8;
    _ring.path = [UIBezierPath bezierPathWithOvalInRect:CGRectInset(bounds, inset, inset)].CGPath;
    CGFloat radius = MIN(bounds.size.width, bounds.size.height) / 2 - 22;
    CGPoint offset = _offset;
    CGFloat length = hypot(offset.x, offset.y);
    if (length > 1) {
        offset.x /= length;
        offset.y /= length;
    }
    CGPoint center = CGPointMake(CGRectGetMidX(bounds) + offset.x * radius, CGRectGetMidY(bounds) + offset.y * radius);
    _dot.bounds = CGRectMake(0, 0, 18, 18);
    _dot.center = center;
}

- (void)resetRest {
    _hasRest = NO;
}

- (void)followMotion:(CMDeviceMotion *)motion {
    if (!motion) {
        _hasRest = NO;
        return;
    }
    double pitch = motion.attitude.pitch, yaw = motion.attitude.yaw, time = motion.timestamp;
    double dt = time - _lastTime;
    if (!_hasRest || dt <= 0 || dt > 0.3) {
        _restPitch = pitch;
        _restYaw = yaw;
    } else {
        double k = 1 - exp(-dt / kRestSeconds);
        _restPitch += k * (pitch - _restPitch);
        _restYaw = remainder(_restYaw + k * remainder(yaw - _restYaw, 2 * M_PI), 2 * M_PI);
    }
    _lastTime = time;
    _hasRest = YES;
    self.offset = CGPointMake(remainder(yaw - _restYaw, 2 * M_PI) / kYawReach, (pitch - _restPitch) / kPitchReach);
}

@end

#pragma mark - teaching controller

@interface SGHeadTeachController : UIViewController
@property (nonatomic, copy) void (^closedBlock)(void);
- (void)followMotion:(CMDeviceMotion *)motion;
@end

@implementation SGHeadTeachController {
    SGHeadTeachOrb *_orb;
    UILabel *_titleLabel, *_instruction, *_progress, *_message;
    UIButton *_primary;
    SGHeadAxis _axis;
    NSArray<NSData *> *_samples;
    BOOL _busy, _finished, _closed, _cleaned;
    NSUInteger _generation;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Teach your gestures";
    self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.backgroundColor = SGPageBackground();
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel target:self action:@selector(cancelTapped)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Redo last" style:UIBarButtonItemStylePlain target:self action:@selector(redoLast)];
    _axis = SGHeadAxisPitch;
    _samples = @[];

    _titleLabel = makeLabel(UIFontTextStyleTitle1, UIFontWeightBold, UIColor.whiteColor);
    _instruction = makeLabel(UIFontTextStyleBody, UIFontWeightRegular, SGGrey());
    _orb = [[SGHeadTeachOrb alloc] initWithFrame:CGRectZero];
    _progress = makeLabel(UIFontTextStyleHeadline, UIFontWeightSemibold, UIColor.whiteColor);
    _message = makeLabel(UIFontTextStyleFootnote, UIFontWeightRegular, SGGrey());
    _primary = [UIButton buttonWithType:UIButtonTypeSystem];
    _primary.translatesAutoresizingMaskIntoConstraints = NO;
    _primary.backgroundColor = SGGreen();
    _primary.layer.cornerRadius = 14;
    _primary.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [_primary setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [_primary setTitleColor:[UIColor colorWithWhite:1 alpha:0.5] forState:UIControlStateDisabled];
    [_primary addTarget:self action:@selector(primaryTapped) forControlEvents:UIControlEventTouchUpInside];
    _primary.accessibilityHint = @"Starts listening after a tone";

    for (UIView *view in @[_titleLabel, _instruction, _orb, _progress, _message, _primary]) [self.view addSubview:view];
    UILayoutGuide *guide = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_titleLabel.topAnchor constraintEqualToAnchor:guide.topAnchor constant:20],
        [_titleLabel.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [_titleLabel.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [_instruction.topAnchor constraintEqualToAnchor:_titleLabel.bottomAnchor constant:8],
        [_instruction.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [_instruction.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [_orb.topAnchor constraintEqualToAnchor:_instruction.bottomAnchor constant:18],
        [_orb.centerXAnchor constraintEqualToAnchor:guide.centerXAnchor],
        [_orb.widthAnchor constraintEqualToConstant:220],
        [_orb.heightAnchor constraintEqualToConstant:220],
        [_orb.bottomAnchor constraintLessThanOrEqualToAnchor:_progress.topAnchor constant:-12],
        [_progress.topAnchor constraintEqualToAnchor:_orb.bottomAnchor constant:14],
        [_progress.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [_progress.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [_message.topAnchor constraintEqualToAnchor:_progress.bottomAnchor constant:8],
        [_message.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [_message.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [_primary.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [_primary.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [_primary.heightAnchor constraintEqualToConstant:50],
        [_primary.bottomAnchor constraintEqualToAnchor:guide.bottomAnchor constant:-20],
        [_primary.topAnchor constraintGreaterThanOrEqualToAnchor:_message.bottomAnchor constant:16],
    ]];

    [self updateUI];
    SGHeadGesturesHold(YES);
    __weak SGHeadTeachController *weakSelf = self;
    SGHeadMotionListen(kTeachListener, ^(CMDeviceMotion *motion) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf followMotion:motion]; });
    });
}

- (void)followMotion:(CMDeviceMotion *)motion {
    [_orb followMotion:motion];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self cleanup];
}

- (void)dealloc {
    [self cleanup];
}

- (void)cleanup {
    if (_cleaned) return;
    _cleaned = YES;
    _generation++;
    SGHeadGesturesStopListening();
    SGHeadGesturesHold(NO);
    SGHeadMotionListen(kTeachListener, nil);
    void (^closed)(void) = _closedBlock;
    _closedBlock = nil;
    if (closed) closed();
}

- (void)updateUI {
    BOOL nod = _axis == SGHeadAxisPitch;
    _titleLabel.text = _finished ? @"All set" : nod ? @"Double nod" : @"Shake";
    if (_finished) {
        _instruction.text = @"Your nod and shake sizes are saved.";
    } else if (_busy) {
        _instruction.text = nod ? @"Nod twice after the tone." : @"Shake your head left and right after the tone.";
    } else if (_samples.count) {
        _instruction.text = @"Tap Try again when you are ready for another tone.";
    } else {
        _instruction.text = nod ? @"Nod twice after the tone." : @"Shake your head left and right after the tone.";
    }
    _progress.text = [NSString stringWithFormat:@"%lu of %ld", (unsigned long)_samples.count, (long)kNeededSamples];
    _primary.enabled = !_finished ? !_busy : YES;
    NSString *title = _finished ? @"Done" : _busy ? @"Listening…" : (_samples.count || _message.text.length) ? @"Try again" : @"Start";
    [_primary setTitle:title forState:UIControlStateNormal];
    self.navigationItem.rightBarButtonItem.enabled = !_busy && !_finished && _samples.count > 0;
    [_orb setNeedsLayout];
}

- (void)primaryTapped {
    if (_finished) {
        [self dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    if (_busy) return;
    if (!SGHeadGesturesAvailable()) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"No head tracking"
            message:@"This iPhone cannot read the motion of headphones." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    _busy = YES;
    [self updateUI];
    [self beginRecording];
}

// Plays the timing tone, then records a sample once the user has had a moment to react.
- (void)beginRecording {
    if (_closed) return;
    NSUInteger generation = _generation;
    _message.text = @"";
    [self updateUI];
    [_orb resetRest];
    SGHeadGesturesCue(SGHeadCueReady);
    __weak SGHeadTeachController *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kLeadIn * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGHeadTeachController *strong = weakSelf;
        if (!strong || strong->_closed || strong->_cleaned || generation != strong->_generation || !strong->_busy) return;
        SGHeadGesturesRecord(kRecordSeconds, ^(NSData *motion) {
            SGHeadTeachController *inner = weakSelf;
            if (!inner || inner->_closed || inner->_cleaned || generation != inner->_generation) return;
            [inner recordedSample:motion];
        });
    });
}

- (void)recordedSample:(NSData *)motion {
    _busy = NO;
    BOOL good = SGHeadGesturesSampleThreshold(motion, _axis) > 0;
    if (!good) {
        SGHeadGesturesCue(SGHeadCueFailed);
        _message.text = motion.length ? @"Not counted. Tap Try again, or make a bigger, quicker move."
                                      : @"No motion came. Put in AirPods that track head motion.";
        announce(_message.text);
        [self updateUI];
        return;
    }
    NSMutableArray<NSData *> *samples = [_samples mutableCopy] ?: [NSMutableArray array];
    [samples addObject:motion];
    _samples = samples;
    SGHeadGesturesCue(SGHeadCueWorked);
    if ((NSInteger)_samples.count >= kNeededSamples) {
        [self learnSamples];
        return;
    }
    announce([NSString stringWithFormat:@"%lu of %ld", (unsigned long)_samples.count, (long)kNeededSamples]);
    _busy = YES;
    _message.text = @"";
    [self updateUI];
    NSUInteger generation = _generation;
    __weak SGHeadTeachController *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kBetweenSamples * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGHeadTeachController *strong = weakSelf;
        if (!strong || strong->_closed || strong->_cleaned || generation != strong->_generation) return;
        [strong beginRecording];
    });
}

- (void)learnSamples {
    double learned = SGHeadGesturesLearnFrom(_samples, _axis);
    if (learned <= 0) {
        // Keep four good samples so Redo last can replace the odd one out and try again.
        if (_samples.count > 1) _samples = [_samples subarrayWithRange:NSMakeRange(0, _samples.count - 1)];
        SGHeadGesturesCue(SGHeadCueFailed);
        _busy = NO;
        _message.text = @"Could not learn from those five. Tap Redo last to redo one.";
        announce(_message.text);
        [self updateUI];
        return;
    }
    if (_axis == SGHeadAxisPitch) {
        SGHeadGesturesCue(SGHeadCueWorked);
        announce(@"Double nod learned. Next, shake your head five times.");
        _axis = SGHeadAxisYaw;
        _samples = @[];
        _busy = YES;
        _message.text = @"Nod learned. Next: shake your head left and right five times.";
        [self updateUI];
        NSUInteger generation = _generation;
        __weak SGHeadTeachController *weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGHeadTeachController *strong = weakSelf;
            if (!strong || strong->_closed || strong->_cleaned || generation != strong->_generation) return;
            [strong updateUI];
            [strong beginRecording];
        });
        return;
    }
    SGHeadGesturesCue(SGHeadCueWorked);
    _busy = NO;
    _finished = YES;
    _message.text = @"";
    [self updateUI];
    announce(@"Both gestures learned");
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Gestures learned"
        message:@"Your nod and shake sizes are saved. They work whenever Spotify plays through headphones that track head motion."
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [self dismissViewControllerAnimated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)redoLast {
    if (_busy || _finished || !_samples.count || _cleaned) return;
    _samples = [_samples subarrayWithRange:NSMakeRange(0, _samples.count - 1)];
    _message.text = @"";
    _busy = YES;
    _generation++;
    [self updateUI];
    [self beginRecording];
}

- (void)cancelTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

void SGPresentHeadGesturesTeaching(UIViewController *owner, void (^closed)(void)) {
    UIViewController *presenter = owner ?: SGTopController();
    if (!presenter) return;
    SGHeadTeachController *teach = [SGHeadTeachController new];
    teach.closedBlock = [closed copy];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:teach];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [presenter presentViewController:nav animated:YES completion:nil];
}
