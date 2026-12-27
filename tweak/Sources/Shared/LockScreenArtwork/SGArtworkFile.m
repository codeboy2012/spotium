#import <AVFoundation/AVFoundation.h>
#import <arpa/inet.h>
#import <math.h>
#import <netdb.h>
#import <netinet/in.h>
#import <os/lock.h>
#import <sys/socket.h>
#import "Core/SGCore.h"
#import "SGArtworkFile.h"

static const unsigned long long kCap = 120 * 1024 * 1024;   // an Apple Music cover is about 8 MB
static const unsigned long long kClipCap = 64 * 1024 * 1024; // a single clip, before it is kept
// A clip this close to the shape asked for is handed over untouched rather than re-encoded.
static const CGFloat kAspectSlack = 0.02;

static dispatch_queue_t queue(void) {
    static dispatch_queue_t shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = dispatch_queue_create("com.spotifyglass.lockartwork", DISPATCH_QUEUE_SERIAL); });
    return shared;
}

static NSURL *directory(void) {
    NSString *caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    NSURL *url = [NSURL fileURLWithPath:[caches stringByAppendingPathComponent:@"spoti.pw/LockArtwork"]];
    [NSFileManager.defaultManager createDirectoryAtURL:url withIntermediateDirectories:YES attributes:nil error:nil];
    return url;
}

static NSURL *fileFor(NSString *name) {
    return [directory() URLByAppendingPathComponent:name];
}

// A remote id becomes a file name, so it must stay one plain path component.
static BOOL safeClipName(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || !identifier.length || identifier.length > 96) return NO;
    if ([identifier hasPrefix:@"."] || [identifier containsString:@".."]) return NO;
    for (NSUInteger i = 0; i < identifier.length; i++) {
        unichar c = [identifier characterAtIndex:i];
        BOOL allowed = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                    || c == '-' || c == '_' || c == '.';
        if (!allowed) return NO;
    }
    return YES;
}

static BOOL publicV4(uint32_t ip) {
    uint8_t first = (uint8_t)(ip >> 24), second = (uint8_t)(ip >> 16), third = (uint8_t)(ip >> 8);
    if (first == 0 || first == 10 || first == 127 || first >= 224) return NO;
    if (first == 100 && second >= 64 && second <= 127) return NO;
    if (first == 169 && second == 254) return NO;
    if (first == 172 && second >= 16 && second <= 31) return NO;
    if (first == 192 && second == 0 && (third == 0 || third == 2)) return NO;
    if (first == 192 && second == 168) return NO;
    if (first == 198 && (second == 18 || second == 19)) return NO;
    if (first == 198 && second == 51 && third == 100) return NO;
    if (first == 203 && second == 0 && third == 113) return NO;
    return YES;
}

static BOOL publicAddress(const struct sockaddr *address) {
    if (!address) return NO;
    if (address->sa_family == AF_INET) {
        return publicV4(ntohl(((const struct sockaddr_in *)address)->sin_addr.s_addr));
    }
    if (address->sa_family == AF_INET6) {
        const uint8_t *b = ((const struct sockaddr_in6 *)address)->sin6_addr.s6_addr;
        // Only global unicast addresses; mapped, link-local, unique-local and special ranges stay out.
        if ((b[0] & 0xE0) != 0x20) return NO;
        if (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0x0d && b[3] == 0xb8) return NO;
        if (b[0] == 0x20 && b[1] == 0x02) return NO;
        if (b[0] == 0x20 && b[1] == 0x01 && b[2] == 0x00 && b[3] == 0x00) return NO;
        return YES;
    }
    return NO;
}

