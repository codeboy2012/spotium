// Local Files pages: the settings page, the Your Files browser and the Edit Info editor.
// Written for Spotium with its settings look; LocalFiles.h owns the directory, scanning and edits.
#import <PhotosUI/PhotosUI.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/LyricsSources/LocalLyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Headers/SPTPlayer.h"

static NSString *const kEditNote = @"Only the names and cover shown in Spotify change. Your audio file is not changed.";

static void showAlert(UIViewController *owner, NSString *title, NSString *message) {
    if (!owner) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [owner presentViewController:alert animated:YES completion:nil];
}

static NSString *durationText(NSTimeInterval seconds) {
    if (!(seconds > 0) || !isfinite(seconds)) return @"";
    NSInteger total = (NSInteger)llround(seconds);
    return [NSString stringWithFormat:@"%ld:%02ld", (long)(total / 60), (long)(total % 60)];
}

// A rounded grey tile with a music note, for files that carry no embedded artwork.
static UIImage *placeholderArtwork(CGFloat side) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 2;
    format.opaque = NO;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format]
        imageWithActions:^(UIGraphicsImageRendererContext *context) {
            UIBezierPath *tile = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, side, side) cornerRadius:side * 0.16];
            [[UIColor colorWithWhite:0.2 alpha:1] setFill];
            [tile fill];
            UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:side * 0.42 weight:UIImageSymbolWeightMedium];
            UIImage *note = [[UIImage systemImageNamed:@"music.note" withConfiguration:config]
                imageWithTintColor:[UIColor colorWithWhite:0.78 alpha:1] renderingMode:UIImageRenderingModeAlwaysOriginal];
            CGSize size = note.size;
            [note drawInRect:CGRectMake((side - size.width) / 2, (side - size.height) / 2, size.width, size.height)];
        }];
}

static UIView *emptyStateView(NSString *symbol, NSString *title, NSString *subtitle) {
    UIView *view = [UIView new];
    UIImageView *icon = SGSymbolView(symbol, 34, UIImageSymbolWeightRegular, 56);
    icon.tintColor = SGGrey();
    UILabel *head = [UILabel new];
    head.text = title;
    head.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    head.textColor = UIColor.whiteColor;
    head.textAlignment = NSTextAlignmentCenter;
    UILabel *sub = [UILabel new];
    sub.text = subtitle;
    sub.font = [UIFont systemFontOfSize:13];
    sub.textColor = SGGrey();
    sub.textAlignment = NSTextAlignmentCenter;
    sub.numberOfLines = 0;
    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[icon, head, sub]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 8;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [stack setCustomSpacing:2 afterView:head];
    [view addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
        [stack.centerYAnchor constraintEqualToAnchor:view.centerYAnchor constant:-40],
        [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:view.leadingAnchor constant:32],
        [stack.trailingAnchor constraintLessThanOrEqualToAnchor:view.trailingAnchor constant:-32],
    ]];
    return view;
}

static UIView *loadingStateView(UIActivityIndicatorView *spinner) {
    UIView *view = [UIView new];
    spinner.translatesAutoresizingMaskIntoConstraints = NO;
    [view addSubview:spinner];
    [NSLayoutConstraint activateConstraints:@[
        [spinner.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
        [spinner.centerYAnchor constraintEqualToAnchor:view.centerYAnchor constant:-40],
    ]];
    return view;
}

#pragma mark - settings

static NSInteger sgKnownSongCount = -1;

static void confirmClearCovers(void) {
    UIViewController *host = SGTopController();
    if (!host) return;
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Clear downloaded covers?"
                         message:@"Covers picked for your local songs are removed. Your audio files and names stay as they are."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Clear" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        SGLocalClearCovers();
        UIViewController *top = SGTopController();
        if (!top) return;
        UIAlertController *done = [UIAlertController alertControllerWithTitle:@"Cleared"
                                                                       message:@"Covers picked for your local songs were removed."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [done addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [top presentViewController:done animated:YES completion:nil];
    }]];
    [host presentViewController:alert animated:YES completion:nil];
}

