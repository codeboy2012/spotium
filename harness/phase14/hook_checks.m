// Executable checks for the production hook helpers (SGRMiniArtistOverlay and SGRTabBarFade) with
// real UIKit views, run inside Phase14LookHarness. They cover repeated layout passes, track changes,
// existing Spotify labels, disabled state and fade geometry/touch behavior; they do not run Spotify.
#import "hook_checks.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <stdint.h>
#import <string.h>
#import "Redesigned/NowPlayingBar/SGRMiniArtistOverlay.h"
#import "Redesigned/Navbar/SGRTabBarFade.h"
#import "Shared/Lyrics/LyricsAwake.h"
#import "Shared/Player/HoldSpeed.h"
#import <AVFoundation/AVFoundation.h>
#import <zlib.h>
#import "Shared/Player/PlayerVideoChip.h"
#import "Shared/Player/GameMode.h"
#import "Shared/Privacy/CleanLinks.h"
#import "Shared/LyricsSources/LyricsExtraParsers.h"

static int sg_passed, sg_failed;

static void sg_check(BOOL ok, NSString *name) {
    if (ok) {
        sg_passed++;
        NSLog(@"[harness] ok %@", name);
    } else {
        sg_failed++;
        NSLog(@"[harness] FAIL %@", name);
    }
}

static UILabel *sg_title(CGFloat x, CGFloat y, CGFloat w, CGFloat h, NSString *text, CGFloat size) {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(x, y, w, h)];
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:UIFontWeightSemibold];
    return label;
}

static UILabel *sg_artistOverlay(UIView *card) {
    for (UIView *view in card.subviews) {
        if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).accessibilityIdentifier isEqualToString:@"spotium.miniplayer.artist"]) {
            return (UILabel *)view;
        }
    }
    return nil;
}

static NSInteger sg_overlayCount(UIView *card) {
    NSInteger count = 0;
    for (UIView *view in card.subviews) {
        if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).accessibilityIdentifier isEqualToString:@"spotium.miniplayer.artist"]) count++;
    }
    return count;
}

static NSInteger sg_fadeCount(UIView *stockBar) {
    NSInteger count = 0;
    for (UIView *view in stockBar.subviews) if ([view isKindOfClass:SGRTabBarFadeView.class]) count++;
    return count;
}

