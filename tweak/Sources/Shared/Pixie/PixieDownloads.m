// Pixie's runtime functions, resolved from the loaded SpotifyAudioProbe.dylib. Adapted from
// Vitrine's Shared/Pixie/PixieDownloads.m (GPL-3.0; Pixie authors and Vitrine contributors; see
// vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md). Nothing here links against the engine at build time:
// the flags it forces and the actions it offers are looked up by symbol, and every entry point is
// inert when the IPA has no Pixie.
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <string.h>
#import "Core/SGCore.h"
#import "PixieDownloads.h"
#import "PixieCore.h"

// Every symbol is taken only from the mapped SpotifyAudioProbe.dylib image, never from an unrelated
// image that happens to export a symbol of the same name.
static void *probeSymbol(const char *name) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *path = _dyld_get_image_name(i);
        if (!path) continue;
        const char *slash = strrchr(path, '/');
        const char *base = slash ? slash + 1 : path;
        if (strcmp(base, "SpotifyAudioProbe.dylib") != 0) continue;
        void *handle = dlopen(path, RTLD_LAZY | RTLD_NOLOAD);
        if (!handle) continue;
        void *symbol = dlsym(handle, name);
        Dl_info info;
        BOOL own = symbol && dladdr(symbol, &info) && info.dli_fbase == _dyld_get_image_header(i);
        dlclose(handle);
        return own ? symbol : NULL;
    }
    return NULL;
}

void *SGPixieProbeSymbol(const char *name) {
    return name ? probeSymbol(name) : NULL;
}

typedef void (*SGPixieTrackDownloader)(NSString *, NSString *, void (^)(NSString *), void (^)(NSString *, BOOL));
typedef void (*SGPixieBanner)(NSString *, BOOL);
typedef void (*SGPixieStateReader)(NSString *, void (^)(NSInteger));
typedef void (*SGPixieArtistPicker)(NSString *, NSString *, UIViewController *);
typedef NSData *(*SGPixieAttributesRewriter)(NSData *);
typedef BOOL (*SGPixieBoolFunction)(void);
typedef UIViewController *(*SGPixieSettingsFactory)(void);
typedef void (*SGPixieMetadataFetcher)(NSString *, void (^)(NSDictionary *));

#define SG_PIXIE_LOOKUP(type, function, symbol) \
    static type function(void) { \
        static type found; \
        static dispatch_once_t once; \
        dispatch_once(&once, ^{ found = (type)probeSymbol(symbol); }); \
        return found; \
    }

SG_PIXIE_LOOKUP(SGPixieTrackDownloader, trackDownloader, "SAPDownloadTrackReporting")
SG_PIXIE_LOOKUP(SGPixieBanner, showBanner, "SAPShowBanner")
SG_PIXIE_LOOKUP(SGPixieStateReader, stateReader, "SAPReadTrackOfflineState")
SG_PIXIE_LOOKUP(SGPixieAttributesRewriter, attributesRewriter, "SAPRewriteOfflineAccountAttributes")
SG_PIXIE_LOOKUP(SGPixieBoolFunction, backupPatched, "SAPOfflineBackupPatched")
SG_PIXIE_LOOKUP(SGPixieSettingsFactory, settingsFactory, "SAPCreateDownloadsSettings")
SG_PIXIE_LOOKUP(SGPixieBoolFunction, lyricsPatched, "SAPOfflineLyricsPatched")
SG_PIXIE_LOOKUP(SGPixieMetadataFetcher, metadataFetcher, "SAPFetchOfflineLyricsMetadata")

static SGPixieArtistPicker artistPicker(void) {
    static SGPixieArtistPicker show;
    static dispatch_once_t once;
    // Without the downloader there is no Pixie: a second failed lookup would search every image again.
    dispatch_once(&once, ^{ if (trackDownloader()) show = (SGPixieArtistPicker)probeSymbol("SAPShowArtistDownloads"); });
    return show;
}

BOOL SGPixieLoaded(void) {
    return trackDownloader() != NULL;
}

BOOL SGPixieCanShowArtistDownloads(void) {
    return artistPicker() != NULL;
}

void SGPixieShowArtistDownloads(NSString *uri, NSString *name, UIViewController *presenter) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGPixieShowArtistDownloads(uri, name, presenter); });
        return;
    }
    SGPixieArtistPicker show = artistPicker();
    NSString *artist = SGPixieArtistURIString(uri);
    if (!show || !artist || ![presenter isKindOfClass:UIViewController.class]) return;
    NSString *safeName = [name isKindOfClass:NSString.class] && name.length ? name : @"Artist";
    show(artist, safeName, presenter);
}

// With Pixie in the IPA, Spotify's own Manage downloads screen and its list of devices. An override from the
// All flags page still wins. dyld maps every image before running initializers, so Pixie is found here.
__attribute__((constructor)) static void forceRemoteDownloads(void) {
    if (!trackDownloader()) return;
    // Offline Backup's switch (Settings, Offline access) is shown only when the build patched Spotify for it; the
    // switch stays the user's.
    SGPixieBoolFunction backup = backupPatched();
    BOOL offlineBackup = backup && backup();
    SGRegisterFlagForcer(NO, ^id(NSString *key) {
        return [key isEqualToString:@"ios-feature-remotedownloads-ui.enable_remote_downloads"] ||
               [key isEqualToString:@"ios-feature-remotedownloads-offline2.enable_manager"] ||
               [key isEqualToString:@"ios-feature-remotedownloads-offline2.enable_all_devices"] ||
               (offlineBackup && [key isEqualToString:@"ios-feature-settings.enable_offline_listening_toggle"]) ? @YES : nil;
    }, nil);
}

