// The Imported LRC files page on the Lyrics page. Written for Spotium with the existing settings
// look: import for the current track, import unlinked, link a file to the current track, and swipe
// to delete.
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Player/PlayerState.h"
#import "Headers/SPTPlayer.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "LocalLyrics.h"

static void showAlert(UIViewController *owner, NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [owner presentViewController:alert animated:YES completion:nil];
}

static SPTPlayerTrack *playingTrack(void) {
    SPTPlayerState *state = SGPlayerState();
    return state.track;
}

static NSString *playingKey(void) {
    NSString *uri = SGURIString(playingTrack().URI);
    return uri.length ? (SGLocalFileLyricsKey(uri) ?: uri) : nil;
}

static NSString *playingName(void) {
    SPTPlayerTrack *track = playingTrack();
    NSString *title = track.trackTitle, *artist = track.artistName;
    if (!title.length) return @"this track";
    return artist.length ? [NSString stringWithFormat:@"“%@” by %@", title, artist] : [NSString stringWithFormat:@"“%@”", title];
}

@interface SGImportedLRCController : SGPage <UIDocumentPickerDelegate>
@end

@implementation SGImportedLRCController {
    NSArray<NSString *> *_files;
    NSString *_linkTarget;   // track URI to link a picked file to, nil for an unlinked import
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"Imported LRC files";
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableFooterView = SGNote(@"Your own .lrc files and pasted lyrics: line timestamps, [ti:], [ar:] and [offset:] tags are read, "
                                            @"and plain untimed lines are kept as they are. Files stay on this iPhone in the Documents folder. "
                                            @"A file or pasted lyric linked to a track is used for it whatever its tags say; other tracks match by "
                                            @"title and artist. Spotify's own lyrics page uses the first lyrics source after a restart.");
    _files = SGImportedLRCFiles();
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(reloadFiles) name:SGImportedLRCDidChangeNotification object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (self.tableView.tableFooterView) SGFitNote(self.tableView, self.tableView.tableFooterView, 16, 24);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadFiles];
}

- (void)reloadFiles {
    _files = SGImportedLRCFiles();
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return 2;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return playingKey() ? 3 : 1;   // import, paste, then linked or not-linked row
    return 2 + MAX((NSInteger)_files.count, 1);       // import, paste, then files or the empty row
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return SGSectionHeader(table, section == 0 ? @"Current track" : @"Imported files");
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return SGSectionHeaderHeight;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    return nil;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return SGSectionGap;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"lrc");
    cell.accessoryView = nil;
    cell.accessibilityTraits = UIAccessibilityTraitButton;
    if (path.section == 0) {
        SPTPlayerTrack *track = playingTrack();
        if (!playingKey() || !track) {
            SGFillCell(cell, @"Nothing playing", @"Start a track to link lyrics to it", SGGrey(), nil);
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.accessibilityTraits = UIAccessibilityTraitNone;
            return cell;
        }
        if (path.row == 0) {
            SGFillCell(cell, [NSString stringWithFormat:@"Import for %@", playingName()],
                       @"Choose an .lrc file for the current track", nil, @"square.and.arrow.down");
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            return cell;
        }
        if (path.row == 1) {
            SGFillCell(cell, [NSString stringWithFormat:@"Paste Lyrics for %@", playingName()],
                       @"Use lyric text copied to the clipboard, timed LRC or plain lines", nil, @"doc.on.clipboard");
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            return cell;
        }
        NSString *linked = SGImportedLRCLinkedTo(playingKey());
        if (linked.length) {
            SGFillCell(cell, [NSString stringWithFormat:@"Linked: %@", linked], @"Tap to remove the link", nil, @"link");
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        } else {
            SGFillCell(cell, @"Not linked", @"Pick a file below to link it, or let title and artist match", SGGrey(), nil);
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
            cell.accessibilityTraits = UIAccessibilityTraitNone;
        }
        return cell;
    }
    if (path.row == 0) {
        SGFillCell(cell, @"Import LRC file…", @"Kept on this iPhone; matching unlinked files by title and artist", nil, @"doc.badge.plus");
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        return cell;
    }
    if (path.row == 1) {
        SGFillCell(cell, @"Paste Lyrics…", @"Save clipboard text as an imported lyric; link it to a track from the list", nil, @"doc.on.clipboard");
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        return cell;
    }
    if (!_files.count) {
        SGFillCell(cell, @"No imported files", nil, SGGrey(), nil);
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.accessibilityTraits = UIAccessibilityTraitNone;
        return cell;
    }
    NSString *name = _files[(NSUInteger)path.row - 2];
    SGFillCell(cell, name, SGImportedLRCDetail(name), nil, nil);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    NSString *linked = SGImportedLRCLinkedTo(playingKey());
    if (linked.length && [linked isEqualToString:name]) {
        UIImageView *tick = SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16);
        tick.tintColor = SGGreen();
        cell.accessoryView = tick;
        cell.accessibilityTraits = UIAccessibilityTraitButton | UIAccessibilityTraitSelected;
    }
    return cell;
}