void SGPhase14RunHookChecks(void) {
    @autoreleasepool {
        // Mini-player artist overlay: repeated layout passes must not hide the owned label.
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 386, 56)];
        UILabel *title = sg_title(56, 8, 200, 20, @"Starboy", 15);
        [card addSubview:title];
        SGRApplyMiniArtistOverlay(card, YES, @"Starboy", @"The Weeknd", UIColor.whiteColor);
        UILabel *overlay = sg_artistOverlay(card);
        sg_check(overlay != nil, @"artist overlay created");
        sg_check(overlay != nil && !overlay.hidden && [overlay.text isEqualToString:@"The Weeknd"], @"artist overlay visible with artist text");
        sg_check(overlay != nil && !overlay.userInteractionEnabled, @"artist overlay ignores touches");
        sg_check(fabs(title.transform.ty) > 0.5, @"title moved up for artist line");
        sg_check(overlay != nil && fabs(overlay.frame.origin.x - 56) < 0.5 && fabs(overlay.frame.size.width - 200) < 0.5, @"artist overlay aligned under title");
        SGRApplyMiniArtistOverlay(card, YES, @"Starboy", @"The Weeknd", UIColor.whiteColor);
        sg_check(sg_overlayCount(card) == 1, @"repeat apply keeps one artist overlay");
        sg_check(overlay != nil && !overlay.hidden, @"artist overlay stays visible after repeated layout pass");
        sg_check(fabs(title.transform.ty) > 0.5, @"title stays moved after repeated layout pass");
        sg_check(SGRMiniArtistTitleLabel(card, @"Starboy", @"The Weeknd") == title, @"title lookup excludes overlay and finds title");
        SGRApplyMiniArtistOverlay(card, YES, @"Starboy", @"Daft Punk", UIColor.whiteColor);
        sg_check(overlay != nil && !overlay.hidden && [overlay.text isEqualToString:@"Daft Punk"], @"track change updates artist overlay");
        sg_check(sg_overlayCount(card) == 1, @"track change keeps one artist overlay");

        // Spotify already shows an artist label: do not add a duplicate or move the title.
        UIView *existingCard = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 386, 56)];
        UILabel *existingTitle = sg_title(56, 6, 200, 20, @"Starboy", 15);
        UILabel *existingArtist = sg_title(56, 30, 180, 16, @"The Weeknd", 12);
        [existingCard addSubview:existingTitle];
        [existingCard addSubview:existingArtist];
        SGRApplyMiniArtistOverlay(existingCard, YES, @"Starboy", @"The Weeknd", UIColor.whiteColor);
        UILabel *existingOverlay = sg_artistOverlay(existingCard);
        sg_check(existingOverlay == nil || existingOverlay.hidden, @"existing Spotify artist prevents duplicate overlay");
        sg_check(fabs(existingTitle.transform.ty) < 0.001, @"title stays in place when artist already shown");

        // Disabled restores the title and hides the overlay.
        SGRApplyMiniArtistOverlay(card, NO, @"Starboy", @"The Weeknd", UIColor.whiteColor);
        sg_check(overlay != nil && overlay.hidden && fabs(title.transform.ty) < 0.001, @"disable hides artist and restores title");

        // A known title that does not match any label hides the artist instead of guessing.
        UIView *mismatchCard = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 386, 56)];
        UILabel *mismatchTitle = sg_title(56, 8, 200, 20, @"Starboy", 15);
        [mismatchCard addSubview:mismatchTitle];
        SGRApplyMiniArtistOverlay(mismatchCard, YES, @"Other Song", @"The Weeknd", UIColor.whiteColor);
        UILabel *mismatchOverlay = sg_artistOverlay(mismatchCard);
        sg_check(mismatchOverlay == nil || mismatchOverlay.hidden, @"mismatched title hides artist safely");
        sg_check(SGRMiniArtistTitleLabel(mismatchCard, @"Other Song", @"The Weeknd") == nil, @"mismatched title lookup returns nil");

        // With no state title, use one wide non-artist label; ambiguity or artist-only stays nil.
        sg_check(SGRMiniArtistTitleLabel(mismatchCard, nil, @"The Weeknd") == mismatchTitle, @"nil title uses single wide label");
        UILabel *secondWide = sg_title(56, 30, 190, 16, @"Album", 12);
        [mismatchCard addSubview:secondWide];
        sg_check(SGRMiniArtistTitleLabel(mismatchCard, nil, @"The Weeknd") == nil, @"nil title with two wide labels returns nil");
        UIView *artistOnlyCard = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 386, 56)];
        UILabel *artistOnly = sg_title(56, 8, 200, 20, @"The Weeknd", 15);
        [artistOnlyCard addSubview:artistOnly];
        sg_check(SGRMiniArtistTitleLabel(artistOnlyCard, nil, @"The Weeknd") == nil, @"nil-title lookup ignores artist label");

        // Fade underlay: gradient class, host geometry, touch-through, idempotence and off state.
        UIView *stock = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 49)];
        UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, -34, 390, 83)];
        [stock addSubview:host];
        SGRSyncTabBarFade(stock, YES, host);
        UIView *fade = stock.subviews.firstObject;
        sg_check([fade isKindOfClass:SGRTabBarFadeView.class], @"fade view is SGRTabBarFadeView");
        sg_check(fade.superview == stock && stock.subviews.firstObject == fade, @"fade inserted at index 0 below host");
        sg_check(fade && !fade.hidden && CGRectEqualToRect(fade.frame, host.frame), @"fade covers the glass host frame");
        sg_check(fade && !fade.userInteractionEnabled && fade.accessibilityElementsHidden, @"fade ignores touches and accessibility");
        sg_check([fade.layer isKindOfClass:CAGradientLayer.class], @"fade uses a gradient layer");
        SGRSyncTabBarFade(stock, YES, host);
        sg_check(sg_fadeCount(stock) == 1, @"repeat fade sync keeps one underlay");
        SGRSyncTabBarFade(stock, NO, host);
        sg_check(fade.hidden, @"disable hides fade underlay");
        UIView *noHostStock = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 50)];
        SGRSyncTabBarFade(noHostStock, YES, nil);
        UIView *noHostFade = noHostStock.subviews.firstObject;
        sg_check(noHostFade && !noHostFade.hidden && CGRectEqualToRect(noHostFade.frame, noHostStock.bounds), @"fade without host uses stock bar bounds");

        // Keep screen on while lyrics are open and playing: pure decision rule.
        sg_check(!SGLyricsAwakeWanted(NO, YES, YES, YES), @"keep-awake stays off when disabled");
        sg_check(SGLyricsAwakeWanted(YES, YES, YES, YES), @"keep-awake on when enabled, lyrics open, playing and active");
        sg_check(!SGLyricsAwakeWanted(YES, NO, YES, YES), @"keep-awake releases when lyrics close");
        sg_check(!SGLyricsAwakeWanted(YES, YES, NO, YES), @"keep-awake releases when playback pauses");
        sg_check(!SGLyricsAwakeWanted(YES, YES, YES, NO), @"keep-awake releases when app leaves foreground");

        // Hold 2x speed: edge zones and one-shot recognizer attachment.
        CGSize holdSize = CGSizeMake(300, 300);
        sg_check(SGHoldSpeedZoneAt(CGPointMake(10, 150), holdSize) == SGHoldSpeedZoneLeft, @"hold speed left edge zone");
        sg_check(SGHoldSpeedZoneAt(CGPointMake(150, 150), holdSize) == SGHoldSpeedZoneNone, @"hold speed center has no zone");
        sg_check(SGHoldSpeedZoneAt(CGPointMake(290, 150), holdSize) == SGHoldSpeedZoneRight, @"hold speed right edge zone");
        sg_check(SGHoldSpeedZoneAt(CGPointZero, CGSizeZero) == SGHoldSpeedZoneNone, @"hold speed zero size has no zone");
        sg_check(SGHoldSpeedZoneAt(CGPointMake(-1, 150), holdSize) == SGHoldSpeedZoneNone, @"hold speed out of bounds has no zone");
        UIView *holdHost = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 300, 300)];
        SGHoldSpeedAttach(holdHost);
        SGHoldSpeedAttach(holdHost);
        NSUInteger presses = 0;
        for (UIGestureRecognizer *g in holdHost.gestureRecognizers) {
            if ([g isKindOfClass:UILongPressGestureRecognizer.class]) presses++;
        }
        sg_check(presses == 1, @"hold speed attaches one long-press recognizer per host");
        SGHoldSpeedAttach(nil);
        SGHoldSpeedCancel();
        sg_check(YES, @"hold speed handles nil host and inactive cancel");

        // Switch to video chip: hide, repeat, restore and leave other views alone.
        UIView *chipTree = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 300)];
        UIButton *videoChip = [UIButton buttonWithType:UIButtonTypeSystem];
        [videoChip setTitle:@"Switch to video" forState:UIControlStateNormal];
        videoChip.frame = CGRectMake(100, 10, 160, 32);
        [chipTree addSubview:videoChip];
        UIView *otherView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 20, 20)];
        [chipTree addSubview:otherView];
        sg_check(SGApplyHideSwitchToVideo(nil, YES) == NO, @"video chip helper tolerates nil root");
        sg_check(SGApplyHideSwitchToVideo(chipTree, YES) == YES, @"video chip helper hides switch-to-video button");
        sg_check(videoChip.alpha == 0 && !videoChip.userInteractionEnabled && videoChip.accessibilityElementsHidden,
                 @"hidden video chip is invisible, untouchable and out of accessibility");
        sg_check(otherView.alpha == 1, @"video chip helper leaves other views visible");
        sg_check(SGApplyHideSwitchToVideo(chipTree, YES) == NO, @"repeat video chip hide is a no-op");
        sg_check(SGApplyHideSwitchToVideo(chipTree, NO) == YES, @"video chip helper restores hidden button");
        sg_check(videoChip.alpha == 1 && videoChip.userInteractionEnabled && !videoChip.accessibilityElementsHidden,
                 @"restored video chip is visible, touchable and accessible again");
        sg_check(SGApplyHideSwitchToVideo(chipTree, NO) == NO, @"restore after restore is a no-op");

        // Custom chip container: hide the container, not just its label, and leave sibling controls.
        UIView *chipRow = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 60)];
        UIView *customChip = [[UIView alloc] initWithFrame:CGRectMake(8, 8, 180, 40)];
        UILabel *customChipLabel = sg_title(12, 6, 150, 24, @"Switch to video", 15);
        [customChip addSubview:customChipLabel];
        UIButton *shareSibling = [UIButton buttonWithType:UIButtonTypeSystem];
        [shareSibling setTitle:@"Share" forState:UIControlStateNormal];
        shareSibling.frame = CGRectMake(260, 8, 90, 40);
        [chipRow addSubview:customChip];
        [chipRow addSubview:shareSibling];
        sg_check(SGApplyHideSwitchToVideo(chipRow, YES) == YES, @"custom chip container is hidden from its label");
        sg_check(customChip.alpha == 0 && !customChip.userInteractionEnabled && customChipLabel.alpha == 1,
                 @"custom chip container hides the background and touch target, not just its label");
        sg_check(shareSibling.alpha == 1 && shareSibling.userInteractionEnabled, @"custom chip hide leaves sibling control alone");
        sg_check(SGApplyHideSwitchToVideo(chipRow, NO) == YES && customChip.alpha == 1 && shareSibling.alpha == 1,
                 @"custom chip container restores cleanly");

        // View reuse: a marked chip relabelled to something else must be restored on the next pass.
        UIView *reuseTree = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 60)];
        UIButton *reuseChip = [UIButton buttonWithType:UIButtonTypeSystem];
        [reuseChip setTitle:@"Switch to video" forState:UIControlStateNormal];
        reuseChip.frame = CGRectMake(10, 10, 180, 36);
        [reuseTree addSubview:reuseChip];
        SGApplyHideSwitchToVideo(reuseTree, YES);
        sg_check(reuseChip.alpha == 0, @"reusable chip hidden before relabel");
        [reuseChip setTitle:@"Share" forState:UIControlStateNormal];
        sg_check(SGApplyHideSwitchToVideo(reuseTree, YES) == YES, @"relabelled chip is restored instead of staying marked");
        sg_check(reuseChip.alpha == 1 && reuseChip.userInteractionEnabled && !reuseChip.accessibilityElementsHidden,
                 @"reused chip returns to its original visible state");

        // A broad container that mirrors the chip label must not hide its sibling controls.
        UIView *broadGroup = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 60)];
        UIButton *groupVideo = [UIButton buttonWithType:UIButtonTypeSystem];
        [groupVideo setTitle:@"Switch to video" forState:UIControlStateNormal];
        groupVideo.frame = CGRectMake(8, 8, 170, 36);
        UIButton *groupShare = [UIButton buttonWithType:UIButtonTypeSystem];
        [groupShare setTitle:@"Share" forState:UIControlStateNormal];
        groupShare.frame = CGRectMake(220, 8, 90, 36);
        [broadGroup addSubview:groupVideo];
        [broadGroup addSubview:groupShare];
        broadGroup.accessibilityLabel = @"Switch to video";
        sg_check(SGApplyHideSwitchToVideo(broadGroup, YES) == YES && groupVideo.alpha == 0,
                 @"chip inside broad labelled container is found");
        sg_check(groupShare.alpha == 1 && broadGroup.alpha == 1,
                 @"broad container accessibility label does not hide sibling controls");
        SGApplyHideSwitchToVideo(broadGroup, NO);

        // Genius search and embed reply parsing.
        id geniusSearch = @{@"response": @{@"sections": @[@{@"hits": @[
            @{@"result": @{@"id": @111, @"title": @"Other Song", @"primary_artist": @{@"name": @"Other"}}},
            @{@"result": @{@"id": @222, @"title": @"夜に駆ける", @"primary_artist": @{@"name": @"YOASOBI"}}},
        ]}]}};
        sg_check([SGGeniusSongID(geniusSearch, @"夜に駆ける", @"YOASOBI") isEqualToString:@"222"], @"Genius search picks matching song id");
        sg_check(SGGeniusSongID(geniusSearch, @"Unknown", @"Nobody") == nil, @"Genius search rejects non-matching song");
        NSString *embedHTML = @"<div class=\"rg_embed_body\">[Verse 1]<br>Hello &amp; goodbye<br><br>Second line &#x27;quoted&#x27;</div><div class=\"rg_embed_footer\"></div>";
        NSData *arrayJSONData = [NSJSONSerialization dataWithJSONObject:@[embedHTML] options:0 error:nil];
        NSString *arrayJSON = [[NSString alloc] initWithData:arrayJSONData encoding:NSUTF8StringEncoding];
        NSString *embedJSON = [arrayJSON substringWithRange:NSMakeRange(1, arrayJSON.length - 2)];
        NSMutableString *jsEscaped = [embedJSON mutableCopy];
        [jsEscaped replaceOccurrencesOfString:@"\\" withString:@"\\\\" options:0 range:NSMakeRange(0, jsEscaped.length)];
        [jsEscaped replaceOccurrencesOfString:@"'" withString:@"\\'" options:0 range:NSMakeRange(0, jsEscaped.length)];
        NSString *embedScript = [NSString stringWithFormat:@"window.__embed = JSON.parse('%@');", jsEscaped];
        NSArray<NSString *> *geniusRows = SGGeniusEmbedRows(embedScript);
        sg_check(geniusRows.count == 3, @"Genius embed yields lyric rows with the stanza gap");
        sg_check(geniusRows.count == 3 && [geniusRows[0] isEqualToString:@"Hello & goodbye"] &&
                 [geniusRows[1] isEqualToString:@""] &&
                 [geniusRows[2] isEqualToString:@"Second line 'quoted'"],
                 @"Genius embed strips tags, section labels and decodes entities");
        sg_check(SGGeniusEmbedRows(@"no embed here") == nil, @"Genius embed rejects script without JSON.parse");
        NSString *challengePage = @"<!DOCTYPE html><html><head><title>Just a moment...</title></head><body><div id=\"challenge-running\"></div><script>window._cf_chl_opt = {};</script></body></html>";
        sg_check(SGGeniusChallengePage(challengePage) == YES, @"Genius challenge page with Just a moment and cf markers is detected");
        sg_check(SGGeniusChallengePage(@"<html><body><div id=\"cf-browser-verification\">Checking your browser</div></body></html>") == YES,
                 @"Genius challenge page with cf-browser-verification is detected");
        sg_check(SGGeniusChallengePage(@"Attention Required! | Cloudflare") == YES, @"Genius Cloudflare attention page is detected");
        sg_check(SGGeniusChallengePage(embedScript) == NO, @"Genius lyric embed script is not mistaken for a challenge page");
        sg_check(SGGeniusChallengePage(@"<div class=\"rg_embed_body\">Just a moment...</div>") == NO,
                 @"Genius lyric text that reads Just a moment is not mistaken for a challenge page");
        sg_check(SGGeniusEmbedRows(challengePage) == nil, @"Genius embed parser rejects a Cloudflare challenge page");
        sg_check(SGGeniusChallengePage(@"{\"response\":{}}") == NO, @"Genius JSON search reply is not mistaken for a challenge page");

        // PetitLyrics XML search and timing-sheet parsing.
        NSString *petitXML = @"<response><status>00000000</status><songs><song><title>夜に駆ける</title><artist>YOASOBI</artist><duration>261000</duration><lyricsId>123</lyricsId><availableLyricsType>2</availableLyricsType><isOfficial>1</isOfficial></song></songs></response>";
        NSArray<NSDictionary<NSString *, NSString *> *> *petitSongs = SGPetitLyricsSongs([petitXML dataUsingEncoding:NSUTF8StringEncoding]);
        sg_check(petitSongs.count == 1 && [petitSongs[0][@"title"] isEqualToString:@"夜に駆ける"] &&
                 [petitSongs[0][@"lyricsId"] isEqualToString:@"123"] &&
                 [petitSongs[0][@"availableLyricsType"] isEqualToString:@"2"],
                 @"PetitLyrics XML yields song fields");
        sg_check(SGPetitLyricsSongs([[NSString stringWithFormat:@"<!DOCTYPE x><response><status>00000000</status></response>"] dataUsingEncoding:NSUTF8StringEncoding]) == nil,
                 @"PetitLyrics XML rejects DOCTYPE");
        sg_check(SGPetitLyricsSongs([@"<response><status>00000001</status></response>" dataUsingEncoding:NSUTF8StringEncoding]) == nil,
                 @"PetitLyrics XML rejects non-success status");
        uint16_t ident = 0x1234;
        uint16_t ticks0[2] = {100, 300};
        NSMutableData *sheet = [NSMutableData dataWithLength:0xCC + 4];
        uint8_t *sb = sheet.mutableBytes;
        memcpy(sb, "MHDROBJT", 8);
        memcpy(sb + 0x2C, "MLRCOBJT", 8);
        sb[0x1A] = ident & 0xFF; sb[0x1B] = ident >> 8;
        uint32_t count = 2;
        sb[0x38] = count & 0xFF; sb[0x39] = (count >> 8) & 0xFF; sb[0x3A] = (count >> 16) & 0xFF; sb[0x3B] = count >> 24;
        for (NSUInteger i = 0; i < count; i++) {
            uint16_t value = ticks0[i] ^ ident;
            sb[0xCC + i * 2] = value & 0xFF; sb[0xCD + i * 2] = value >> 8;
        }
        NSArray<NSNumber *> *starts = SGPetitLyricsLineStarts(sheet);
        sg_check(starts.count == 2 && starts[0].integerValue == 1000 && starts[1].integerValue == 3000,
                 @"PetitLyrics timing sheet decodes line starts");
        sb[0] = 'X';
        sg_check(SGPetitLyricsLineStarts(sheet) == nil, @"PetitLyrics timing sheet rejects wrong signature");
        sb[0] = 'M';
        uint16_t wrapped0 = ticks0[0], wrapped1 = 2;
        uint16_t w0 = wrapped0 ^ ident, w1 = wrapped1 ^ ident;
        sb[0xCC] = w0 & 0xFF; sb[0xCD] = w0 >> 8; sb[0xCE] = w1 & 0xFF; sb[0xCF] = w1 >> 8;
        NSArray<NSNumber *> *wrapped = SGPetitLyricsLineStarts(sheet);
        sg_check(wrapped.count == 2 && wrapped[0].integerValue == 1000 && wrapped[1].integerValue == 655380,
                 @"PetitLyrics timing sheet handles 16-bit wrap");
        sg_check(SGPetitLyricsLineStarts([NSData data]) == nil, @"PetitLyrics timing sheet rejects short data");

        // Clean shared links: tracking parameters go, other data and other parameters stay.
        NSURL *trackedURL = [NSURL URLWithString:@"https://open.spotify.com/track/abc?si=one&utm_source=two&t=42&context=sp&nd=3&pt=4#frag"];
        NSURL *cleanedURL = SGCleanLinkURL(trackedURL);
        sg_check([cleanedURL.absoluteString isEqualToString:@"https://open.spotify.com/track/abc?t=42#frag"],
                 @"Clean Links removes tracking parameters in place and keeps t and fragment");
        NSURL *encodedURL = [NSURL URLWithString:@"https://open.spotify.com/playlist/a%20b?si=one&foo=bar%20baz&utm_medium=three"];
        sg_check([SGCleanLinkURL(encodedURL).absoluteString isEqualToString:@"https://open.spotify.com/playlist/a%20b?foo=bar%20baz"],
                 @"Clean Links keeps percent-encoding and parameter order");
        NSURL *allTracking = [NSURL URLWithString:@"https://open.spotify.com/track/abc?si=one&nd=two"];
        sg_check([SGCleanLinkURL(allTracking).absoluteString isEqualToString:@"https://open.spotify.com/track/abc"],
                 @"Clean Links drops the query when every parameter is tracking");
        NSURL *otherURL = [NSURL URLWithString:@"https://example.com/track?si=one"];
        sg_check(SGCleanLinkURL(otherURL) == otherURL, @"Clean Links leaves non-Spotify URLs alone");
        NSString *linkText = @"Listen https://open.spotify.com/track/abc?si=one&t=7 and https://example.com/a?si=two here";
        NSString *cleanedText = SGCleanLinksInText(linkText);
        sg_check([cleanedText isEqualToString:@"Listen https://open.spotify.com/track/abc?t=7 and https://example.com/a?si=two here"],
                 @"Clean Links cleans Spotify links inside shared text");
        NSDictionary *textItem = @{@"public.plain-text": @"https://open.spotify.com/track/abc?si=one", @"public.url": trackedURL};
        NSDictionary *cleanedItem = SGCleanLinkItem(textItem);
        sg_check([cleanedItem[@"public.plain-text"] isEqualToString:@"https://open.spotify.com/track/abc"] &&
                 [cleanedItem[@"public.url"] isEqual:cleanedURL], @"Clean Links cleans text and URL pasteboard item values");
        NSData *textData = [@"https://open.spotify.com/track/abc?si=one&utm_term=x" dataUsingEncoding:NSUTF8StringEncoding];
        NSData *cleanedData = SGCleanLinkData(textData, @"public.utf8-plain-text");
        NSString *decodedData = [[NSString alloc] initWithData:cleanedData encoding:NSUTF8StringEncoding];
        sg_check([decodedData isEqualToString:@"https://open.spotify.com/track/abc"],
                 @"Clean Links cleans UTF-8 pasteboard data");
        NSData *imageData = [NSData dataWithBytes:"\x89PNG" length:4];
        sg_check(SGCleanLinkData(imageData, @"public.png") == imageData, @"Clean Links leaves non-text pasteboard data alone");

        // Game Mode: request MixWithOthers and drop DuckOthers only while enabled.
        AVAudioSessionCategoryOptions gameOff = AVAudioSessionCategoryOptionDuckOthers | AVAudioSessionCategoryOptionAllowBluetooth;
        sg_check(SGGameModeAdjustedOptions(NO, gameOff) == gameOff, @"Game Mode off leaves audio-session options unchanged");
        AVAudioSessionCategoryOptions gameOn = SGGameModeAdjustedOptions(YES, gameOff);
        sg_check((gameOn & AVAudioSessionCategoryOptionMixWithOthers) != 0 &&
                 (gameOn & AVAudioSessionCategoryOptionDuckOthers) == 0 &&
                 (gameOn & AVAudioSessionCategoryOptionAllowBluetooth) != 0,
                 @"Game Mode on adds mixing, removes ducking and keeps other options");

        // QQ Music / KuGou matching helpers and YRC/KRC piece parsing.
        sg_check([SGLyricsMatchKey(@"Beyoncé — Halo! (Live)") isEqualToString:@"beyoncéhalolive"],
                 @"lyrics match key folds case and drops punctuation and spaces");
        sg_check([SGLyricsLeadArtist(@"Artist feat. Guest") isEqualToString:@"Artist"],
                 @"lyrics lead artist drops the featured credit");
        sg_check(SGLyricsSameArtist(@"Artist & Guest", @"Artist feat. Other"),
                 @"lyrics same-artist matches a credited name containing the lead artist");
        NSArray<SGKaraokeLine *> *yrcLines = SGLyricsPieceLines(@"[500,1500](500,500,0)To (1000,500,0)night\n", NO);
        sg_check(yrcLines.count == 1 && [SGKaraokeLineText(yrcLines[0]) isEqualToString:@"To night"] &&
                 yrcLines[0].start == 500 && yrcLines[0].end == 2000, @"YRC piece parser builds timed words");
        NSArray<SGKaraokeLine *> *krcLines = SGLyricsPieceLines(@"[1000,2000]<0,500,0>Hel<500,500,0>lo <1000,500,0>世界<1500,500,0>！\n", YES);
        sg_check(krcLines.count == 1 && [SGKaraokeLineText(krcLines[0]) isEqualToString:@"Hello 世界！"] &&
                 krcLines[0].start == 1000 && krcLines[0].end == 3000,
                 @"KRC piece parser offsets pieces by line start and keeps unspaced syllables separate");
        NSString *krcBody = @"[1000,1000]<0,500,0>Hi<500,500,0>!\n";
        uLongf bound = compressBound((uLong)krcBody.length);
        NSMutableData *zipped = [NSMutableData dataWithLength:bound];
        uLongf zippedLength = bound;
        const uint8_t kugouKey[16] = {64, 71, 97, 119, 94, 50, 116, 71, 81, 54, 49, 45, 206, 210, 110, 105};
        BOOL packedOK = compress2(zipped.mutableBytes, &zippedLength, (const Bytef *)krcBody.UTF8String, (uLong)krcBody.length, Z_BEST_COMPRESSION) == Z_OK;
        zipped.length = zippedLength;
        uint8_t *zipBytes = zipped.mutableBytes;
        for (NSUInteger i = 0; packedOK && i < zipped.length; i++) zipBytes[i] ^= kugouKey[i % sizeof kugouKey];
        NSMutableData *packed = [NSMutableData dataWithBytes:"krc1" length:4];
        [packed appendData:zipped];
        NSArray<SGKaraokeLine *> *kugouLines = packedOK ? SGKuGouLines([packed base64EncodedStringWithOptions:0]) : nil;
        sg_check(kugouLines.count == 1 && [SGKaraokeLineText(kugouLines[0]) isEqualToString:@"Hi!"],
                 @"KuGou KRC unpacking reads a packed word-timed line");
        sg_check(SGKuGouLines(@"not-a-krc-payload") == nil, @"KuGou KRC unpacking rejects invalid payloads");

        NSLog(@"[harness] hook checks: %@ (%d checks, %d failures)", sg_failed == 0 ? @"PASS" : @"FAIL", sg_passed + sg_failed, sg_failed);
    }
}
