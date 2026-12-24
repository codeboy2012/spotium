// Host test for Pixie's Foundation/ObjC host glue: PixieCore rules, the image-scoped entry points in
// PixieDownloads.m (with a fake SpotifyAudioProbe.dylib linked in, partial or absent), the flag
// forcers registered at load, and the offline-backup remote-config rewrite. Run by test_pixie.py;
// arg 1 is "full", "partial" or "none". No device, Spotify or network is involved.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import "Shared/Pixie/PixieDownloads.h"
#import "Shared/Pixie/PixieNetwork.h"
#import "Shared/Lyrics/Protobuf.h"
#import "Core/SGCore.h"

@implementation UIViewController
@end

NSInteger TestFlagForcerCount(void);
id TestFlagForcedValue(NSString *key);

static int gChecks, gFailures;

#define CHECK(cond, ...) do { \
    gChecks++; \
    if (cond) printf("ok    "); else { printf("FAIL  "); gFailures++; } \
    printf(__VA_ARGS__); printf("\n"); \
} while (0)

static void spin(NSTimeInterval seconds) {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:seconds];
    while (until.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
    }
}

static BOOL waitUntil(BOOL (^ready)(void), NSTimeInterval limit) {
    NSDate *until = [NSDate dateWithTimeIntervalSinceNow:limit];
    while (!ready() && until.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
    }
    return ready();
}

static NSString *const kTrack = @"spotify:track:0123456789abcdefghijkl";
static NSString *const kArtist = @"spotify:artist:ABCDEFGHIJKLMNOPQRSTUV";

#pragma mark - Fake probe controls (resolved with dlsym so the no-probe binary links too)

typedef void (*ResetFn)(void);
typedef void (*SetIntegerFn)(NSInteger);
typedef NSInteger (*CountFn)(void);
typedef NSString *(*TextFn)(NSInteger);
typedef BOOL (*BoolIndexFn)(NSInteger);
typedef NSString *(*StringFn)(void);
typedef BOOL (*BoolFn)(void);
typedef void (*SetStateFn)(NSInteger, NSInteger, BOOL, BOOL);
typedef NSInteger (*IntegerFn)(void);

static ResetFn probeReset;
static SetIntegerFn probeSetDownload, probeSetMetadata;
static SetStateFn probeSetState;
static CountFn probeBannerCount, probeDownloaderCalls, probeStateRequests, probeMetadataRequests, probeArtistCalls, probeRewriteCalls;
static TextFn probeBannerText;
static BoolIndexFn probeBannerFailure, probeBannerWasMain;
static StringFn probeDownloaderURI, probeDownloaderTitle, probeStateURI, probeMetadataURI, probeArtistURI, probeArtistName;
static BoolFn probeArtistWasMain;

static void loadProbeControls(void) {
    probeReset = (ResetFn)dlsym(RTLD_DEFAULT, "TestProbeReset");
    probeSetDownload = (SetIntegerFn)dlsym(RTLD_DEFAULT, "TestProbeSetDownloadBehavior");
    probeSetMetadata = (SetIntegerFn)dlsym(RTLD_DEFAULT, "TestProbeSetMetadataScenario");
    probeSetState = (SetStateFn)dlsym(RTLD_DEFAULT, "TestProbeSetStateScenario");
    probeBannerCount = (CountFn)dlsym(RTLD_DEFAULT, "TestProbeBannerCount");
    probeDownloaderCalls = (CountFn)dlsym(RTLD_DEFAULT, "TestProbeDownloaderCalls");
    probeStateRequests = (CountFn)dlsym(RTLD_DEFAULT, "TestProbeStateRequests");
    probeMetadataRequests = (CountFn)dlsym(RTLD_DEFAULT, "TestProbeMetadataRequests");
    probeArtistCalls = (CountFn)dlsym(RTLD_DEFAULT, "TestProbeArtistCalls");
    probeRewriteCalls = (CountFn)dlsym(RTLD_DEFAULT, "TestProbeRewriteCalls");
    probeBannerText = (TextFn)dlsym(RTLD_DEFAULT, "TestProbeBannerText");
    probeBannerFailure = (BoolIndexFn)dlsym(RTLD_DEFAULT, "TestProbeBannerFailure");
    probeBannerWasMain = (BoolIndexFn)dlsym(RTLD_DEFAULT, "TestProbeBannerWasMain");
    probeDownloaderURI = (StringFn)dlsym(RTLD_DEFAULT, "TestProbeDownloaderURI");
    probeDownloaderTitle = (StringFn)dlsym(RTLD_DEFAULT, "TestProbeDownloaderTitle");
    probeStateURI = (StringFn)dlsym(RTLD_DEFAULT, "TestProbeStateURI");
    probeMetadataURI = (StringFn)dlsym(RTLD_DEFAULT, "TestProbeMetadataURI");
    probeArtistURI = (StringFn)dlsym(RTLD_DEFAULT, "TestProbeArtistURI");
    probeArtistName = (StringFn)dlsym(RTLD_DEFAULT, "TestProbeArtistName");
    probeArtistWasMain = (BoolFn)dlsym(RTLD_DEFAULT, "TestProbeArtistWasMain");
}

