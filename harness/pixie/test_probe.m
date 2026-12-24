// A fake Pixie engine (SpotifyAudioProbe.dylib) for harness/pixie's Mac host test. It exports the
// SAP functions PixieDownloads.m looks up and lets the test choose how they answer: synchronous or
// background callbacks, duplicate progress/completion, missing answers, malformed metadata, and
// missing symbols (built with -DPIXIE_FAKE_PARTIAL for the second copy).
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

static NSLock *gLock;
static NSMutableArray<NSDictionary *> *gBanners;
static NSInteger gDownloaderCalls;
static NSString *gDownloaderURI, *gDownloaderTitle;
static NSInteger gDownloadBehavior;
static NSInteger gStateCode, gStateCalls, gStateAnswer, gStateBackground, gStateRequests;
static NSString *gStateURI;
static NSInteger gMetadataScenario, gMetadataRequests;
static NSString *gMetadataURI;
static NSInteger gArtistCalls;
static NSString *gArtistURI, *gArtistName;
static NSInteger gArtistMain;
static NSInteger gRewriteCalls;

static void resetLocked(void) {
    if (!gLock) gLock = [NSLock new];
    gBanners = [NSMutableArray array];
    gDownloaderCalls = 0;
    gDownloaderURI = nil;
    gDownloaderTitle = nil;
    gDownloadBehavior = 0;
    gStateCode = -1;
    gStateCalls = 1;
    gStateAnswer = 0;
    gStateBackground = 0;
    gStateRequests = 0;
    gStateURI = nil;
    gMetadataScenario = 0;
    gMetadataRequests = 0;
    gMetadataURI = nil;
    gArtistCalls = 0;
    gArtistURI = nil;
    gArtistName = nil;
    gArtistMain = 0;
    gRewriteCalls = 0;
}

static NSInteger lockedInteger(NSInteger *value) {
    [gLock lock];
    if (!gLock) resetLocked();
    NSInteger copy = *value;
    [gLock unlock];
    return copy;
}

static void noteStateRequest(NSString *uri) {
    [gLock lock];
    if (!gLock) resetLocked();
    gStateRequests++;
    gStateURI = [uri copy];
    [gLock unlock];
}

#pragma mark - Test controls

void TestProbeReset(void) {
    if (!gLock) { gLock = [NSLock new]; }
    [gLock lock];
    resetLocked();
    [gLock unlock];
}

void TestProbeSetDownloadBehavior(NSInteger behavior) {
    [gLock lock];
    if (!gLock) resetLocked();
    gDownloadBehavior = behavior;
    [gLock unlock];
}

NSInteger TestProbeDownloaderCalls(void) { return lockedInteger(&gDownloaderCalls); }

NSString *TestProbeDownloaderURI(void) {
    [gLock lock]; NSString *value = [gDownloaderURI copy]; [gLock unlock]; return value;
}

NSString *TestProbeDownloaderTitle(void) {
    [gLock lock]; NSString *value = [gDownloaderTitle copy]; [gLock unlock]; return value;
}

NSInteger TestProbeBannerCount(void) {
    [gLock lock]; NSInteger count = (NSInteger)gBanners.count; [gLock unlock]; return count;
}

NSString *TestProbeBannerText(NSInteger index) {
    [gLock lock];
    NSString *text = index >= 0 && index < (NSInteger)gBanners.count ? [gBanners[index][@"text"] copy] : nil;
    [gLock unlock];
    return text;
}

BOOL TestProbeBannerFailure(NSInteger index) {
    [gLock lock];
    BOOL failure = index >= 0 && index < (NSInteger)gBanners.count && [gBanners[index][@"failure"] boolValue];
    [gLock unlock];
    return failure;
}

BOOL TestProbeBannerWasMain(NSInteger index) {
    [gLock lock];
    BOOL main = index >= 0 && index < (NSInteger)gBanners.count && [gBanners[index][@"main"] boolValue];
    [gLock unlock];
    return main;
}

void TestProbeSetStateScenario(NSInteger code, NSInteger calls, BOOL background, BOOL answer) {
    [gLock lock];
    if (!gLock) resetLocked();
    gStateCode = code;
    gStateCalls = calls;
    gStateBackground = background;
    gStateAnswer = answer;
    [gLock unlock];
}

NSInteger TestProbeStateRequests(void) { return lockedInteger(&gStateRequests); }

NSString *TestProbeStateURI(void) {
    [gLock lock]; NSString *value = [gStateURI copy]; [gLock unlock]; return value;
}

void TestProbeSetMetadataScenario(NSInteger scenario) {
    [gLock lock];
    if (!gLock) resetLocked();
    gMetadataScenario = scenario;
    [gLock unlock];
}