@interface SGLocalSettingsController : SGModPage
@end

@implementation SGLocalSettingsController {
    BOOL _counting;
}

- (instancetype)init {
    NSArray<NSString *> *extensions = SGLocalAudioExtensions() ?: @[];
    NSString *formats = [[extensions valueForKey:@"uppercaseString"] componentsJoinedByString:@", "];
    NSString *footer = [NSString stringWithFormat:@"Audio files live in Spotify's Documents folder. Add them from the Files app under On My iPhone > Spotify, or tap Import in Your Files. Supported formats: %@. Names, covers and imported lyrics stay on this iPhone; your audio files are never changed.", formats];

    SGModRow *open = SGWithSymbol(SGPageRow(@"Open Your Files", ^UIViewController *{ return SGYourFilesBrowserPage(); }), @"folder");
    open.value = ^NSString *{
        return sgKnownSongCount >= 0 ? [NSString stringWithFormat:@"%ld", (long)sgKnownSongCount] : @"";
    };
    SGModRow *lyrics = SGWithSymbol(SGPageRow(@"Imported lyrics files", ^UIViewController *{ return SGImportedLRCPage(); }), @"quote.bubble");
    lyrics.value = ^NSString *{ return @(SGImportedLRCFiles().count).stringValue; };
    SGModRow *clear = SGWithSymbol(SGActionRow(@"Clear Downloaded Covers", @"Remove covers picked for your local songs", ^{ confirmClearCovers(); }), @"trash");
    clear.color = SGRed();

    if (!(self = [super initWithTitle:@"Local Files" intro:nil
                             sections:@[SGNotedSection(nil, @[open, lyrics, clear], footer)] footer:nil])) return nil;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(rescanCount) name:SGLocalFilesDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(reloadCounts) name:SGLocalFileEditsDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(reloadCounts) name:SGImportedLRCDidChangeNotification object:nil];
    [self rescanCount];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadCounts];
    [self rescanCount];
}

- (void)reloadCounts {
    if (self.isViewLoaded) [self.tableView reloadData];
}

// Counting scans off the main thread; the row reads the last count so opening the page never
// waits on a large Documents folder.
- (void)rescanCount {
    if (_counting) return;
    _counting = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray<SGLocalFile *> *files = SGLocalScanDocuments() ?: @[];
        NSInteger count = (NSInteger)files.count;
        dispatch_async(dispatch_get_main_queue(), ^{
            sgKnownSongCount = count;
            SGLocalSettingsController *strong = weakSelf;
            if (!strong) return;
            strong->_counting = NO;
            if (strong.isViewLoaded) [strong.tableView reloadData];
        });
    });
}

@end

UIViewController *SGLocalFilesSettingsPage(void) {
    return [[SGLocalSettingsController alloc] init];
}

#pragma mark - cover cell and edit info

@interface SGLocalCoverCell : UITableViewCell
@property (nonatomic, strong) UIImageView *coverView;
- (void)setCoverImage:(UIImage *)image;
@end

@implementation SGLocalCoverCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if (!(self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) return nil;
    self.backgroundColor = SGCardBackground();
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _coverView = [UIImageView new];
    _coverView.translatesAutoresizingMaskIntoConstraints = NO;
    _coverView.contentMode = UIViewContentModeScaleAspectFill;
    _coverView.clipsToBounds = YES;
    _coverView.layer.cornerRadius = 12;
    _coverView.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1];
    [self.contentView addSubview:_coverView];
    [NSLayoutConstraint activateConstraints:@[
        [_coverView.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:16],
        [_coverView.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-16],
        [_coverView.centerXAnchor constraintEqualToAnchor:self.contentView.centerXAnchor],
        [_coverView.widthAnchor constraintEqualToConstant:160],
        [_coverView.heightAnchor constraintEqualToConstant:160],
    ]];
    return self;
}

- (void)setCoverImage:(UIImage *)image {
    self.coverView.image = image ?: placeholderArtwork(160);
}