#pragma mark - PixieCore rules

static void checkCoreRules(void) {
    CHECK(SGPixieIsTrackURI(kTrack), "valid spotify:track URI accepted");
    CHECK(SGPixieIsTrackURI([NSURL URLWithString:kTrack]), "track URI as NSURL accepted");
    CHECK([SGPixieTrackIDFromURI(kTrack) isEqualToString:@"0123456789abcdefghijkl"], "track id extracted");
    CHECK(!SGPixieIsTrackURI(@"spotify:track:"), "bare track prefix rejected");
    CHECK(!SGPixieIsTrackURI(@"spotify:track:short"), "short track id rejected");
    CHECK(!SGPixieIsTrackURI(@"spotify:track:0123456789abcdefghijklm"), "23-char track id rejected");
    CHECK(!SGPixieIsTrackURI(@"spotify:track:0123456789abcdefghijk_"), "invalid track id character rejected");
    CHECK(!SGPixieIsTrackURI(@"spotify:album:0123456789abcdefghijkl"), "album URI is not a track URI");
    CHECK(!SGPixieIsTrackURI(@"spotify:track:0123456789abcdefghijk "), "trailing space rejected");
    CHECK(!SGPixieIsTrackURI(nil) && !SGPixieIsTrackURI(@123), "nil and non-string track URIs rejected");
    CHECK(SGPixieIsArtistURI(kArtist), "valid spotify:artist URI accepted");
    CHECK(SGPixieIsArtistURI([NSURL URLWithString:kArtist]), "artist URI as NSURL accepted");
    CHECK(!SGPixieIsArtistURI(@"spotify:artist:short"), "short artist id rejected");
    CHECK(!SGPixieIsArtistURI(@"spotify:track:0123456789abcdefghijkl"), "track URI is not an artist URI");
    CHECK([SGPixieArtistURIString(kArtist) isEqualToString:kArtist], "artist URI string canonical");
    CHECK(SGPixieArtistURIString(@"spotify:artist:bad") == nil, "malformed artist URI gives nil");

    CHECK(SGPixieTrackStateForCode(-1) == SGPixieTrackUnknown, "state -1 unknown");
    CHECK(SGPixieTrackStateForCode(0) == SGPixieTrackNotDownloaded, "state 0 not downloaded");
    CHECK(SGPixieTrackStateForCode(1) == SGPixieTrackNotDownloaded, "state 1 error -> not downloaded");
    CHECK(SGPixieTrackStateForCode(2) == SGPixieTrackNotDownloaded, "state 2 expired -> not downloaded");
    CHECK(SGPixieTrackStateForCode(3) == SGPixieTrackDownloaded, "state 3 downloaded");
    CHECK(SGPixieTrackStateForCode(4) == SGPixieTrackDownloading, "state 4 awaiting redownload -> downloading");
    CHECK(SGPixieTrackStateForCode(5) == SGPixieTrackDownloading, "state 5 downloading");
    CHECK(SGPixieTrackStateForCode(6) == SGPixieTrackDownloading, "state 6 waiting");
    CHECK(SGPixieTrackStateForCode(7) == SGPixieTrackDownloading, "state 7 device limit -> downloading");
    CHECK(SGPixieTrackStateForCode(8) == SGPixieTrackUnknown, "state 8 unexpected -> unknown");
    CHECK(SGPixieTrackStateForCode(NSIntegerMax) == SGPixieTrackUnknown, "huge state code -> unknown");

    CHECK(SGPixieClampTimeout(0, 30) == 0, "timeout 0 stays 0");
    CHECK(SGPixieClampTimeout(-1, 30) == 0, "negative timeout is 0");
    CHECK(SGPixieClampTimeout(NAN, 30) == 0, "NaN timeout is 0");
    CHECK(SGPixieClampTimeout(INFINITY, 30) == 30, "infinite timeout clamps to maximum");
    CHECK(SGPixieClampTimeout(1, 30) == 1, "timeout within range kept");
    CHECK(SGPixieClampTimeout(30, 30) == 30, "timeout at maximum kept");
    CHECK(SGPixieClampTimeout(31, 30) == 30, "timeout above maximum clamps");
    CHECK(SGPixieClampTimeout(0.5, 30) == 0.5, "fractional timeout kept");

    SGPixieOnce *once = [SGPixieOnce new];
    CHECK([once claim], "first claim wins");
    CHECK(![once claim] && ![once claim], "later claims lose");
    SGPixieOnce *gate = [SGPixieOnce new];
    NSLock *winsLock = [NSLock new];
    __block NSUInteger wins = 0;
    dispatch_group_t group = dispatch_group_create();
    dispatch_queue_t queue = dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0);
    for (int thread = 0; thread < 8; thread++) {
        dispatch_group_async(group, queue, ^{
            for (int i = 0; i < 500; i++) if ([gate claim]) { [winsLock lock]; wins++; [winsLock unlock]; }
        });
    }
    dispatch_group_wait(group, DISPATCH_TIME_FOREVER);
    CHECK(wins == 1, "concurrent claims let exactly one caller through");
}

