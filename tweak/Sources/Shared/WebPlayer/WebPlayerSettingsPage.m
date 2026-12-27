// The Web Player settings page: local switch and join address, the optional Cloudflare Quick
// Tunnel with its public URL and share actions, and the local QR code. The page itself shows the
// phone's current song, cover, progress and live lyrics on another screen; sound stays on the phone.
#import <CoreImage/CoreImage.h>
#import <QuartzCore/QuartzCore.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "WebPlayerInternal.h"

static void sgShowAlert(NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static NSString *sgRequiredJoinURL(void) {
    NSString *url = SGWebPlayerJoinURL();
    if (url.length) return url;
    if (!SGWebPlayerIsEnabled()) {
        sgShowAlert(@"Web Player is off", @"Turn on Web Player first, then connect this iPhone to Wi-Fi.");
    } else if ([[SGWebPlayerRuntime shared].server hasFailed]) {
        sgShowAlert(@"Web Player could not start", @"Port 8787 is not available. Close the other app using it and try again.");
    } else {
        sgShowAlert(@"Waiting for Wi-Fi", @"Connect this iPhone to Wi-Fi so another screen on the same network can open the page.");
    }
    return nil;
}

static void sgCopyJoinURL(void) {
    NSString *url = sgRequiredJoinURL();
    if (!url) return;
    UIPasteboard.generalPasteboard.string = url;
}

static void sgPresentShare(NSString *url) {
    if (!url.length) return;
    UIActivityViewController *share = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    UIViewController *top = SGTopController();
    share.popoverPresentationController.sourceView = top.view;
    share.popoverPresentationController.sourceRect = CGRectMake(top.view.bounds.size.width / 2, top.view.bounds.size.height / 2, 1, 1);
    [top presentViewController:share animated:YES completion:nil];
}

static void sgShareJoinURL(void) {
    sgPresentShare(sgRequiredJoinURL());
}

static void sgOpenJoinURL(void) {
    NSString *url = sgRequiredJoinURL();
    if (url) SGOpenURL(url);
}

static NSString *sgPublicURL(void) {
    return [[SGWebPlayerRuntime shared] publicURLString];
}

static BOOL sgPublicActive(void) {
    return [[SGWebPlayerRuntime shared] tunnelIsActive] && sgPublicURL().length > 0;
}

static NSString *sgRequiredPublicURL(void) {
    SGWebPlayerRuntime *runtime = [SGWebPlayerRuntime shared];
    NSString *url = runtime.publicURLString;
    if (runtime.tunnelIsActive && url.length) return url;
    NSString *status = [runtime tunnelStatusText];
    NSString *message = runtime.tunnelStatusVisible && status.length
        ? [NSString stringWithFormat:@"The public link is not active right now (%@).", status]
        : @"Turn on Cloudflare Quick Tunnel first.";
    sgShowAlert(@"Tunnel is not active", message);
    return nil;
}

static void sgCopyPublicURL(void) {
    NSString *url = sgRequiredPublicURL();
    if (!url) return;
    UIPasteboard.generalPasteboard.string = url;
}

static void sgSharePublicURL(void) {
    sgPresentShare(sgRequiredPublicURL());
}

static void sgConfirmTunnelEnable(void) {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Expose Web Player publicly?"
                         message:@"Cloudflare will create a temporary public link for this iPhone's Web Player. Anyone with the full link can view what is playing and control playback while the tunnel is on. The link stops working when you stop the tunnel, turn off Web Player, close Spotify, or lose connection. iOS may pause the tunnel in the background; when Spotium returns to the foreground it checks the link and creates a new one if the old link no longer works. Keep the link private."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        SGSetEnabled(SGKeyWebPlayerTunnel, NO);
        [NSNotificationCenter.defaultCenter postNotificationName:SGWebPlayerDidChangeNotification object:nil];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Start Tunnel" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[SGWebPlayerRuntime shared] applyTunnelEnabled:YES];
    }]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static UIImage *sgQRCodeImage(NSString *text) {
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    CIFilter *filter = [CIFilter filterWithName:@"CIQRCodeGenerator"];
    if (!filter || !data.length) return nil;
    [filter setValue:data forKey:@"inputMessage"];
    [filter setValue:@"M" forKey:@"inputCorrectionLevel"];
    CIImage *output = filter.outputImage;
    if (!output) return nil;
    CGFloat side = 30;
    CGRect bounds = CGRectMake(0, 0, output.extent.size.width * side, output.extent.size.height * side);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    format.opaque = YES;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:bounds.size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cg = context.CGContext;
        CGContextSetInterpolationQuality(cg, kCGInterpolationNone);
        [[UIImage imageWithCIImage:output] drawInRect:bounds];
    }];
}