static BOOL hostAllowed(NSString *host, NSString **normalizedOut) {
    if (![host isKindOfClass:NSString.class] || !host.length) return NO;
    NSString *name = host.lowercaseString;
    if ([name containsString:@"%"] || [name hasPrefix:@"."]) return NO;
    while ([name hasSuffix:@"."]) name = [name substringToIndex:name.length - 1];
    if (!name.length || name.length > 253) return NO;
    if ([name isEqualToString:@"localhost"] || [name hasSuffix:@".localhost"] || [name hasSuffix:@".local"] ||
        [name hasSuffix:@".internal"] || [name hasSuffix:@".home.arpa"]) return NO;
    struct in_addr v4;
    struct in6_addr v6;
    if (inet_pton(AF_INET, name.UTF8String, &v4) == 1 || inet_pton(AF_INET6, name.UTF8String, &v6) == 1) return NO;
    NSArray<NSString *> *labels = [name componentsSeparatedByString:@"."];
    if (labels.count < 2) return NO;
    for (NSString *label in labels) {
        if (!label.length || label.length > 63 || [label hasPrefix:@"-"] || [label hasSuffix:@"-"]) return NO;
        for (NSUInteger i = 0; i < label.length; i++) {
            unichar c = [label characterAtIndex:i];
            if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-')) return NO;
        }
    }
    BOOL hasLetter = NO;
    for (NSUInteger i = 0; i < labels.lastObject.length; i++) {
        unichar c = [labels.lastObject characterAtIndex:i];
        if (c >= 'a' && c <= 'z') { hasLetter = YES; break; }
    }
    if (!hasLetter) return NO;
    if (normalizedOut) *normalizedOut = name;
    return YES;
}

static BOOL urlSyntaxAllowed(NSURL *url, NSString **normalizedHost) {
    if (![url isKindOfClass:NSURL.class] || ![url.scheme.lowercaseString isEqualToString:@"https"]) return NO;
    if (url.user.length || url.password.length) return NO;
    if (url.port && url.port.integerValue != 443) return NO;
    return hostAllowed(url.host, normalizedHost);
}

// Artwork metadata comes from Spotify and Apple: only a public HTTPS host that resolves public is used.
static BOOL urlAllowed(NSURL *url) {
    NSString *host = nil;
    if (!urlSyntaxAllowed(url, &host)) return NO;
    struct addrinfo hints = {0};
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;
    hints.ai_flags = AI_NUMERICSERV;
    struct addrinfo *addresses = NULL;
    if (getaddrinfo(host.UTF8String, "443", &hints, &addresses) != 0 || !addresses) return NO;
    BOOL allowed = YES;
    for (struct addrinfo *at = addresses; at && allowed; at = at->ai_next) {
        if (!publicAddress(at->ai_addr)) allowed = NO;
    }
    freeaddrinfo(addresses);
    return allowed;
}

BOOL SGArtworkURLAllowed(NSURL *url) {
    return urlAllowed(url);
}

void SGArtworkCheckURL(NSURL *url, void (^done)(BOOL allowed)) {
    if (!done) return;
    dispatch_async(queue(), ^{
        done(urlAllowed(url));
    });
}

@interface SGArtworkSessionDelegate : NSObject <NSURLSessionTaskDelegate>
@end

@implementation SGArtworkSessionDelegate
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
    completionHandler:(void (^)(NSURLRequest * _Nullable))completionHandler {
    completionHandler(urlAllowed(request.URL) ? request : nil);
}
@end

NSURLSession *SGArtworkSession(void) {
    static NSURLSession *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        configuration.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        configuration.URLCache = nil;
        configuration.HTTPShouldSetCookies = NO;
        configuration.HTTPCookieAcceptPolicy = NSHTTPCookieAcceptPolicyNever;
        configuration.timeoutIntervalForRequest = 30;
        configuration.timeoutIntervalForResource = 60;
        configuration.HTTPMaximumConnectionsPerHost = 4;
        NSOperationQueue *delegateQueue = [[NSOperationQueue alloc] init];
        delegateQueue.name = @"com.spotifyglass.artwork.session";
        delegateQueue.maxConcurrentOperationCount = 1;
        shared = [NSURLSession sessionWithConfiguration:configuration
                                               delegate:[SGArtworkSessionDelegate new]
                                          delegateQueue:delegateQueue];
    });
    return shared;
}

// Kept alive by its use, so the file the lock screen is playing is the last one to go.
static void touch(NSURL *file) {
    [NSFileManager.defaultManager setAttributes:@{NSFileModificationDate: NSDate.date} ofItemAtPath:file.path error:nil];
}

