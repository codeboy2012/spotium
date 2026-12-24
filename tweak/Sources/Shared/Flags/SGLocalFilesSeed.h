// Local Files seeding: Spotify's local-files document flag ships off in the 9.2.4 target, so the
// tweak seeds an override once. The Flags page can still turn it off, and a reset to stock skips it.
#import <Foundation/Foundation.h>

extern NSString *const SGLocalFilesFlagKey;
extern NSString *const SGLocalFilesSeededKey;

void SGSeedLocalFilesFlagOnce(void);
