// Clean shared links: removes Spotify's share-tracking query parameters (si, nd, pt, context and
// utm_*) from open.spotify.com links before they are copied to the pasteboard or handed to the
// share sheet. On unless switched off (SGKeyCleanLinks, defined in Privacy.h). The helpers are
// Foundation-only so host checks can run them without a pasteboard. Clean-room implementation
// from the observed behavior.
#import <UIKit/UIKit.h>

// The same URL without tracking parameters, or the original object when nothing changed or the
// URL is not an open.spotify.com link. Path, fragment, other parameters and their encoding stay.
NSURL *SGCleanLinkURL(NSURL *url);
// Cleans open.spotify.com links found in text, leaving punctuation around them intact.
NSString *SGCleanLinksInText(NSString *text);
// NSURL and NSString values are cleaned; anything else is returned unchanged.
id SGCleanLinkObject(id object);
// Arrays and pasteboard item dictionaries, with only text/link values cleaned.
NSArray *SGCleanLinkObjects(NSArray *objects);
NSDictionary *SGCleanLinkItem(NSDictionary *item);
NSData *SGCleanLinkData(NSData *data, NSString *type);
BOOL SGCleanLinkIsTextType(NSString *type);