static void prune(void) {
    NSFileManager *files = NSFileManager.defaultManager;
    NSArray<NSURLResourceKey> *wanted = @[NSURLContentModificationDateKey, NSURLFileSizeKey];
    NSArray<NSURL *> *kept = [files contentsOfDirectoryAtURL:directory() includingPropertiesForKeys:wanted options:0 error:nil];
    unsigned long long total = 0;
    for (NSURL *file in kept) total += [[file resourceValuesForKeys:wanted error:nil][NSURLFileSizeKey] unsignedLongLongValue];
    if (total <= kCap) return;
    NSArray<NSURL *> *oldest = [kept sortedArrayUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
        NSDate *left = [a resourceValuesForKeys:wanted error:nil][NSURLContentModificationDateKey];
        NSDate *right = [b resourceValuesForKeys:wanted error:nil][NSURLContentModificationDateKey];
        return [left ?: NSDate.distantPast compare:right ?: NSDate.distantPast];
    }];
    for (NSURL *file in oldest) {
        if (total <= kCap) break;
        total -= [[file resourceValuesForKeys:wanted error:nil][NSURLFileSizeKey] unsignedLongLongValue];
        [files removeItemAtURL:file error:nil];
    }
    SGLog(@"lock artwork: cache pruned to %llu KB", total / 1024);
}

static NSUInteger sg_generation;
static NSURLSessionDownloadTask *sg_task;
static os_unfair_lock sg_taskLock = OS_UNFAIR_LOCK_INIT;

void SGArtworkCancelFetch(void) {
    os_unfair_lock_lock(&sg_taskLock);
    sg_generation++;
    NSURLSessionDownloadTask *task = sg_task;
    sg_task = nil;
    os_unfair_lock_unlock(&sg_taskLock);
    [task cancel];
}

void SGArtworkFetch(NSString *identifier, NSString *address, void (^done)(NSURL *file, NSString *note)) {
    SGArtworkCancelFetch();
    if (!done) return;
    if (!safeClipName(identifier)) {
        dispatch_async(queue(), ^{ done(nil, @"bad clip name"); });
        return;
    }
    NSURL *local = fileFor([identifier stringByAppendingPathExtension:@"mp4"]);
    if ([NSFileManager.defaultManager fileExistsAtPath:local.path]) {
        dispatch_async(queue(), ^{
            touch(local);
            done(local, @"cached");
        });
        return;
    }
    NSURL *remote = address.length ? [NSURL URLWithString:address] : nil;
    os_unfair_lock_lock(&sg_taskLock);
    NSUInteger generation = sg_generation;
    os_unfair_lock_unlock(&sg_taskLock);
    SGArtworkCheckURL(remote, ^(BOOL allowed) {
        os_unfair_lock_lock(&sg_taskLock);
        BOOL current = generation == sg_generation;
        os_unfair_lock_unlock(&sg_taskLock);
        if (!current) return;
        if (!allowed) {
            done(nil, @"no secure address");
            return;
        }
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:remote
                                                               cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                           timeoutInterval:30];
        // Low Data Mode marks the path constrained; the download then fails rather than spending the data.
        request.allowsConstrainedNetworkAccess = NO;
        NSURLSessionDownloadTask *task = [SGArtworkSession() downloadTaskWithRequest:request completionHandler:^(NSURL *temporary, NSURLResponse *response, NSError *error) {
            os_unfair_lock_lock(&sg_taskLock);
            BOOL stillCurrent = generation == sg_generation;
            os_unfair_lock_unlock(&sg_taskLock);
            if (!stillCurrent) {
                if (temporary) [NSFileManager.defaultManager removeItemAtURL:temporary error:nil];
                return;
            }
            // The download finished; release the finished task so a later cancel cannot hold it.
            os_unfair_lock_lock(&sg_taskLock);
            if (generation == sg_generation) sg_task = nil;
            os_unfair_lock_unlock(&sg_taskLock);
            NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
            NSURL *finalURL = [response isKindOfClass:NSURLResponse.class] ? response.URL : remote;
            NSDictionary *attributes = temporary ? [NSFileManager.defaultManager attributesOfItemAtPath:temporary.path error:nil] : nil;
            unsigned long long length = [attributes[NSFileSize] unsignedLongLongValue];
            BOOL valid = temporary && !error && status >= 200 && status < 300 && length > 0 && length <= kClipCap
                      && SGArtworkURLAllowed(finalURL);
            if (!valid) {
                if (temporary) [NSFileManager.defaultManager removeItemAtURL:temporary error:nil];
                NSString *why;
                if (error) why = [NSString stringWithFormat:@"download failed: %@", error.localizedDescription];
                else if (status < 200 || status >= 300) why = [NSString stringWithFormat:@"download answered %ld", (long)status];
                else if (length > kClipCap) why = @"clip too large";
                else if (length == 0) why = @"clip is empty";
                else why = @"clip address refused";
                dispatch_async(queue(), ^{ done(nil, why); });
                return;
            }
            dispatch_async(queue(), ^{
                os_unfair_lock_lock(&sg_taskLock);
                BOOL still = generation == sg_generation;
                os_unfair_lock_unlock(&sg_taskLock);
                if (!still) {
                    [NSFileManager.defaultManager removeItemAtURL:temporary error:nil];
                    return;
                }
                NSError *move = nil;
                [NSFileManager.defaultManager removeItemAtURL:local error:nil];
                BOOL moved = [NSFileManager.defaultManager moveItemAtURL:temporary toURL:local error:&move];
                if (moved) prune();
                done(moved ? local : nil, moved ? [NSString stringWithFormat:@"downloaded %llu KB", length / 1024]
                                                : [NSString stringWithFormat:@"not kept: %@", move.localizedDescription]);
            });
        }];
        os_unfair_lock_lock(&sg_taskLock);
        if (generation != sg_generation) {
            os_unfair_lock_unlock(&sg_taskLock);
            [task cancel];
            return;
        }
        sg_task = task;
        os_unfair_lock_unlock(&sg_taskLock);
        [task resume];
    });
}