@end

@interface SGLocalEditController : SGPage <PHPickerViewControllerDelegate, UITextFieldDelegate>
- (instancetype)initWithFile:(SGLocalFile *)file;
@end

@interface SGLocalEditController ()
@property (nonatomic, strong) SGLocalFile *file;
@property (nonatomic, strong) UITextField *titleField, *artistField, *albumField;
@property (nonatomic, strong) UIImage *pickedCover;
@property (nonatomic) BOOL coverRemoved;
@end

@implementation SGLocalEditController

- (instancetype)initWithFile:(SGLocalFile *)file {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    _file = file;
    _coverRemoved = NO;
    self.title = @"Edit Info";
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Save" style:UIBarButtonItemStyleDone
                                                                              target:self action:@selector(saveTapped)];
    self.navigationItem.rightBarButtonItem.accessibilityLabel = @"Save file info";
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    self.tableView.estimatedRowHeight = 56;
    [self.tableView registerClass:SGLocalCoverCell.class forCellReuseIdentifier:@"coverCell"];

    NSDictionary<NSString *, id> *info = SGLocalFileInfo(_file.uri) ?: @{};
    _titleField = [self fieldWithLabel:@"Title" text:info[@"title"] placeholder:_file.title];
    _artistField = [self fieldWithLabel:@"Artist" text:info[@"artist"] placeholder:_file.artist];
    _albumField = [self fieldWithLabel:@"Album" text:info[@"album"] placeholder:_file.album.length ? _file.album : @"Album"];
}

- (UITextField *)fieldWithLabel:(NSString *)label text:(id)text placeholder:(NSString *)placeholder {
    UITextField *field = [UITextField new];
    field.translatesAutoresizingMaskIntoConstraints = NO;
    field.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    field.textColor = UIColor.whiteColor;
    field.tintColor = SGGreen();
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.autocapitalizationType = UITextAutocapitalizationTypeWords;
    field.returnKeyType = UIReturnKeyDone;
    field.delegate = self;
    field.accessibilityLabel = label;
    field.text = [text isKindOfClass:NSString.class] ? text : @"";
    NSString *hint = [placeholder isKindOfClass:NSString.class] ? placeholder : @"";
    if (hint.length) {
        field.attributedPlaceholder = [[NSAttributedString alloc] initWithString:hint
            attributes:@{NSForegroundColorAttributeName: [UIColor colorWithWhite:0.5 alpha:1]}];
    }
    return field;
}

- (UIImage *)shownCover {
    if (_pickedCover) return _pickedCover;
    if (_coverRemoved) return nil;
    return _file.displayArtwork;
}

- (void)updateCoverPreview {
    SGLocalCoverCell *cell = (SGLocalCoverCell *)[self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:0]];
    if ([cell isKindOfClass:SGLocalCoverCell.class]) [cell setCoverImage:[self shownCover]];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return 3;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 2 + ([self shownCover] ? 1 : 0);
    if (section == 1) return 3;
    return 1;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    if (section == 0) return SGSectionHeader(table, @"Cover");
    if (section == 1) return SGSectionHeader(table, @"Names");
    return nil;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return section == 2 ? SGSectionGap : SGSectionHeaderHeight;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    return section == 1 ? SGSectionFooter(table, kEditNote) : nil;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return section == 1 ? SGSectionFooterHeight(table, kEditNote) : CGFLOAT_MIN;
}