#pragma mark - Offline-backup remote-config rewrite

static NSData *boolValueBytes(BOOL on) {
    return on ? SGPBSerialize(@[SGPBVarint(1, 1)]) : [NSData data];
}

static NSData *assignedValue(NSString *scope, NSString *name, BOOL value) {
    NSData *identifier = SGPBSerialize(@[SGPBString(1, scope), SGPBString(2, name)]);
    return SGPBSerialize(@[SGPBBytes(1, identifier), SGPBBytes(3, boolValueBytes(value))]);
}

static BOOL assignedIs(NSData *assigned, NSString *scope, NSString *name, BOOL *value) {
    NSArray<SGPBField *> *fields = SGPBParse(assigned);
    SGPBField *identifier = SGPBFirst(fields, 1);
    NSArray<SGPBField *> *parts = identifier && identifier.wire == 2 ? SGPBParse(identifier.payload) : nil;
    if (![SGPBText(SGPBFirst(parts, 1)) isEqualToString:scope] || ![SGPBText(SGPBFirst(parts, 2)) isEqualToString:name]) return NO;
    SGPBField *boolean = SGPBFirst(fields, 3);
    if (value) *value = boolean && boolean.wire == 2 && [boolean.payload isEqualToData:boolValueBytes(YES)];
    return YES;
}