- (BOOL)tableView:(UITableView *)table shouldHighlightRowAtIndexPath:(NSIndexPath *)path {
    if (path.section == 0) {
        if (!playingKey()) return NO;
        if (path.row < 2) return YES;
        return SGImportedLRCLinkedTo(playingKey()).length > 0;
    }
    if (path.row < 2) return YES;
    return _files.count > 0;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section == 0) {
        if (!playingKey()) return;
        if (path.row == 0) {
            _linkTarget = playingKey();
            [self chooseFile];
        } else if (path.row == 1) {
            [self pasteLyricsLinkedTo:playingKey()];
        } else if (SGImportedLRCLinkedTo(playingKey()).length) {
            SGImportedLRCUnlink(playingKey());
            [self reloadFiles];
        }
        return;
    }
    if (path.row == 0) {
        _linkTarget = nil;
        [self chooseFile];
        return;
    }
    if (path.row == 1) {
        [self pasteLyricsLinkedTo:nil];
        return;
    }
    if (!_files.count) return;
    NSString *key = playingKey();
    if (!key.length) {
        showAlert(self, @"Nothing playing", @"Start a track first to link an imported file to it.");
        return;
    }
    SGImportedLRCLink(key, _files[(NSUInteger)path.row - 2]);
    [self reloadFiles];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)table trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)path {
    if (path.section != 1 || path.row < 2 || !_files.count) return nil;
    NSString *name = _files[(NSUInteger)path.row - 2];
    UIContextualAction *delete = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive title:@"Remove"
        handler:^(UIContextualAction *action, UIView *view, void (^done)(BOOL)) {
            BOOL deleted = SGDeleteImportedLRC(name);
            if (!deleted) showAlert(self, @"Could not remove the file", nil);
            else [self reloadFiles];
            done(deleted);
        }];
    delete.image = [UIImage systemImageNamed:@"trash"];
    return [UISwipeActionsConfiguration configurationWithActions:@[delete]];
}

- (void)pasteLyricsLinkedTo:(NSString *)target {
    NSString *copied = UIPasteboard.generalPasteboard.string;
    if (!copied.length) {
        showAlert(self, @"Nothing to paste", @"Copy lyric text first, then tap Paste Lyrics.");
        return;
    }
    NSString *title = playingTrack().trackTitle;
    NSString *suggested = target.length && title.length ? [title stringByAppendingString:@" - Lyrics"] : @"Pasted Lyrics";
    NSError *error = nil;
    NSString *name = SGImportLRCText(copied, suggested, target, &error);
    if (!name) {
        showAlert(self, @"Could not paste the lyrics", error.localizedDescription);
        return;
    }
    [self reloadFiles];
    if (target.length) {
        showAlert(self, @"Lyrics pasted", [NSString stringWithFormat:@"%@ is now linked to %@.", name, playingName()]);
    } else {
        showAlert(self, @"Lyrics pasted", [NSString stringWithFormat:@"%@ was saved. Tap it in the list to link it to a track.", name]);
    }
}

- (void)chooseFile {
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeData] asCopy:YES];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    NSString *target = _linkTarget;
    _linkTarget = nil;
    if (!url) return;
    if (![url.pathExtension.lowercaseString isEqualToString:@"lrc"]) {
        showAlert(self, @"Not an LRC file", @"Pick a file whose name ends in .lrc.");
        return;
    }
    NSError *error = nil;
    NSString *name = SGImportLRC(url, target, &error);
    if (!name) {
        showAlert(self, @"Could not import the file", error.localizedDescription);
        return;
    }
    [self reloadFiles];
    if (target.length) {
        showAlert(self, @"Lyrics imported", [NSString stringWithFormat:@"%@ is now linked to %@.", name, playingName()]);
    }
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)picker {
    _linkTarget = nil;
}

@end

UIViewController *SGImportedLRCPage(void) {
    return [SGImportedLRCController new];
}