- (UITableViewCell *)actionCellInTable:(UITableView *)table title:(NSString *)title subtitle:(NSString *)subtitle
                               symbol:(NSString *)symbol destructive:(BOOL)destructive {
    UITableViewCell *cell = SGDequeueCell(table, @"action");
    SGFillCell(cell, title, subtitle, destructive ? SGRed() : nil, symbol);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    if (path.section == 0) {
        if (path.row == 0) {
            SGLocalCoverCell *cell = [table dequeueReusableCellWithIdentifier:@"coverCell" forIndexPath:path];
            [cell setCoverImage:[self shownCover]];
            return cell;
        }
        if (path.row == 1) {
            return [self actionCellInTable:table title:@"Choose Photo" subtitle:@"Pick a cover image from your photos"
                                    symbol:@"photo.on.rectangle" destructive:NO];
        }
        return [self actionCellInTable:table title:@"Remove Cover" subtitle:nil symbol:@"trash" destructive:YES];
    }
    if (path.section == 1) {
        static NSArray<NSString *> *labels;
        static dispatch_once_t once;
        dispatch_once(&once, ^{ labels = @[@"Title", @"Artist", @"Album"]; });
        UITableViewCell *cell = SGDequeueCell(table, @"field");
        for (UIView *old in cell.contentView.subviews.copy) [old removeFromSuperview];
        cell.backgroundColor = SGCardBackground();
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.accessoryView = nil;

        UILabel *label = [UILabel new];
        label.text = labels[(NSUInteger)path.row];
        label.font = SGSubtitleFont();
        label.textColor = SGGrey();
        label.translatesAutoresizingMaskIntoConstraints = NO;
        [label setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
        [label setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];

        UITextField *field = path.row == 0 ? _titleField : path.row == 1 ? _artistField : _albumField;
        [field removeFromSuperview];
        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[label, field]];
        stack.axis = UILayoutConstraintAxisHorizontal;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.spacing = 12;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:stack];
        [NSLayoutConstraint activateConstraints:@[
            [stack.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:16],
            [stack.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-16],
            [stack.topAnchor constraintEqualToAnchor:cell.contentView.topAnchor],
            [stack.bottomAnchor constraintEqualToAnchor:cell.contentView.bottomAnchor],
            [stack.heightAnchor constraintGreaterThanOrEqualToConstant:48],
            [label.widthAnchor constraintEqualToConstant:52],
        ]];
        return cell;
    }
    return [self actionCellInTable:table title:@"Reset to File Tags" subtitle:@"Use the file's own title, artist, album and cover"
                            symbol:@"arrow.counterclockwise" destructive:YES];
}

- (BOOL)tableView:(UITableView *)table shouldHighlightRowAtIndexPath:(NSIndexPath *)path {
    return !(path.section == 0 && path.row == 0);
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section == 0) {
        if (path.row == 1) {
            [self choosePhoto];
        } else if (path.row == 2) {
            self.pickedCover = nil;
            self.coverRemoved = YES;
            [self updateCoverPreview];
            [table reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationAutomatic];
        }
        return;
    }
    if (path.section == 2) [self confirmReset];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (void)choosePhoto {
    PHPickerConfiguration *config = [[PHPickerConfiguration alloc] init];
    config.filter = [PHPickerFilter imagesFilter];
    config.selectionLimit = 1;
    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:config];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    PHPickerResult *result = results.firstObject;
    if (!result) return;
    if (![result.itemProvider canLoadObjectOfClass:UIImage.class]) {
        showAlert(self, @"Could not use that image", @"Pick a photo or image file instead.");
        return;
    }
    __weak typeof(self) weakSelf = self;
    [result.itemProvider loadObjectOfClass:UIImage.class completionHandler:^(__kindof id<NSItemProviderReading> object, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGLocalEditController *strong = weakSelf;
            if (!strong) return;
            if (![object isKindOfClass:UIImage.class]) {
                showAlert(strong, @"Could not use that image", error.localizedDescription ?: @"Pick a photo or image file instead.");
                return;
            }
            strong.pickedCover = (UIImage *)object;
            strong.coverRemoved = NO;
            [strong updateCoverPreview];
            [strong.tableView reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationAutomatic];
        });
    }];
}