static void checkOfflineBackupRewrite(void) {
    CHECK(SGPixieForceOfflineBackup(nil) == nil, "rewrite: nil body -> nil");
    CHECK(SGPixieForceOfflineBackup([NSData data]) == nil, "rewrite: empty body -> nil");
    uint8_t garbage[] = {0xff, 0xff, 0xff};
    CHECK(SGPixieForceOfflineBackup([NSData dataWithBytes:garbage length:sizeof(garbage)]) == nil, "rewrite: malformed body -> nil");
    CHECK(SGPixieForceOfflineBackup(SGPBSerialize(@[SGPBVarint(2, 1)])) == nil, "rewrite: missing field 1 -> nil");

    // Existing false entry plus an unrelated assigned value and another configuration field.
    NSData *assignedFalse = SGPBSerialize(@[SGPBBytes(1, SGPBSerialize(@[SGPBString(1, @"core-offline"), SGPBString(2, @"offline_playable_cache")])),
                                             SGPBBytes(3, [NSData data])]);
    NSData *other = assignedValue(@"other", @"flag", YES);
    NSData *config = SGPBSerialize(@[SGPBBytes(3, assignedFalse), SGPBBytes(3, other), SGPBString(7, @"keep")]);
    NSData *body = SGPBSerialize(@[SGPBBytes(1, config), SGPBVarint(2, 42)]);
    NSData *out = SGPixieForceOfflineBackup(body);
    NSArray<SGPBField *> *top = out ? SGPBParse(out) : nil;
    CHECK(top.count == 2, "rewrite: top-level fields preserved");
    CHECK(SGPBFirst(top, 2) && SGPBFirst(top, 2).varint == 42, "rewrite: other top-level field kept");
    NSArray<SGPBField *> *configOut = top.count ? SGPBParse(SGPBFirst(top, 1).payload) : nil;
    CHECK(configOut.count == 3, "rewrite: configuration keeps its three fields");
    BOOL targetSeen = NO, otherSeen = NO, keepSeen = NO;
    for (SGPBField *field in configOut) {
        if (field.number == 3 && field.wire == 2) {
            BOOL on = NO;
            if (assignedIs(field.payload, @"core-offline", @"offline_playable_cache", &on)) {
                targetSeen = YES;
                CHECK(on, "rewrite: target value forced true");
                CHECK(SGPBParse(field.payload).count == 2, "rewrite: target keeps identifier and one value");
            } else if (assignedIs(field.payload, @"other", @"flag", &on)) {
                otherSeen = YES;
                CHECK(on, "rewrite: unrelated assigned value kept");
            }
        } else if (field.number == 7 && [SGPBText(field) isEqualToString:@"keep"]) {
            keepSeen = YES;
        }
    }
    CHECK(targetSeen && otherSeen && keepSeen, "rewrite: existing entry replaced in place, others kept");

    // No entry yet: one is added without touching the rest.
    NSData *emptyConfig = SGPBSerialize(@[SGPBString(7, @"keep")]);
    NSData *added = SGPixieForceOfflineBackup(SGPBSerialize(@[SGPBBytes(1, emptyConfig)]));
    NSArray<SGPBField *> *addedTop = added ? SGPBParse(added) : nil;
    NSArray<SGPBField *> *addedConfig = addedTop.count ? SGPBParse(SGPBFirst(addedTop, 1).payload) : nil;
    CHECK(addedConfig.count == 2, "rewrite: missing entry added");
    BOOL addedTarget = NO;
    for (SGPBField *field in addedConfig) {
        if (field.number == 3 && field.wire == 2) {
            BOOL on = NO;
            if (assignedIs(field.payload, @"core-offline", @"offline_playable_cache", &on)) {
                addedTarget = YES;
                CHECK(on, "rewrite: added entry is true");
            }
        }
    }
    CHECK(addedTarget, "rewrite: added entry names core-offline.offline_playable_cache");

    // A value that carries an old int/string alongside the bool: only the value fields are replaced.
    NSData *richValue = SGPBSerialize(@[SGPBBytes(1, SGPBSerialize(@[SGPBString(1, @"core-offline"), SGPBString(2, @"offline_playable_cache")])),
                                         SGPBBytes(3, [NSData data]), SGPBVarint(4, 9), SGPBString(5, @"old")]);
    NSData *richConfig = SGPBSerialize(@[SGPBBytes(3, richValue)]);
    NSData *richOut = SGPixieForceOfflineBackup(SGPBSerialize(@[SGPBBytes(1, richConfig)]));
    NSArray<SGPBField *> *richFields = richOut ? SGPBParse(SGPBFirst(SGPBParse(richOut), 1).payload) : nil;
    NSArray<SGPBField *> *richValueOut = richFields.count ? SGPBParse(SGPBFirst(richFields, 3).payload) : nil;
    CHECK(richValueOut.count == 2 && SGPBFirst(richValueOut, 4) == nil && SGPBFirst(richValueOut, 5) == nil,
          "rewrite: old int/string value fields removed with the bool");
}

#pragma mark - Engine entry points

