// Workshop adapter for the audio effects' built-in and user presets. Audio presets stay owned by
// the audio engine; this adapter maps them into the catalogue and loads one through the engine's
// own loader, restoring the previous sound settings if a user preset fails to load.
#import "Shared/Workshop/SGWorkshopAdapter.h"

@interface SGWorkshopAudioPresetAdapter : NSObject <SGWorkshopContentAdapter>
@end