// The size the clip is played at, its rotation applied, and the transform that puts its top left at
// the origin.
static CGSize shownSize(AVAssetTrack *track, CGAffineTransform *upright) {
    CGRect shown = CGRectApplyAffineTransform(CGRectMake(0, 0, track.naturalSize.width, track.naturalSize.height),
                                              track.preferredTransform);
    *upright = CGAffineTransformConcat(track.preferredTransform,
                                       CGAffineTransformMakeTranslation(-CGRectGetMinX(shown), -CGRectGetMinY(shown)));
    return CGSizeMake(fabs(shown.size.width), fabs(shown.size.height));
}

// H.264 wants even sides.
static CGFloat even(CGFloat value) {
    return 2 * floor(value / 2);
}

static void crop(AVURLAsset *asset, AVAssetTrack *track, NSURL *into, CGFloat aspect, void (^done)(NSURL *cropped, NSString *note)) {
    CGAffineTransform upright;
    CGSize shown = shownSize(track, &upright);
    if (shown.width < 2 || shown.height < 2) {
        done(nil, @"no picture");
        return;
    }
    if (fabs(shown.width / shown.height - aspect) < kAspectSlack) {
        done(asset.URL, @"already the right shape");
        return;
    }
    CGSize render = shown.width / shown.height > aspect ? CGSizeMake(even(shown.height * aspect), even(shown.height))
                                                        : CGSizeMake(even(shown.width), even(shown.width / aspect));
    AVMutableVideoCompositionLayerInstruction *layer = [AVMutableVideoCompositionLayerInstruction videoCompositionLayerInstructionWithAssetTrack:track];
    [layer setTransform:CGAffineTransformConcat(upright, CGAffineTransformMakeTranslation((render.width - shown.width) / 2,
                                                                                          (render.height - shown.height) / 2))
                 atTime:kCMTimeZero];
    AVMutableVideoCompositionInstruction *instruction = [AVMutableVideoCompositionInstruction videoCompositionInstruction];
    instruction.timeRange = track.timeRange;
    instruction.layerInstructions = @[layer];
    AVMutableVideoComposition *composition = [AVMutableVideoComposition videoComposition];
    composition.renderSize = render;
    composition.frameDuration = CMTimeMake(1, track.nominalFrameRate > 1 ? (int32_t)lround(track.nominalFrameRate) : 30);
    composition.instructions = @[instruction];

    AVAssetExportSession *export = [AVAssetExportSession exportSessionWithAsset:asset presetName:AVAssetExportPresetHighestQuality];
    if (!export) {
        done(nil, @"no exporter");
        return;
    }
    export.outputURL = into;
    export.outputFileType = AVFileTypeMPEG4;
    export.videoComposition = composition;
    [export exportAsynchronouslyWithCompletionHandler:^{
        BOOL ok = export.status == AVAssetExportSessionStatusCompleted;
        dispatch_async(queue(), ^{
            if (ok) prune();
            done(ok ? into : nil, ok ? [NSString stringWithFormat:@"cropped to %.0fx%.0f", render.width, render.height]
                                     : [NSString stringWithFormat:@"crop failed: %@", export.error.localizedDescription]);
        });
    }];
}

