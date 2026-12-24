// Settings page for Spotium's Metal shader system (App layer: settings look + Shared shader API).
#import <UIKit/UIKit.h>

// "Off" or the selected shader's name, for the Player settings row.
NSString *SGShaderSummary(void);
// Settings > Player > Shaders: live Metal preview, installed shader list, selection, random
// selection, per-shader settings, reset, favourites, import/export and the local-service note.
UIViewController *SGShaderSettingsPage(void);
