// Mod > Licenses: the mod's own license, then each third-party one the build ships code under, in
// full. The text is embedded verbatim from the tracked licence files (SGLicenseCatalog /
// scripts/generate-license-texts.py), so it is readable without a network connection.
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Legal/SGLicenseCatalog.h"
#import "Shared/Localization/SGLocalization.h"
#import "About.h"

@interface SGLicenseTextViewController : SGPage
@property (nonatomic, strong) SGLicenseDocument *document;
@property (nonatomic, strong) UILabel *header;
@property (nonatomic, strong) UITextView *textView;
@end

@implementation SGLicenseTextViewController

- (instancetype)initWithDocument:(SGLicenseDocument *)document {
    if (!(self = [super initWithNibName:nil bundle:nil])) return nil;
    _document = document;
    self.title = document.name;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    // The viewer is pushed on Spotify's navigation stack, so it must be an SGPage (registered as
    // SPTPageController). Reuse SGPage's view but hide the empty table's chrome under our content.
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.scrollEnabled = NO;
    self.view.backgroundColor = [UIColor colorWithWhite:0.07 alpha:1];
    self.view.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

    _header = [UILabel new];
    _header.text = SGLocalized(_document.subtitleKey);
    _header.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    _header.adjustsFontForContentSizeCategory = YES;
    _header.textColor = [UIColor colorWithWhite:1 alpha:0.62];
    _header.numberOfLines = 0;
    [self.view addSubview:_header];

    _textView = [UITextView new];
    _textView.backgroundColor = UIColor.clearColor;
    _textView.textColor = UIColor.whiteColor;
    _textView.editable = NO;
    _textView.selectable = YES;
    _textView.dataDetectorTypes = UIDataDetectorTypeNone;
    _textView.alwaysBounceVertical = YES;
    _textView.textContainerInset = UIEdgeInsetsMake(10, 0, 24, 0);
    UIFont *base = [UIFont systemFontOfSize:14 weight:UIFontWeightRegular];
    _textView.font = [[UIFontMetrics metricsForTextStyle:UIFontTextStyleBody] scaledFontForFont:base];
    _textView.adjustsFontForContentSizeCategory = YES;
    _textView.text = _document.text;
    _textView.accessibilityLabel = [NSString stringWithFormat:@"%@ — %@", _document.name, SGLocalized(_document.subtitleKey)];
    [self.view addSubview:_textView];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIEdgeInsets safe = self.view.safeAreaInsets;
    CGFloat left = safe.left + 16, width = MAX(0, self.view.bounds.size.width - left - safe.right - 16);
    CGFloat top = safe.top + 12;
    CGFloat headerHeight = ceil([_header sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    _header.frame = CGRectMake(left, top, width, headerHeight);
    CGFloat textTop = top + headerHeight + 8;
    _textView.frame = CGRectMake(left, textTop, width, MAX(0, self.view.bounds.size.height - textTop - safe.bottom - 12));
    _textView.textContainer.lineFragmentPadding = 0;
}

@end

static SGModRow *licenseRow(SGLicenseDocument *document) {
    SGModRow *row = SGPageRow(document.name, ^UIViewController *{
        return [[SGLicenseTextViewController alloc] initWithDocument:document];
    });
    row.subtitle = SGLocalized(document.subtitleKey);
    row.value = ^NSString *{ return document.licenseName; };
    row.symbol = [document.identifier isEqualToString:@"spotium"] ? @"doc.text" : @"shippingbox";
    return row;
}

UIViewController *SGLicensesPage(void) {
    NSMutableArray<SGModRow *> *own = [NSMutableArray array];
    NSMutableArray<SGModRow *> *thirdParty = [NSMutableArray array];
    for (SGLicenseDocument *doc in SGLicenseDocuments()) {
        if ([doc.identifier isEqualToString:@"spotium"]) [own addObject:licenseRow(doc)];
        else [thirdParty addObject:licenseRow(doc)];
    }
    return [[SGModPage alloc] initWithTitle:SGLocalized(@"about.licenses")
                                      intro:SGLocalized(@"licenses.intro")
                                   sections:@[
        SGSection(nil, own),
        SGSection(SGLocalized(@"licenses.third_party"), thirdParty),
    ]
                                     footer:SGLocalized(@"licenses.footer")];
}