@interface SGWebPlayerQRController : UIViewController
@property (nonatomic, copy) NSString *joinURL;
@end

@implementation SGWebPlayerQRController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Scan to open";
    self.view.backgroundColor = SGPageBackground();
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(done)];

    UIView *card = [UIView new];
    card.backgroundColor = UIColor.whiteColor;
    card.layer.cornerRadius = 18;
    card.translatesAutoresizingMaskIntoConstraints = NO;
    UIImageView *qr = [[UIImageView alloc] initWithImage:sgQRCodeImage(self.joinURL)];
    qr.contentMode = UIViewContentModeScaleAspectFit;
    qr.layer.magnificationFilter = kCAFilterNearest;
    qr.translatesAutoresizingMaskIntoConstraints = NO;
    qr.accessibilityLabel = @"QR code for the Web Player address";
    [card addSubview:qr];

    UILabel *address = [UILabel new];
    address.text = self.joinURL;
    address.textColor = UIColor.whiteColor;
    address.font = [UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightSemibold];
    address.textAlignment = NSTextAlignmentCenter;
    address.numberOfLines = 0;
    address.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *note = [UILabel new];
    note.text = @"Open the camera on a laptop, tablet or phone on the same Wi-Fi and scan this code.";
    note.textColor = SGGrey();
    note.font = [UIFont systemFontOfSize:13];
    note.textAlignment = NSTextAlignmentCenter;
    note.numberOfLines = 0;
    note.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *copy = [UIButton buttonWithType:UIButtonTypeSystem];
    [copy setTitle:@"Copy link" forState:UIControlStateNormal];
    copy.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    copy.tintColor = SGGreen();
    [copy addTarget:self action:@selector(copyLink) forControlEvents:UIControlEventTouchUpInside];
    copy.translatesAutoresizingMaskIntoConstraints = NO;

    for (UIView *view in @[card, address, note, copy]) [self.view addSubview:view];
    UILayoutGuide *guide = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:guide.centerXAnchor],
        [card.topAnchor constraintEqualToAnchor:guide.topAnchor constant:28],
        [card.widthAnchor constraintEqualToConstant:280],
        [card.heightAnchor constraintEqualToConstant:280],
        [qr.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:18],
        [qr.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-18],
        [qr.topAnchor constraintEqualToAnchor:card.topAnchor constant:18],
        [qr.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-18],
        [address.topAnchor constraintEqualToAnchor:card.bottomAnchor constant:22],
        [address.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [address.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [note.topAnchor constraintEqualToAnchor:address.bottomAnchor constant:10],
        [note.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:24],
        [note.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-24],
        [copy.topAnchor constraintEqualToAnchor:note.bottomAnchor constant:14],
        [copy.centerXAnchor constraintEqualToAnchor:guide.centerXAnchor],
    ]];
}

- (void)done {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)copyLink {
    UIPasteboard.generalPasteboard.string = self.joinURL ?: @"";
}
@end

static void sgShowJoinQRCode(void) {
    NSString *url = sgRequiredJoinURL();
    if (!url) return;
    SGWebPlayerQRController *qr = [SGWebPlayerQRController new];
    qr.joinURL = url;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:qr];
    [SGTopController() presentViewController:nav animated:YES completion:nil];
}

@interface SGWebPlayerSettingsController : SGModPage
@property (nonatomic, strong) SGModSection *publicSection;
@property (nonatomic, strong) SGModRow *publicURLRow;
- (void)refreshTunnelText;
@end

