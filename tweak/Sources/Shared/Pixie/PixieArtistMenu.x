// Download artist, in the context menu sheet of an artist page, while Pixie is loaded. The row is
// the sheet's footer (Speed and pitch takes the header) and opens Pixie's own artist download
// picker for the artist the page shows. The artist URI is read only from the page controller's
// spt_pageURI, the same verified identity source the redesign's artist header uses; when it is not
// an exact spotify:artist URI no row is added.
#import <objc/runtime.h>
#import <objc/message.h>
#import "Core/SGCore.h"
#import "Shared/Pixie/PixieDownloads.h"
#import "Shared/Player/SpeedPitch.h"

static const CGFloat kRowHeight = 56, kSideMargin = 16, kIconSide = 24;
static char kArtistRowKey, kArtistDecidedKey;

static UIFont *artistRowFont(void) {
    UIContentSizeCategory current = UIApplication.sharedApplication.preferredContentSizeCategory;
    if (UIContentSizeCategoryCompareToCategory(current, UIContentSizeCategoryExtraLarge) == NSOrderedDescending) current = UIContentSizeCategoryExtraLarge;
    UITraitCollection *traits = [UITraitCollection traitCollectionWithPreferredContentSizeCategory:current];
    return [UIFont systemFontOfSize:[UIFont preferredFontForTextStyle:UIFontTextStyleBody compatibleWithTraitCollection:traits].pointSize];
}

@interface SGArtistDownloadRow : UIControl
@property (nonatomic, copy) NSString *uri, *name;
@property (nonatomic, weak) UIViewController *page, *menu;
@end

@implementation SGArtistDownloadRow {
    UIImageView *_icon;
    UILabel *_label;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    UIColor *secondary = [UIColor colorWithWhite:1 alpha:UIAccessibilityDarkerSystemColorsEnabled() ? 0.80 : 0.65];
    UIImage *glyph = [UIImage systemImageNamed:@"arrow.down.circle" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightRegular]];
    _icon = [[UIImageView alloc] initWithImage:[glyph imageWithTintColor:secondary renderingMode:UIImageRenderingModeAlwaysOriginal]];
    _icon.contentMode = UIViewContentModeCenter;
    _label = [UILabel new];
    _label.font = artistRowFont();
    _label.textColor = UIColor.whiteColor;
    _label.text = @"Download artist…";
    for (UIView *view in @[_icon, _label]) {
        view.userInteractionEnabled = NO;
        [self addSubview:view];
    }
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel = _label.text;
    [self addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
    [self addTarget:self action:@selector(highlight) forControlEvents:UIControlEventTouchDown | UIControlEventTouchDragEnter];
    [self addTarget:self action:@selector(unhighlight) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel | UIControlEventTouchDragExit];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    _icon.frame = CGRectMake(kSideMargin, (kRowHeight - kIconSide) / 2, kIconSide, kIconSide);
    CGFloat labelX = kSideMargin + kIconSide + kSideMargin;
    _label.frame = CGRectMake(labelX, 0, MAX(0, width - labelX - kSideMargin), kRowHeight);
}

- (void)highlight {
    self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
}

- (void)unhighlight {
    [UIView animateWithDuration:0.2 animations:^{ self.backgroundColor = UIColor.clearColor; }];
}

// The menu goes first, so Pixie's picker comes up over the page rather than under the sheet.
- (void)open {
    NSString *uri = self.uri.copy, *name = self.name.copy;
    UIViewController *menu = self.menu;
    UIViewController *host = menu.navigationController.presentingViewController ?: menu.presentingViewController;
    if (!host) host = self.page;
    void (^present)(void) = ^{ if (uri && host) SGPixieShowArtistDownloads(uri, name, host); };
    if (menu.presentingViewController) [menu dismissViewControllerAnimated:YES completion:present];
    else present();
}

@end

static UITableView *findArtistTable(UIView *root, int depth) {
    if ([root isKindOfClass:UITableView.class]) return (UITableView *)root;
    if (depth > 5) return nil;
    for (UIView *child in root.subviews) {
        UITableView *table = findArtistTable(child, depth + 1);
        if (table) return table;
    }
    return nil;
}

static id callPageURI(UIViewController *controller) {
    if (!controller) return nil;
    SEL selector = NSSelectorFromString(@"spt_pageURI");
    Method method = class_getInstanceMethod(controller.class, selector);
    char type[16] = {0};
    if (!method || method_getNumberOfArguments(method) != 2) return nil;
    method_getReturnType(method, type, sizeof(type));
    if (type[0] != '@') return nil;
    return ((id (*)(id, SEL))objc_msgSend)(controller, selector);
}

// The artist page whose context menu this is: a controller in the presentation chain whose
// spt_pageURI is an exact artist URI, or the top of a navigation controller in that chain.
static UIViewController *artistPageOf(UIViewController *menu) {
    UIViewController *start = menu.navigationController.presentingViewController ?: menu.presentingViewController;
    for (UIViewController *controller = start; controller; controller = controller.parentViewController) {
        if (SGPixieArtistURIString(callPageURI(controller))) return controller;
        if ([controller isKindOfClass:UINavigationController.class]) {
            UIViewController *top = ((UINavigationController *)controller).topViewController;
            if (SGPixieArtistURIString(callPageURI(top))) return top;
        }
    }
    return nil;
}

static void installArtistRow(UIViewController *menu) {
    if (!SGPixieCanShowArtistDownloads()) return;
    if ([objc_getAssociatedObject(menu, &kArtistDecidedKey) isEqual:@NO]) return;
    UIView *root = menu.viewIfLoaded;
    if (!root) return;
    UITableView *table = findArtistTable(root, 0);
    CGFloat width = table.bounds.size.width;
    if (!table || width <= 0) return;
    SGArtistDownloadRow *row = objc_getAssociatedObject(menu, &kArtistRowKey);
    if (!row) {
        if (SGPlayerMenuIsPlayers(menu)) {
            objc_setAssociatedObject(menu, &kArtistDecidedKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        UIViewController *page = artistPageOf(menu);
        NSString *uri = page ? SGPixieArtistURIString(callPageURI(page)) : nil;
        if (!page || !uri) {
            objc_setAssociatedObject(menu, &kArtistDecidedKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        UIView *footer = table.tableFooterView;
        if (footer && footer.bounds.size.height >= 1) {
            objc_setAssociatedObject(menu, &kArtistDecidedKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        objc_setAssociatedObject(menu, &kArtistDecidedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        row = [[SGArtistDownloadRow alloc] initWithFrame:CGRectMake(0, 0, width, kRowHeight)];
        row.uri = uri;
        row.name = page.title.length ? page.title : @"Artist";
        row.page = page;
        row.menu = menu;
        objc_setAssociatedObject(menu, &kArtistRowKey, row, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        table.tableFooterView = row;
        [table invalidateIntrinsicContentSize];
        return;
    }
    if (table.tableFooterView != row || fabs(row.frame.size.width - width) > 0.5) {
        row.frame = CGRectMake(0, row.frame.origin.y, width, kRowHeight);
        table.tableFooterView = row;
        [table invalidateIntrinsicContentSize];
    }
}

%hook _TtC24ContextMenu_InternalImpl25ContextMenuViewController
- (void)viewDidLayoutSubviews {
    %orig;
    installArtistRow((UIViewController *)self);
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"_TtC24ContextMenu_InternalImpl25ContextMenuViewController"]);
}