- (void)confirmReset {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Reset to file tags?"
                         message:@"The file's own title, artist and album come back, and a picked cover is removed."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        SGLocalEditController *strong = weakSelf;
        if (!strong) return;
        NSError *error = nil;
        if (!SGLocalFileSaveEdit(strong.file.uri, @{}, nil, NO, &error)) {
            showAlert(strong, @"Could not reset", error.localizedDescription ?: @"The file's edits could not be cleared.");
            return;
        }
        [strong.navigationController popViewControllerAnimated:YES];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)saveTapped {
    [self.view endEditing:YES];
    NSMutableDictionary<NSString *, NSString *> *names = [NSMutableDictionary dictionary];
    NSCharacterSet *spaces = NSCharacterSet.whitespaceAndNewlineCharacterSet;
    NSString *title = [_titleField.text stringByTrimmingCharactersInSet:spaces];
    NSString *artist = [_artistField.text stringByTrimmingCharactersInSet:spaces];
    NSString *album = [_albumField.text stringByTrimmingCharactersInSet:spaces];
    if (title.length) names[@"title"] = title;
    if (artist.length) names[@"artist"] = artist;
    if (album.length) names[@"album"] = album;
    BOOL keepCover = _pickedCover == nil && !_coverRemoved;
    NSError *error = nil;
    if (!SGLocalFileSaveEdit(_file.uri, names, _pickedCover, keepCover, &error)) {
        showAlert(self, @"Could not save", error.localizedDescription ?: @"The changes could not be saved.");
        return;
    }
    [self.navigationController popViewControllerAnimated:YES];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

@end

#pragma mark - Your Files browser

@interface SGLocalSongCell : UITableViewCell
- (void)configureWithFile:(SGLocalFile *)file playing:(BOOL)playing;
@end

@implementation SGLocalSongCell {
    UILabel *_duration;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    if (!(self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) return nil;
    self.backgroundColor = SGCardBackground();
    self.selectionStyle = UITableViewCellSelectionStyleDefault;
    self.tintColor = SGGreen();
    self.separatorInset = UIEdgeInsetsMake(0, 80, 0, 0);
    _duration = [UILabel new];
    _duration.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightRegular];
    _duration.textColor = SGGrey();
    _duration.textAlignment = NSTextAlignmentRight;
    self.accessoryView = _duration;
    return self;
}

- (void)configureWithFile:(SGLocalFile *)file playing:(BOOL)playing {
    UIListContentConfiguration *content = [UIListContentConfiguration subtitleCellConfiguration];
    content.image = file.displayArtwork ?: placeholderArtwork(48);
    content.imageProperties.maximumSize = CGSizeMake(48, 48);
    content.imageProperties.reservedLayoutSize = CGSizeMake(48, 48);
    content.imageProperties.cornerRadius = 7;
    content.imageToTextPadding = 14;
    content.text = file.displayTitle;
    content.textProperties.font = SGTitleFont();
    content.textProperties.color = playing ? SGGreen() : UIColor.whiteColor;
    content.textProperties.numberOfLines = 1;
    NSString *artist = file.displayArtist.length ? file.displayArtist : @"Unknown Artist";
    content.secondaryText = file.displayAlbum.length ? [NSString stringWithFormat:@"%@ · %@", artist, file.displayAlbum] : artist;
    content.secondaryTextProperties.font = SGSubtitleFont();
    content.secondaryTextProperties.color = SGGrey();
    content.secondaryTextProperties.numberOfLines = 1;
    content.textToSecondaryTextVerticalPadding = 1;
    content.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(12, 16, 12, 12);
    self.contentConfiguration = content;
    _duration.text = durationText(file.duration);
    _duration.textColor = playing ? SGGreen() : SGGrey();
    [_duration sizeToFit];
    self.accessibilityLabel = [NSString stringWithFormat:@"%@, %@", file.displayTitle, artist];
    self.accessibilityHint = @"Plays this file";
}

@end

@interface SGYourFilesController : SGPage <UISearchResultsUpdating, UIDocumentPickerDelegate, SGPlayerStateObserver>
@end

@implementation SGYourFilesController {
    NSArray<SGLocalFile *> *_allFiles;
    NSArray<SGLocalFile *> *_shown;
    NSString *_query;
    BOOL _scanning;
    UISearchController *_search;
    UIActivityIndicatorView *_spinner;
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"Your Files";
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.estimatedRowHeight = 72;
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    [self.tableView registerClass:SGLocalSongCell.class forCellReuseIdentifier:@"song"];

    UIBarButtonItem *import = [[UIBarButtonItem alloc] initWithTitle:@"Import" style:UIBarButtonItemStylePlain
                                                               target:self action:@selector(importTapped)];
    import.accessibilityLabel = @"Import audio files";
    self.navigationItem.rightBarButtonItem = import;

    _search = [[UISearchController alloc] initWithSearchResultsController:nil];
    _search.searchResultsUpdater = self;
    _search.obscuresBackgroundDuringPresentation = NO;
    _search.searchBar.placeholder = @"Search your files";
    _search.searchBar.searchTextField.textColor = UIColor.whiteColor;
    self.navigationItem.searchController = _search;
    self.navigationItem.hidesSearchBarWhenScrolling = NO;
    self.definesPresentationContext = YES;

    _spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _spinner.color = SGGrey();
    _spinner.hidesWhenStopped = YES;

    NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
    [center addObserver:self selector:@selector(libraryChanged) name:SGLocalFilesDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(editsChanged) name:SGLocalFileEditsDidChangeNotification object:nil];
    SGAddPlayerStateObserver(self);
    [self updateBackground];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
    [self scan];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (void)scan {
    if (_scanning) return;
    _scanning = YES;
    if (!_allFiles.count) [self updateBackground];
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray<SGLocalFile *> *files = SGLocalScanDocuments() ?: @[];
        dispatch_async(dispatch_get_main_queue(), ^{
            SGYourFilesController *strong = weakSelf;
            if (!strong) return;
            strong->_scanning = NO;
            strong->_allFiles = files;
            [strong applyFilter];
            [strong.tableView reloadData];
        });
    });
}