@implementation SGWebPlayerSettingsController
- (void)viewDidLoad {
    [super viewDidLoad];
    [self refreshTunnelText];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(webPlayerChanged:) name:SGWebPlayerDidChangeNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(publicURLChanged:) name:SGWebPlayerPublicURLDidChangeNotification object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)refreshTunnelText {
    SGWebPlayerRuntime *runtime = [SGWebPlayerRuntime shared];
    NSString *url = sgPublicActive() ? sgPublicURL() : nil;
    if (url.length) {
        self.publicURLRow.subtitle = url;
        self.publicSection.footer = [NSString stringWithFormat:@"%@\n\nAnyone with this link can view what is playing and control playback while the tunnel is on. Keep it private.", url];
        return;
    }
    SGWebPlayerTunnelState state = runtime.tunnel.state;
    NSString *hint = @"Turn on Cloudflare Quick Tunnel to get a temporary public link.";
    if (state == SGWebPlayerTunnelStateBackgrounded) {
        hint = @"Backgrounded. Spotium will check the public link when it returns to the foreground.";
    } else if (runtime.tunnelStatusVisible) {
        NSString *status = [runtime tunnelStatusText];
        if (status.length) hint = [NSString stringWithFormat:@"%@ The previous link is hidden until Spotium verifies the connection.", status];
    }
    self.publicURLRow.subtitle = hint;
    self.publicSection.footer = state == SGWebPlayerTunnelStateBackgrounded
        ? @"Spotium is in the background. iOS may pause the tunnel. When Spotium returns to the foreground it verifies the old link and creates a new link if the old one no longer works."
        : nil;
}

- (void)webPlayerChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self refreshTunnelText];
        [self refreshVisibility];
        [self.tableView reloadData];
    });
}

- (void)publicURLChanged:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self refreshTunnelText];
        [self refreshVisibility];
        [self.tableView reloadData];
        if (!self.view.window || self.presentedViewController) return;
        if (self.navigationController && self.navigationController.topViewController != self) return;
        NSString *url = sgPublicActive() ? sgPublicURL() : nil;
        UIAlertController *alert = [UIAlertController
            alertControllerWithTitle:@"Public URL changed"
                             message:@"Spotium created a new public link because the old one stopped working. Visitors must open the new link. Use Copy URL or Share URL to send it."
                      preferredStyle:UIAlertControllerStyleAlert];
        if (url.length) {
            [alert addAction:[UIAlertAction actionWithTitle:@"Copy new link" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
                UIPasteboard.generalPasteboard.string = url;
            }]];
        }
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
    });
}
@end

