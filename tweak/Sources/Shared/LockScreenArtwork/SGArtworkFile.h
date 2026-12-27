// The clip on disk: fetched once into Caches, reshaped once for the now playing key, and kept until
// the cap pushes the oldest out. Everything answers off the main thread.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

// Checks that an artwork address is HTTPS on a public, resolving host (not a private or loopback
// address). It does a DNS lookup, so call it off the main thread; SGArtworkCheckURL answers on the
// artwork queue. SGArtworkSession follows redirects only to addresses this check allows.
BOOL SGArtworkURLAllowed(NSURL *url);
void SGArtworkCheckURL(NSURL *url, void (^done)(BOOL allowed));
NSURLSession *SGArtworkSession(void);

// `done` gets the local file, or nil with `note` saying why. The fetch in flight is dropped first.
void SGArtworkFetch(NSString *identifier, NSString *address, void (^done)(NSURL *file, NSString *note));
void SGArtworkCancelFetch(void);
// The clip centre cropped to `aspect`, width over height. A clip already that shape comes back as it is.
void SGArtworkCrop(NSURL *file, NSString *identifier, CGFloat aspect, void (^done)(NSURL *cropped, NSString *note));
// The clip's first frame, which the system wants the preview still to match; NULL when unreadable.
// `done` runs on the artwork queue with a +0 reference that is valid only during the call; retain
// the frame (CGImageRetain) to keep it beyond the callback.
void SGArtworkFirstFrame(NSURL *file, void (^done)(CGImageRef frame));
// Hands a first frame from AVFoundation's completion queue to the artwork queue: retains the image
// before the hop and releases it after `done` returns. NULL, and an image with no pixels, arrive
// as NULL. Exposed so the host harness can hand over an image it releases straight away, the way
// AVAssetImageGenerator does when its completion handler returns.
void SGArtworkDeliverFrame(CGImageRef frame, void (^done)(CGImageRef frame));