- (void)libraryChanged {
    [self scan];
}

- (void)editsChanged {
    [self applyFilter];
    [self.tableView reloadData];
}

- (void)applyFilter {
    NSArray<SGLocalFile *> *all = _allFiles ?: @[];
    NSString *query = [_query stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    _shown = query.length ? (SGLocalSearchFiles(all, query) ?: @[]) : all;
    [self updateBackground];
}

- (void)updateBackground {
    if (_scanning && !_allFiles.count) {
        self.tableView.backgroundView = loadingStateView(_spinner);
        [_spinner startAnimating];
        return;
    }
    [_spinner stopAnimating];
    if (!_allFiles.count) {
        self.tableView.backgroundView = emptyStateView(@"music.note.list", @"No files yet",
            @"Tap Import to add MP3, M4A, FLAC, WAV, AAC, ALAC or OGG files.");
    } else if (!_shown.count) {
        self.tableView.backgroundView = emptyStateView(@"magnifyingglass", @"No results in your files.",
            @"Try another title, artist or album.");
    } else {
        self.tableView.backgroundView = nil;
    }
}

- (BOOL)isPlayingFile:(SGLocalFile *)file {
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI);
    return uri.length && [uri isEqualToString:file.uri];
}

- (void)refreshVisibleCells {
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        if (![cell isKindOfClass:SGLocalSongCell.class]) continue;
        NSIndexPath *path = [self.tableView indexPathForCell:cell];
        if (!path || path.row < 0 || (NSUInteger)path.row >= _shown.count) continue;
        SGLocalFile *file = _shown[(NSUInteger)path.row];
        [(SGLocalSongCell *)cell configureWithFile:file playing:[self isPlayingFile:file]];
    }
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    [self refreshVisibleCells];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return _shown.count ? 1 : 0;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_shown.count;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return SGSectionHeader(table, [NSString stringWithFormat:@"Songs (%lu)", (unsigned long)_shown.count]);
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return _shown.count ? SGSectionHeaderHeight : CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    SGLocalSongCell *cell = [table dequeueReusableCellWithIdentifier:@"song" forIndexPath:path];
    SGLocalFile *file = _shown[(NSUInteger)path.row];
    [cell configureWithFile:file playing:[self isPlayingFile:file]];
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if ((NSUInteger)path.row >= _shown.count) return;
    [self playFile:_shown[(NSUInteger)path.row]];
}

