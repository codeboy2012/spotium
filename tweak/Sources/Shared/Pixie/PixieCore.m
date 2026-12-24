// Foundation-only rules shared by Pixie's host glue. See PixieCore.h.
#import "PixieCore.h"

static NSString *textOf(id value) {
    if ([value isKindOfClass:NSString.class]) return value;
    if ([value isKindOfClass:NSURL.class]) return [(NSURL *)value absoluteString];
    return nil;
}

static NSString *exactURI(id value, NSString *prefix) {
    NSString *text = textOf(value);
    if (!text || ![text hasPrefix:prefix] || text.length != prefix.length + 22) return nil;
    static NSCharacterSet *invalid;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        invalid = [NSCharacterSet characterSetWithCharactersInString:
            @"0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"].invertedSet;
    });
    NSString *identifier = [text substringFromIndex:prefix.length];
    if (identifier.length != 22 || [identifier rangeOfCharacterFromSet:invalid].location != NSNotFound) return nil;
    return text;
}

BOOL SGPixieIsTrackURI(id uri) {
    return exactURI(uri, @"spotify:track:") != nil;
}

NSString *SGPixieTrackIDFromURI(id uri) {
    NSString *text = exactURI(uri, @"spotify:track:");
    return text ? [text substringFromIndex:@"spotify:track:".length] : nil;
}

BOOL SGPixieIsArtistURI(id uri) {
    return exactURI(uri, @"spotify:artist:") != nil;
}

NSString *SGPixieArtistURIString(id uri) {
    return exactURI(uri, @"spotify:artist:");
}

SGPixieTrackState SGPixieTrackStateForCode(NSInteger code) {
    switch (code) {
        case 0: case 1: case 2:
            return SGPixieTrackNotDownloaded;
        case 3:
            return SGPixieTrackDownloaded;
        case 4: case 5: case 6: case 7:
            return SGPixieTrackDownloading;
        default:
            return SGPixieTrackUnknown;
    }
}

NSTimeInterval SGPixieClampTimeout(NSTimeInterval timeout, NSTimeInterval maximum) {
    if (!(maximum > 0)) return 0;
    if (!(timeout > 0)) return 0;          // zero, negative or NaN
    if (!(timeout < maximum)) return maximum;   // maximum or above, including infinity
    return timeout;
}

@implementation SGPixieOnce {
    NSLock *_lock;
    BOOL _claimed;
}

- (instancetype)init {
    if ((self = [super init])) _lock = [NSLock new];
    return self;
}

- (BOOL)claim {
    [_lock lock];
    BOOL first = !_claimed;
    _claimed = YES;
    [_lock unlock];
    return first;
}

@end
