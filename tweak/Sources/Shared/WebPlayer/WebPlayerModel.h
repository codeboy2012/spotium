// The state behind Web Player's second-screen page: artwork bytes kept per track, the now playing
// payload and the synchronized lyric lines as JSON-ready dictionaries. No networking, player hooks
// or pages live here, so a harness can drive all of it on the simulator.
#import <Foundation/Foundation.h>
#import "Shared/Lyrics/Lyrics.h"

// A safe raster image MIME type for served artwork; anything unsupported becomes image/jpeg.
NSString *SGWebPlayerImageType(NSString *contentType);

@interface SGWebPlayerModel : NSObject

- (void)reset;

// A stable token for an artwork URL, used only to name cached artwork on the local server.
+ (NSString *)artworkTokenForURL:(NSString *)url;
// Keeps a small bounded cache of artwork bytes and returns the token to serve them under.
- (NSString *)storeArtworkData:(NSData *)data contentType:(NSString *)contentType forURL:(NSString *)url;
// {data, contentType} for a token stored above, or nil while the artwork is missing.
- (NSDictionary *)artworkForToken:(NSString *)token;

+ (NSDictionary *)trackJSONWithTitle:(NSString *)title artist:(NSString *)artist album:(NSString *)album
                                 uri:(NSString *)uri artworkToken:(NSString *)token;
+ (NSDictionary *)lyricsJSONForLines:(NSArray<SGKaraokeLine *> *)lines timing:(SGKaraokeTiming)timing
                              status:(NSString *)status source:(NSString *)source delayMs:(NSInteger)delayMs;
+ (NSDictionary *)snapshotWithNow:(NSDictionary *)now playing:(BOOL)playing position:(double)position
                         duration:(double)duration shuffle:(BOOL)shuffle repeat:(NSString *)repeat
                         controls:(NSDictionary *)controls lyrics:(NSDictionary *)lyrics;
@end