- (BOOL)playFile:(SGLocalFile *)file {
    if (SGLocalPlayFile(file)) {
        [self refreshVisibleCells];
        return YES;
    }
    showAlert(self, @"Could not play this file", @"Spotify did not accept the play command. Restart Spotify and try again.");
    return NO;
}

- (void)playForLyrics:(SGLocalFile *)file {
    if (![self playFile:file]) return;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGYourFilesController *strong = weakSelf;
        if (!strong || !strong.viewIfLoaded.window) return;
        strong->_search.active = NO;
        SGShowPage(strong, SGImportedLRCPage());
    });
}

- (void)editFile:(SGLocalFile *)file {
    _search.active = NO;
    SGShowPage(self, [[SGLocalEditController alloc] initWithFile:file]);
}

- (void)importTapped {
    _search.active = NO;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeAudio] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = YES;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    if (!urls.count) return;
    // Copying and the rescan happen off the main thread; the library note refreshes the list.
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSError *error = nil;
        if (SGLocalImportURLs(urls, &error)) return;
        NSString *message = error.localizedDescription.length ? error.localizedDescription
            : @"None of the selected files could be copied into Spotify's Documents folder.";
        dispatch_async(dispatch_get_main_queue(), ^{
            SGYourFilesController *strong = weakSelf;
            if (strong) showAlert(strong, @"Could not import", message);
        });
    });
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)table trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)path {
    if ((NSUInteger)path.row >= _shown.count) return nil;
    SGLocalFile *file = _shown[(NSUInteger)path.row];
    __weak typeof(self) weakSelf = self;
    UIContextualAction *edit = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleNormal title:@"Edit"
        handler:^(UIContextualAction *action, UIView *source, void (^completion)(BOOL)) {
            completion(YES);
            [weakSelf editFile:file];
        }];
    edit.image = [UIImage systemImageNamed:@"pencil"];
    edit.backgroundColor = [UIColor colorWithWhite:0.25 alpha:1];
    return [UISwipeActionsConfiguration configurationWithActions:@[edit]];
}

- (UIContextMenuConfiguration *)tableView:(UITableView *)table contextMenuConfigurationForRowAtIndexPath:(NSIndexPath *)path point:(CGPoint)point {
    if ((NSUInteger)path.row >= _shown.count) return nil;
    SGLocalFile *file = _shown[(NSUInteger)path.row];
    __weak typeof(self) weakSelf = self;
    return [UIContextMenuConfiguration configurationWithIdentifier:nil previewProvider:nil actionProvider:^UIMenu *(NSArray<UIMenuElement *> *suggestedActions) {
        SGYourFilesController *strong = weakSelf;
        if (!strong) return nil;
        UIAction *play = [UIAction actionWithTitle:@"Play" image:[UIImage systemImageNamed:@"play.fill"] identifier:nil
            handler:^(__kindof UIAction *action) { [strong playFile:file]; }];
        UIAction *edit = [UIAction actionWithTitle:@"Edit Info" image:[UIImage systemImageNamed:@"pencil"] identifier:nil
            handler:^(__kindof UIAction *action) { [strong editFile:file]; }];
        UIAction *lyrics = [UIAction actionWithTitle:@"Lyrics" image:[UIImage systemImageNamed:@"quote.bubble"] identifier:nil
            handler:^(__kindof UIAction *action) { [strong playForLyrics:file]; }];
        return [UIMenu menuWithTitle:@"" image:nil identifier:nil options:0 children:@[play, edit, lyrics]];
    }];
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    _query = searchController.searchBar.text ?: @"";
    [self applyFilter];
    [self.tableView reloadData];
}

@end

UIViewController *SGYourFilesBrowserPage(void) {
    return [[SGYourFilesController alloc] init];
}