static void checkNoEngine(void) {
    CHECK(!SGPixieLoaded(), "no engine: Loaded is false");
    CHECK(!SGPixieCanShowArtistDownloads(), "no engine: no artist picker");
    CHECK(!SGPixieCanDownloadTrack(kTrack), "no engine: cannot download a valid URI");
    CHECK(!SGPixieCanRewriteAttributes(), "no engine: cannot rewrite attributes");
    CHECK(!SGPixieOfflineBackupPatched() && !SGPixieOfflineLyricsPatched(), "no engine: offline patches false");
    CHECK(SGPixieCreateDownloadsSettings() == nil, "no engine: settings factory nil");
    CHECK(SGPixieRewriteAccountAttributes([@"x" dataUsingEncoding:NSUTF8StringEncoding]) == nil, "no engine: rewrite nil");
    SGPixieDownloadTrack(kTrack, @"Title");
    SGPixieShowArtistDownloads(kArtist, @"Artist", [UIViewController new]);

    __block NSUInteger calls = 0;
    __block SGPixieTrackState state = SGPixieTrackUnknown;
    __block BOOL onMain = NO;
    SGPixieReadTrackState(kTrack, 5, ^(SGPixieTrackState value) { calls++; state = value; onMain = NSThread.isMainThread; });
    CHECK(waitUntil(^BOOL{ return calls > 0; }, 1), "no engine: state read answers");
    spin(0.05);
    CHECK(calls == 1 && state == SGPixieTrackUnknown && onMain, "no engine: state Unknown once on main");

    __block NSUInteger metadataCalls = 0;
    __block BOOL metadataMain = NO;
    __block id metadataSeen = @"sentinel";
    SGPixieFetchOfflineLyricsMetadata(kTrack, ^(NSDictionary *metadata) {
        metadataCalls++; metadataSeen = metadata; metadataMain = NSThread.isMainThread;
    });
    CHECK(waitUntil(^BOOL{ return metadataCalls > 0; }, 1), "no engine: metadata answers");
    spin(0.05);
    CHECK(metadataCalls == 1 && metadataSeen == nil && metadataMain, "no engine: metadata nil once on main");
}

static void checkPartialEngine(void) {
    CHECK(SGPixieLoaded(), "partial engine: Loaded by its downloader");
    CHECK(!SGPixieCanShowArtistDownloads(), "partial engine: missing artist picker is false");
    CHECK(SGPixieCanDownloadTrack(kTrack), "partial engine: valid track URI offered");
    CHECK(!SGPixieCanDownloadTrack(@"spotify:track:short"), "partial engine: malformed track URI refused");
    CHECK(!SGPixieCanRewriteAttributes(), "partial engine: missing rewriter is false");
    CHECK(!SGPixieOfflineBackupPatched(), "partial engine: missing backup flag is false");
    CHECK(!SGPixieOfflineLyricsPatched(), "partial engine: missing lyrics flag is false");
    CHECK(SGPixieCreateDownloadsSettings() == nil, "partial engine: missing settings factory is nil");
    CHECK(SGPixieRewriteAccountAttributes([@"x" dataUsingEncoding:NSUTF8StringEncoding]) == nil, "partial engine: missing rewriter returns nil");

    probeReset();
    SGPixieShowArtistDownloads(kArtist, @"Artist", [UIViewController new]);
    spin(0.05);
    CHECK(probeArtistCalls() == 0, "partial engine: artist picker not called");

    __block NSUInteger calls = 0;
    __block SGPixieTrackState state = SGPixieTrackDownloaded;
    __block BOOL onMain = NO;
    SGPixieReadTrackState(kTrack, 0.2, ^(SGPixieTrackState value) { calls++; state = value; onMain = NSThread.isMainThread; });
    CHECK(waitUntil(^BOOL{ return calls > 0; }, 1), "partial engine: state read answers without a reader");
    spin(0.05);
    CHECK(calls == 1 && state == SGPixieTrackUnknown && onMain, "partial engine: missing reader -> Unknown once on main");

    __block NSUInteger metadataCalls = 0;
    __block BOOL metadataMain = NO;
    __block id metadataSeen = @"sentinel";
    SGPixieFetchOfflineLyricsMetadata(kTrack, ^(NSDictionary *metadata) {
        metadataCalls++; metadataSeen = metadata; metadataMain = NSThread.isMainThread;
    });
    CHECK(waitUntil(^BOOL{ return metadataCalls > 0; }, 1), "partial engine: metadata answers without a fetcher");
    spin(0.05);
    CHECK(metadataCalls == 1 && metadataSeen == nil && metadataMain, "partial engine: missing fetcher -> nil once on main");

    probeReset();
    probeSetDownload(0);
    SGPixieDownloadTrack(kTrack, @"Title");
    CHECK(probeDownloaderCalls() == 1, "partial engine: download starts through the downloader");
    CHECK(probeBannerCount() == 2, "partial engine: one progress and one completion banner");
}

static void checkStateRead(NSString *label, NSInteger code, NSInteger fakeCalls, BOOL background, BOOL answer,
                           SGPixieTrackState want) {
    probeReset();
    probeSetState(code, fakeCalls, background, answer);
    __block NSUInteger calls = 0;
    __block SGPixieTrackState state = SGPixieTrackDownloaded;
    __block BOOL onMain = NO;
    SGPixieReadTrackState(kTrack, answer ? 1 : 0.05, ^(SGPixieTrackState value) {
        calls++; state = value; onMain = NSThread.isMainThread;
    });
    BOOL answered = waitUntil(^BOOL{ return calls > 0; }, 2);
    spin(0.15);
    CHECK(answered && calls == 1 && state == want && onMain, "state read %s: got %ld once on main", label.UTF8String, (long)state);
}