NSInteger TestProbeMetadataRequests(void) { return lockedInteger(&gMetadataRequests); }

NSString *TestProbeMetadataURI(void) {
    [gLock lock]; NSString *value = [gMetadataURI copy]; [gLock unlock]; return value;
}

NSInteger TestProbeArtistCalls(void) { return lockedInteger(&gArtistCalls); }

NSString *TestProbeArtistURI(void) {
    [gLock lock]; NSString *value = [gArtistURI copy]; [gLock unlock]; return value;
}

NSString *TestProbeArtistName(void) {
    [gLock lock]; NSString *value = [gArtistName copy]; [gLock unlock]; return value;
}

BOOL TestProbeArtistWasMain(void) { return lockedInteger(&gArtistMain) != 0; }

NSInteger TestProbeRewriteCalls(void) { return lockedInteger(&gRewriteCalls); }

#pragma mark - The engine exports

void SAPShowBanner(NSString *text, BOOL failure) {
    [gLock lock];
    if (!gLock) resetLocked();
    [gBanners addObject:@{@"text": text ?: @"", @"failure": @(failure), @"main": @(NSThread.isMainThread)}];
    [gLock unlock];
}

void SAPDownloadTrackReporting(NSString *trackURI, NSString *title, void (^progress)(NSString *), void (^done)(NSString *, BOOL)) {
    NSInteger behavior;
    [gLock lock];
    if (!gLock) resetLocked();
    gDownloaderCalls++;
    gDownloaderURI = [trackURI copy];
    gDownloaderTitle = [title copy];
    behavior = gDownloadBehavior;
    [gLock unlock];
    void (^emit)(void) = ^{
        if (progress) { progress(@"Progress 1"); progress(@"Progress 2"); }
        if (done) { done(@"Finished", NO); done(@"Second finish", YES); }
    };
    if (behavior == 1) dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), emit);
    else if (behavior == 0) emit();
}

#ifndef PIXIE_FAKE_PARTIAL

void SAPShowArtistDownloads(NSString *artistURI, NSString *artistName, UIViewController *presenter) {
    [gLock lock];
    if (!gLock) resetLocked();
    gArtistCalls++;
    gArtistURI = [artistURI copy];
    gArtistName = [artistName copy];
    gArtistMain = NSThread.isMainThread;
    [gLock unlock];
}

void SAPReadTrackOfflineState(NSString *trackURI, void (^completion)(NSInteger state)) {
    noteStateRequest(trackURI);
    [gLock lock];
    if (!gLock) resetLocked();
    NSInteger code = gStateCode, calls = gStateCalls;
    BOOL answer = gStateAnswer != 0, background = gStateBackground != 0;
    [gLock unlock];
    if (!answer) return;
    void (^emit)(void) = ^{
        for (NSInteger i = 0; i < calls; i++) if (completion) completion(code);
    };
    if (background) dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), emit);
    else dispatch_async(dispatch_get_main_queue(), emit);
}

void SAPFetchOfflineLyricsMetadata(NSString *trackURI, void (^completion)(NSDictionary *metadata)) {
    NSInteger scenario;
    [gLock lock];
    if (!gLock) resetLocked();
    gMetadataRequests++;
    gMetadataURI = [trackURI copy];
    scenario = gMetadataScenario;
    [gLock unlock];
    if (scenario == 0) {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            NSDictionary *metadata = @{@"uri": trackURI ?: @"", @"name": @"Song", @"artist_name": @"Artist"};
            if (completion) { completion(metadata); completion(metadata); }
        });
    } else if (scenario == 1) {
        dispatch_async(dispatch_get_main_queue(), ^{
            id malformed = @"not a dictionary";
            if (completion) completion(malformed);
        });
    } else if (scenario == 2) {
        // Never answer: the host timeout has to release the caller.
    } else if (scenario == 3) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (completion) completion(nil); });
    } else if (scenario == 4) {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_DEFAULT, 0), ^{
            if (completion) completion(@{@"unavailable": @YES});
        });
    }
}

NSData *SAPRewriteOfflineAccountAttributes(NSData *body) {
    [gLock lock];
    if (!gLock) resetLocked();
    gRewriteCalls++;
    [gLock unlock];
    return [@"rewritten" dataUsingEncoding:NSUTF8StringEncoding];
}

BOOL SAPOfflineBackupPatched(void) { return YES; }
BOOL SAPOfflineLyricsPatched(void) { return YES; }

UIViewController *SAPCreateDownloadsSettings(void) {
    Class cls = NSClassFromString(@"UIViewController");
    return cls ? (UIViewController *)[[cls alloc] init] : nil;
}

#endif
