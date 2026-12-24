// Local Files hooks (written for Spotium): a local file's stored names and picked cover are laid
// over what Spotify read from the file, in the player's track, the lock-screen now playing card,
// and Spotify's local-file image loader. Files themselves are never edited.
#import <MediaPlayer/MediaPlayer.h>
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Headers/SPTPlayer.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/LocalFiles/LocalFiles.h"

// The private request class Spotify uses for local-file pictures; only the two methods used here.
@interface SPTLocalAVAssetImageLoaderRequest : NSObject
- (NSURL *)URL;
- (void)dispatchSuccess:(NSData *)data;
@end

static NSDictionary *editedMetadata(NSDictionary *original, NSString *uri) {
    if (!SGLocalFileIs(uri)) return original;
    NSDictionary *edit = SGLocalFileEditFor(uri);
    if (!edit.count) return original;
    NSMutableDictionary *shown = [original isKindOfClass:NSDictionary.class] ? [original mutableCopy] : [NSMutableDictionary dictionary];
    NSString *title = edit[@"title"], *artist = edit[@"artist"], *album = edit[@"album"];
    if ([title isKindOfClass:NSString.class] && title.length) shown[@"title"] = title;
    if ([artist isKindOfClass:NSString.class] && artist.length) shown[@"artist_name"] = artist;
    if ([album isKindOfClass:NSString.class] && album.length) shown[@"album_title"] = album;
    NSString *cover = SGLocalFileCoverURL(SGLocalCoverPath(edit));
    if (cover.length) {
        for (NSString *field in @[@"image_small_url", @"image_url", @"image_large_url", @"image_xlarge_url"]) shown[field] = cover;
    }
    return [shown copy];
}

static NSString *editedName(NSString *uri, NSString *field) {
    if (!SGLocalFileIs(uri)) return nil;
    id value = SGLocalFileEditFor(uri)[field];
    return [value isKindOfClass:NSString.class] && [value length] ? value : nil;
}

%hook SPTPlayerTrack
- (NSDictionary *)metadata {
    NSDictionary *original = %orig;
    return editedMetadata(original, SGURIString(self.URI));
}
- (NSString *)trackTitle {
    NSString *edited = editedName(SGURIString(self.URI), @"title");
    if (edited.length) return edited;
    return %orig;
}
- (NSString *)artistName {
    NSString *edited = editedName(SGURIString(self.URI), @"artist");
    if (edited.length) return edited;
    return %orig;
}
%end

%hook MPNowPlayingInfoCenter
- (void)setNowPlayingInfo:(NSDictionary *)info {
    NSDictionary *source = [info isKindOfClass:NSDictionary.class] ? info : @{};
    SPTPlayerState *state = SGPlayerState();
    NSString *uri = SGURIString(state.track.URI);
    NSDictionary *edit = SGLocalFileIs(uri) ? SGLocalFileEditFor(uri) : nil;
    if (!edit.count) {
        %orig(info);
        return;
    }
    NSMutableDictionary *shown = [source mutableCopy];
    NSString *title = edit[@"title"], *artist = edit[@"artist"], *album = edit[@"album"];
    if ([title isKindOfClass:NSString.class] && title.length) shown[MPMediaItemPropertyTitle] = title;
    if ([artist isKindOfClass:NSString.class] && artist.length) shown[MPMediaItemPropertyArtist] = artist;
    if ([album isKindOfClass:NSString.class] && album.length) shown[MPMediaItemPropertyAlbumTitle] = album;
    NSString *coverPath = SGLocalCoverPath(edit);
    UIImage *cover = coverPath.length ? [UIImage imageWithContentsOfFile:coverPath] : nil;
    if (cover) {
        MPMediaItemArtwork *artwork = [[MPMediaItemArtwork alloc] initWithBoundsSize:cover.size requestHandler:^UIImage *(CGSize size) {
            return cover;
        }];
        shown[MPMediaItemPropertyArtwork] = artwork;
    }
    %orig([shown copy]);
}
%end

// Spotify asks this loader for a local file's picture when the track's image address is
// spotify:localfileimage:<path>. A stored cover is handed back as its bytes; anything else (the
// file's own embedded picture) goes on to Spotify's reader.
%hook SPTLocalAVAssetImageLoaderRequest
- (void)loadLocalFileImage {
    NSString *address = nil;
    @try {
        NSURL *url = [self URL];
        address = [url isKindOfClass:NSURL.class] ? url.absoluteString : nil;
    } @catch (NSException *exception) {
        address = nil;
    }
    NSString *path = SGLocalFileCoverPathFromURL(address);
    NSData *data = path ? [NSData dataWithContentsOfFile:path] : nil;
    if (data.length) {
        [self dispatchSuccess:data];
        return;
    }
    %orig;
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"SPTPlayerTrack", @"SPTLocalAVAssetImageLoaderRequest"]);
}