static void checkFullEngine(void) {
    CHECK(SGPixieLoaded(), "full engine: Loaded");
    CHECK(SGPixieCanShowArtistDownloads(), "full engine: artist picker present");
    CHECK(SGPixieCanDownloadTrack(kTrack), "full engine: valid track URI offered");
    CHECK(!SGPixieCanDownloadTrack(@"spotify:track:short"), "full engine: malformed track URI refused");
    CHECK(SGPixieCanRewriteAttributes(), "full engine: rewriter present");
    CHECK(SGPixieOfflineBackupPatched(), "full engine: backup patch reported");
    CHECK(SGPixieOfflineLyricsPatched(), "full engine: lyrics patch reported");

    UIViewController *settings = SGPixieCreateDownloadsSettings();
    CHECK(settings != nil && [settings isKindOfClass:UIViewController.class], "full engine: settings controller on main");
    __block UIViewController *offMain = (UIViewController *)@"sentinel";
    dispatch_semaphore_t gate = dispatch_semaphore_create(0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        offMain = SGPixieCreateDownloadsSettings();
        dispatch_semaphore_signal(gate);
    });
    dispatch_semaphore_wait(gate, DISPATCH_TIME_FOREVER);
    CHECK(offMain == nil, "full engine: settings controller refused off the main thread");

    CHECK(SGPixieRewriteAccountAttributes([NSData data]) == nil, "full engine: empty attributes body returns nil");
    NSData *rewritten = SGPixieRewriteAccountAttributes([@"body" dataUsingEncoding:NSUTF8StringEncoding]);
    CHECK([rewritten isEqualToData:[@"rewritten" dataUsingEncoding:NSUTF8StringEncoding]], "full engine: attributes body handed to rewriter");

    // Download: background duplicate progress and completion show once each, on main.
    probeReset();
    probeSetDownload(1);
    SGPixieDownloadTrack(kTrack, @"Title");
    CHECK(waitUntil(^BOOL{ return probeBannerCount() >= 2; }, 2), "download: both banner lines shown");
    spin(0.15);
    CHECK(probeDownloaderCalls() == 1, "download: engine downloader called once");
    CHECK([probeDownloaderURI() isEqualToString:kTrack] && [probeDownloaderTitle() isEqualToString:@"Title"], "download: URI and title passed");
    CHECK(probeBannerCount() == 2, "download: duplicate progress/completion banners dropped");
    CHECK([probeBannerText(0) isEqualToString:@"Progress 1"] && !probeBannerFailure(0) && probeBannerWasMain(0),
          "download: first progress shown once on main");
    CHECK([probeBannerText(1) isEqualToString:@"Finished"] && !probeBannerFailure(1) && probeBannerWasMain(1),
          "download: first completion shown once on main");

    // Malformed URI never reaches the engine.
    probeReset();
    probeSetDownload(0);
    SGPixieDownloadTrack(@"spotify:track:", @"Title");
    spin(0.05);
    CHECK(probeDownloaderCalls() == 0 && probeBannerCount() == 0, "download: malformed URI rejected before engine");
    // Off-main call moves to main; a non-string title is blanked.
    __block NSUInteger downloadCalls = 0;
    probeSetDownload(0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        SGPixieDownloadTrack(kTrack, (NSString *)@123);
        dispatch_async(dispatch_get_main_queue(), ^{ downloadCalls++; });
    });
    CHECK(waitUntil(^BOOL{ return downloadCalls > 0; }, 2), "download: off-main call reaches main");
    spin(0.1);
    CHECK(probeDownloaderCalls() == 1 && [probeDownloaderTitle() isEqualToString:@""], "download: off-main call runs on main with a safe title");
    CHECK(probeBannerCount() == 2 && probeBannerWasMain(0) && probeBannerWasMain(1), "download: off-main banners shown on main");

    // State reads: every engine code, duplicates, background callbacks, timeout and bad URI.
    checkStateRead(@"downloaded", 3, 1, NO, YES, SGPixieTrackDownloaded);
    checkStateRead(@"downloading", 5, 1, NO, YES, SGPixieTrackDownloading);
    checkStateRead(@"awaiting redownload", 4, 1, NO, YES, SGPixieTrackDownloading);
    checkStateRead(@"not downloaded", 0, 1, NO, YES, SGPixieTrackNotDownloaded);
    checkStateRead(@"error", 1, 1, NO, YES, SGPixieTrackNotDownloaded);
    checkStateRead(@"expired", 2, 1, NO, YES, SGPixieTrackNotDownloaded);
    checkStateRead(@"unexpected code", 8, 1, NO, YES, SGPixieTrackUnknown);
    checkStateRead(@"unreadable", -1, 1, NO, YES, SGPixieTrackUnknown);
    checkStateRead(@"duplicate background answer", 3, 3, YES, YES, SGPixieTrackDownloaded);
    checkStateRead(@"no answer (timeout)", 3, 1, NO, NO, SGPixieTrackUnknown);

    probeReset();
    probeSetState(3, 1, NO, YES);
    __block NSUInteger invalidCalls = 0;
    __block SGPixieTrackState invalidState = SGPixieTrackDownloaded;
    SGPixieReadTrackState(@"spotify:track:bad", 1, ^(SGPixieTrackState value) { invalidCalls++; invalidState = value; });
    CHECK(waitUntil(^BOOL{ return invalidCalls > 0; }, 1), "state read: malformed URI answers");
    spin(0.05);
    CHECK(invalidCalls == 1 && invalidState == SGPixieTrackUnknown && probeStateRequests() == 0,
          "state read: malformed URI -> Unknown without asking engine");

    probeReset();
    probeSetState(3, 1, NO, YES);
    __block NSUInteger backgroundCalls = 0;
    __block SGPixieTrackState backgroundState = SGPixieTrackUnknown;
    __block BOOL backgroundMain = NO;
    __block NSUInteger dispatched = 0;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        SGPixieReadTrackState(kTrack, 1, ^(SGPixieTrackState value) {
            backgroundCalls++; backgroundState = value; backgroundMain = NSThread.isMainThread;
        });
        dispatch_async(dispatch_get_main_queue(), ^{ dispatched++; });
    });
    CHECK(waitUntil(^BOOL{ return backgroundCalls > 0; }, 2), "state read: off-main call answers");
    spin(0.1);
    CHECK(backgroundCalls == 1 && backgroundState == SGPixieTrackDownloaded && backgroundMain && dispatched == 1,
          "state read: off-main call answered once on main");

    // Metadata: dictionary from background once, malformed and nil values as nil, no request for bad URIs.
    probeReset();
    probeSetMetadata(0);
    __block NSUInteger metadataCalls = 0;
    __block NSDictionary *metadata = nil;
    __block BOOL metadataMain = NO;
    SGPixieFetchOfflineLyricsMetadata(kTrack, ^(NSDictionary *value) {
        metadataCalls++; metadata = value; metadataMain = NSThread.isMainThread;
    });
    CHECK(waitUntil(^BOOL{ return metadataCalls > 0; }, 2), "metadata: engine dictionary answers");
    spin(0.15);
    CHECK(metadataCalls == 1 && metadataMain && [metadata[@"name"] isEqualToString:@"Song"] && [metadata[@"artist_name"] isEqualToString:@"Artist"],
          "metadata: dictionary delivered once on main");
    CHECK(probeMetadataRequests() == 1 && [probeMetadataURI() isEqualToString:kTrack], "metadata: valid URI sent to engine");

    probeReset();
    probeSetMetadata(1);
    __block NSUInteger badCalls = 0;
    __block id badMetadata = @"sentinel";
    __block BOOL badMain = NO;
    SGPixieFetchOfflineLyricsMetadata(kTrack, ^(NSDictionary *value) {
        badCalls++; badMetadata = value; badMain = NSThread.isMainThread;
    });
    CHECK(waitUntil(^BOOL{ return badCalls > 0; }, 2), "metadata: malformed answer answers");
    spin(0.1);
    CHECK(badCalls == 1 && badMetadata == nil && badMain, "metadata: non-dictionary delivered as nil once on main");

    probeReset();
    probeSetMetadata(3);
    __block NSUInteger nilCalls = 0;
    __block BOOL nilMain = NO;
    __block id nilSeen = @"sentinel";
    SGPixieFetchOfflineLyricsMetadata(kTrack, ^(NSDictionary *value) { nilCalls++; nilSeen = value; nilMain = NSThread.isMainThread; });
    CHECK(waitUntil(^BOOL{ return nilCalls > 0; }, 2), "metadata: nil answer answers");
    spin(0.1);
    CHECK(nilCalls == 1 && nilSeen == nil && nilMain, "metadata: nil delivered once on main");

    probeReset();
    probeSetMetadata(0);
    SGPixieFetchOfflineLyricsMetadata(@"spotify:track:bad", ^(NSDictionary *value) {});
    spin(0.1);
    CHECK(probeMetadataRequests() == 0, "metadata: malformed URI never asks engine");
    SGPixieFetchOfflineLyricsMetadata(kTrack, nil);
    spin(0.1);
    CHECK(probeMetadataRequests() == 0, "metadata: nil completion ignored without asking the engine");

    // Artist picker: valid call, malformed/nil presenter ignored, non-string name blanked, off-main moves to main.
    probeReset();
    UIViewController *presenter = [UIViewController new];
    SGPixieShowArtistDownloads(kArtist, @"Artist Name", presenter);
    CHECK(probeArtistCalls() == 1 && [probeArtistURI() isEqualToString:kArtist] && [probeArtistName() isEqualToString:@"Artist Name"] && probeArtistWasMain(),
          "artist picker: valid call delivered on main");
    SGPixieShowArtistDownloads(@"spotify:artist:bad", @"Artist", presenter);
    SGPixieShowArtistDownloads(kArtist, @"Artist", nil);
    spin(0.05);
    CHECK(probeArtistCalls() == 1, "artist picker: malformed URI and nil presenter ignored");
    SGPixieShowArtistDownloads(kArtist, (NSString *)@123, presenter);
    CHECK(probeArtistCalls() == 2 && [probeArtistName() isEqualToString:@"Artist"] && probeArtistWasMain(),
          "artist picker: non-string name becomes Artist");
    probeReset();
    __block NSUInteger artistDone = 0;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
        SGPixieShowArtistDownloads(kArtist, @"Artist Name", presenter);
        dispatch_async(dispatch_get_main_queue(), ^{ artistDone++; });
    });
    CHECK(waitUntil(^BOOL{ return probeArtistCalls() > 0; }, 2), "artist picker: off-main call presented");
    spin(0.1);
    CHECK(probeArtistCalls() == 1 && probeArtistWasMain(), "artist picker: off-main call presented on main");
}