BOOL SGPixieCanDownloadTrack(NSString *uri) {
    return trackDownloader() && SGPixieIsTrackURI(uri);
}

void SGPixieDownloadTrack(NSString *uri, NSString *title) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGPixieDownloadTrack(uri, title); });
        return;
    }
    if (!SGPixieCanDownloadTrack(uri)) return;
    SGPixieBanner show = showBanner();
    if (!show) return;
    NSString *safeTitle = [title isKindOfClass:NSString.class] ? title : @"";
    // Pixie's first line says the download started; the lines between are progress the banner would only flash.
    // The engine's progress runs on any thread and a completion that arrives twice must still show once.
    SGPixieOnce *progressOnce = [SGPixieOnce new];
    SGPixieOnce *doneOnce = [SGPixieOnce new];
    void (^banner)(NSString *, BOOL) = ^(NSString *message, BOOL failure) {
        if (![message isKindOfClass:NSString.class] || !message.length) return;
        if (NSThread.isMainThread) show(message, failure);
        else dispatch_async(dispatch_get_main_queue(), ^{ show(message, failure); });
    };
    trackDownloader()(uri, safeTitle, ^(NSString *message) {
        if ([progressOnce claim]) banner(message, NO);
    }, ^(NSString *message, BOOL failure) {
        if ([doneOnce claim]) banner(message, failure);
    });
}

void SGPixieReadTrackState(NSString *uri, NSTimeInterval timeout, void (^done)(SGPixieTrackState state)) {
    if (!done) return;
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGPixieReadTrackState(uri, timeout, done); });
        return;
    }
    SGPixieStateReader read = stateReader();
    if (!read || !SGPixieCanDownloadTrack(uri)) {
        dispatch_async(dispatch_get_main_queue(), ^{ done(SGPixieTrackUnknown); });
        return;
    }
    // Pixie's read gives up only after 8 s; a menu cannot wait that long. A timeout outside 0..30 s
    // (negative, NaN or huge) is clamped, so a bad caller cannot hold a row open for minutes.
    SGPixieOnce *once = [SGPixieOnce new];
    void (^answer)(SGPixieTrackState) = ^(SGPixieTrackState state) {
        if ([once claim]) done(state);
    };
    NSTimeInterval wait = SGPixieClampTimeout(timeout, 30.0);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        answer(SGPixieTrackUnknown);
    });
    // Spotify's codes, as Pixie's header lists them.
    read(uri, ^(NSInteger code) {
        dispatch_async(dispatch_get_main_queue(), ^{
            answer(SGPixieTrackStateForCode(code));
        });
    });
}

BOOL SGPixieCanRewriteAttributes(void) {
    return attributesRewriter() != NULL;
}

NSData *SGPixieRewriteAccountAttributes(NSData *body) {
    SGPixieAttributesRewriter rewrite = attributesRewriter();
    if (!rewrite || !body.length) return nil;
    NSData *result = rewrite(body);
    return [result isKindOfClass:NSData.class] && result.length ? result : nil;
}

BOOL SGPixieOfflineBackupPatched(void) {
    SGPixieBoolFunction patched = backupPatched();
    return patched && patched();
}

UIViewController *SGPixieCreateDownloadsSettings(void) {
    // Creating a view controller touches UIKit: refuse off the main thread instead of building one there.
    if (!NSThread.isMainThread) return nil;
    SGPixieSettingsFactory create = settingsFactory();
    return create ? create() : nil;
}

BOOL SGPixieOfflineLyricsPatched(void) {
    SGPixieBoolFunction patched = lyricsPatched();
    return patched && patched();
}

void SGPixieFetchOfflineLyricsMetadata(NSString *trackURI, void (^done)(NSDictionary *metadata)) {
    if (!done) return;
    SGPixieMetadataFetcher fetch = metadataFetcher();
    NSString *uri = [trackURI isKindOfClass:NSString.class] ? trackURI : nil;
    if (!fetch || !SGPixieIsTrackURI(uri)) {
        dispatch_async(dispatch_get_main_queue(), ^{ done(nil); });
        return;
    }
    // The engine's callback may answer on any thread, more than once, or with something that is not a
    // dictionary: pass a dictionary or nil to `done`, once, on the main thread. The engine's own read
    // calls have an 8 s deadline per attempt; this host fallback covers a callback that never comes.
    static const NSTimeInterval kMetadataTimeout = 30;
    SGPixieOnce *once = [SGPixieOnce new];
    void (^finish)(NSDictionary *) = ^(NSDictionary *metadata) {
        if (![once claim]) return;
        NSDictionary *safe = [metadata isKindOfClass:NSDictionary.class] ? metadata : nil;
        if (NSThread.isMainThread) done(safe);
        else dispatch_async(dispatch_get_main_queue(), ^{ done(safe); });
    };
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kMetadataTimeout * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        finish(nil);
    });
    fetch(uri, finish);
}
