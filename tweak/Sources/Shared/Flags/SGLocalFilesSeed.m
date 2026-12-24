#import "SGLocalFilesSeed.h"
#import "Core/SGPrefs.h"

NSString *const SGLocalFilesFlagKey = @"ios-feature-localfiles.documents_enabled";
NSString *const SGLocalFilesSeededKey = @"spotifyglass.flags.localFilesSeeded";

void SGSeedLocalFilesFlagOnce(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if ([defaults boolForKey:SGKeyStock] || [defaults boolForKey:SGLocalFilesSeededKey]) return;
    if (!SGFlagOverride(SGLocalFilesFlagKey))
        SGSetFlagOverride(SGLocalFilesFlagKey, @1);
    [defaults setBool:YES forKey:SGLocalFilesSeededKey];
}