void SGArtworkCrop(NSURL *file, NSString *identifier, CGFloat aspect, void (^done)(NSURL *cropped, NSString *note)) {
    if (!done) return;
    if (!safeClipName(identifier) || ![file isFileURL] || !file.path.length ||
        !isfinite(aspect) || aspect <= 0.01 || aspect >= 100) {
        dispatch_async(queue(), ^{ done(nil, @"bad clip request"); });
        return;
    }
    NSURL *into = fileFor([NSString stringWithFormat:@"%@-%.2f.mp4", identifier, aspect]);
    if ([NSFileManager.defaultManager fileExistsAtPath:into.path]) {
        dispatch_async(queue(), ^{
            touch(into);
            done(into, @"cropped already");
        });
        return;
    }
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:file options:nil];
    [asset loadTracksWithMediaType:AVMediaTypeVideo completionHandler:^(NSArray<AVAssetTrack *> *tracks, NSError *error) {
        dispatch_async(queue(), ^{
            if (!tracks.count) {
                done(nil, [NSString stringWithFormat:@"no video track: %@", error.localizedDescription]);
                return;
            }
            crop(asset, tracks.firstObject, into, aspect, done);
        });
    }];
}

// AVAssetImageGenerator hands its image over as +0 and lets go of it when its completion handler
// returns (AVAssetImageGenerator.h: "The generated image is not retained.  Clients should retain
// the image if they wish it to persist after the completion handler returns."). The callback runs
// later, on the artwork queue, so the frame is retained before the hop and released only after
// `done` has returned there; `done` itself is copied into the dispatched block.
void SGArtworkDeliverFrame(CGImageRef frame, void (^done)(CGImageRef frame)) {
    if (!done) return;
    BOOL usable = frame != NULL && CGImageGetWidth(frame) > 0 && CGImageGetHeight(frame) > 0;
    CGImageRef held = usable ? CGImageRetain(frame) : NULL;
    dispatch_async(queue(), ^{
        done(held);
        if (held) CGImageRelease(held);
    });
}

void SGArtworkFirstFrame(NSURL *file, void (^done)(CGImageRef frame)) {
    if (!done) return;
    if (![file isFileURL] || !file.path.length) {
        dispatch_async(queue(), ^{
 done(NULL); });
        return;
    }
    AVAssetImageGenerator *generator = [AVAssetImageGenerator assetImageGeneratorWithAsset:[AVURLAsset URLAssetWithURL:file options:nil]];
    generator.appliesPreferredTrackTransform = YES;
    generator.requestedTimeToleranceBefore = kCMTimeZero;
    generator.requestedTimeToleranceAfter = kCMTimeZero;
    [generator generateCGImageAsynchronouslyForTime:kCMTimeZero completionHandler:^(CGImageRef frame, CMTime actual, NSError *error) {
        // Nothing else keeps the generator alive after SGArtworkFirstFrame returns: its handler
        // holds it until AVFoundation has called the handler and let it go.
        (void)generator;
        if (!frame && error) SGLog(@"lock artwork: first frame failed: %@", error.localizedDescription);
        SGArtworkDeliverFrame(frame, done);
    }];
}