UIViewController *SGWebPlayerSettingsPage(void) {
    SGModRow *toggle = SGOptionRow(@"Web Player", @"Show what is playing and its live lyrics on another screen on this Wi-Fi", SGKeyWebPlayer);
    toggle.noRestart = YES;
    toggle.changed = ^(BOOL on) { SGWebPlayerApplyEnabled(on); };
    SGWithSymbol(toggle, @"globe");

    SGModRow *address = SGStatActionRow(@"Address", @"Tap to copy the link", ^NSString *{ return SGWebPlayerJoinURL() ?: @"Not serving"; }, ^{ sgCopyJoinURL(); });
    address.controllingRow = toggle;
    address.visible = ^BOOL { return SGFlag(SGKeyWebPlayer, NO); };
    SGWithSymbol(address, @"link");
    SGModRow *status = SGStatRow(@"Status", ^NSString *{ return SGWebPlayerStatus(); });
    SGWithSymbol(status, @"antenna.radiowaves.left.and.right");

    SGModRow *tunnelToggle = SGOptionRow(@"Cloudflare Quick Tunnel", @"Allow access to your Web Player from outside your local network using a temporary public URL.", SGKeyWebPlayerTunnel);
    tunnelToggle.noRestart = YES;
    tunnelToggle.controllingRow = toggle;
    tunnelToggle.visible = ^BOOL { return SGFlag(SGKeyWebPlayer, NO); };
    tunnelToggle.changed = ^(BOOL on) {
        if (on) {
            sgConfirmTunnelEnable();
        } else {
            [[SGWebPlayerRuntime shared] applyTunnelEnabled:NO];
        }
    };
    SGWithSymbol(tunnelToggle, @"network");
    SGModRow *tunnelStatus = SGWithSymbol(SGStatRow(@"Tunnel status", ^NSString *{ return [[SGWebPlayerRuntime shared] tunnelStatusText]; }), @"antenna.radiowaves.left.and.right");
    tunnelStatus.visible = ^BOOL{ return [[SGWebPlayerRuntime shared] tunnelStatusVisible]; };
    tunnelStatus.hidesWhenUnavailable = YES;

    SGModRow *publicURL = SGStatActionRow(@"Public Web Player URL", @"Tap to copy the full private link", ^NSString *{ return sgPublicActive() ? @"Tap to copy" : @"Not active"; }, ^{ sgCopyPublicURL(); });
    publicURL.controllingRow = toggle;
    publicURL.visible = ^BOOL { return SGFlag(SGKeyWebPlayer, NO); };
    SGWithSymbol(publicURL, @"link");
    SGModRow *publicStatus = SGWithSymbol(SGStatRow(@"Connection status", ^NSString *{ return [[SGWebPlayerRuntime shared] tunnelStatusText]; }), @"wifi");
    publicStatus.visible = ^BOOL{ return [[SGWebPlayerRuntime shared] tunnelStatusVisible]; };
    publicStatus.hidesWhenUnavailable = YES;
    SGModRow *copyPublic = SGWithSymbol(SGActionRow(@"Copy URL", @"Copy the public Web Player link", ^{ sgCopyPublicURL(); }), @"doc.on.doc");
    copyPublic.visible = ^BOOL{ return sgPublicActive(); };
    copyPublic.hidesWhenUnavailable = YES;
    SGModRow *sharePublic = SGWithSymbol(SGActionRow(@"Share URL", @"Send the public link with the Share Sheet", ^{ sgSharePublicURL(); }), @"square.and.arrow.up");
    sharePublic.visible = ^BOOL{ return sgPublicActive(); };
    sharePublic.hidesWhenUnavailable = YES;
    SGModRow *stopTunnel = SGWithSymbol(SGActionRow(@"Stop Tunnel", @"Close the public link and keep Web Player on this iPhone", ^{ [[SGWebPlayerRuntime shared] applyTunnelEnabled:NO]; }), @"stop.circle");
    stopTunnel.visible = ^BOOL{
        SGWebPlayerTunnelState state = [SGWebPlayerRuntime shared].tunnel.state;
        return state == SGWebPlayerTunnelStateStarting || state == SGWebPlayerTunnelStateActive
            || state == SGWebPlayerTunnelStateReconnecting || state == SGWebPlayerTunnelStateBackgrounded;
    };
    stopTunnel.hidesWhenUnavailable = YES;

    SGModRow *copy = SGWithSymbol(SGActionRow(@"Copy link", @"Copy the address for another screen", ^{ sgCopyJoinURL(); }), @"doc.on.doc");
    SGModRow *share = SGWithSymbol(SGActionRow(@"Share link", @"Send the address in another app", ^{ sgShareJoinURL(); }), @"square.and.arrow.up");
    SGModRow *open = SGWithSymbol(SGActionRow(@"Open in browser", @"Open the second-screen page on this iPhone", ^{ sgOpenJoinURL(); }), @"safari");
    SGModRow *qr = SGWithSymbol(SGActionRow(@"Show QR code", @"Scan the address with another device's camera", ^{ sgShowJoinQRCode(); }), @"qrcode");
    for (SGModRow *row in @[copy, share, open, qr]) {
        row.controllingRow = toggle;
        row.visible = ^BOOL { return SGFlag(SGKeyWebPlayer, NO); };
    }

    SGModSection *publicSection = SGNotedSection(@"Public Web Player", @[publicURL, publicStatus, copyPublic, sharePublic, stopTunnel], nil);
    NSArray<SGModSection *> *sections = @[
        SGSection(nil, @[toggle, status, address]),
        SGNotedSection(@"Outside access", @[tunnelToggle, tunnelStatus],
            @"Cloudflare Quick Tunnel creates a temporary trycloudflare.com link for this iPhone. Anyone with the full link can view and control playback while the tunnel is on. Quick Tunnels do not add their own access protection; Spotium requires the private key in the link. Audio stays on this iPhone. iOS may pause Spotium and the tunnel in the background; when Spotium returns to the foreground it verifies the old link and creates a new link if the old one no longer works."),
        publicSection,
        SGNotedSection(@"Share", @[copy, share, open, qr], @"Open the address on a laptop, desktop or TV on the same Wi-Fi. The page shows the current song, cover art, progress, controls and synchronized lyrics. Audio stays on this iPhone."),
    ];
    SGWebPlayerSettingsController *page = [[SGWebPlayerSettingsController alloc] initWithTitle:@"Web Player"
        intro:@"A second screen for what is playing on this iPhone. It works on your local Wi-Fi, or through an optional temporary Cloudflare Quick Tunnel. Audio stays on this iPhone; nothing is sent to Spotify."
        sections:sections footer:nil];
    page.publicSection = publicSection;
    page.publicURLRow = publicURL;
    [page refreshTunnelText];
    return page;
}