static void checkFlagForcers(NSString *mode) {
    BOOL full = [mode isEqualToString:@"full"];
    BOOL partial = [mode isEqualToString:@"partial"];
    if ([mode isEqualToString:@"none"]) {
        CHECK(TestFlagForcerCount() == 0, "flag forcers: none registered without the engine");
        return;
    }
    CHECK(TestFlagForcerCount() >= 1, "flag forcers: registered with the engine");
    CHECK([TestFlagForcedValue(@"ios-feature-remotedownloads-ui.enable_remote_downloads") boolValue], "flag forcers: remote downloads UI forced on");
    CHECK([TestFlagForcedValue(@"ios-feature-remotedownloads-offline2.enable_manager") boolValue], "flag forcers: offline2 manager forced on");
    CHECK([TestFlagForcedValue(@"ios-feature-remotedownloads-offline2.enable_all_devices") boolValue], "flag forcers: all devices forced on");
    id offline = TestFlagForcedValue(@"ios-feature-settings.enable_offline_listening_toggle");
    if (full) CHECK([offline boolValue], "flag forcers: offline listening toggle forced on when the build patched it");
    else if (partial) CHECK(offline == nil, "flag forcers: offline listening toggle untouched when the backup patch is absent");
    CHECK(TestFlagForcedValue(@"some.unrelated.flag") == nil, "flag forcers: unrelated flag untouched");
}

int main(int argc, char **argv) {
    @autoreleasepool {
        NSString *mode = argc > 1 ? @(argv[1]) : @"none";
        loadProbeControls();
        checkCoreRules();
        checkOfflineBackupRewrite();
        checkFlagForcers(mode);
        if ([mode isEqualToString:@"none"]) checkNoEngine();
        else if ([mode isEqualToString:@"partial"]) checkPartialEngine();
        else if ([mode isEqualToString:@"full"]) checkFullEngine();
        else { printf("FAIL  unknown mode %s\n", mode.UTF8String); gFailures++; }
        printf("Pixie host tests (%s): %d checks, %d failures\n", mode.UTF8String, gChecks, gFailures);
        return gFailures ? 1 : 0;
    }
}
