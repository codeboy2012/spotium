// Host stand-ins for the audio effects preset API used by the Workshop adapters and preset
// engine. They keep a small state in NSUserDefaults so rollback can be observed.
#import <Foundation/Foundation.h>

void SGAudioStubReset(void);
void SGAudioStubSetBuiltIns(NSArray<NSString *> *names);
void SGAudioStubSetUserPresets(NSArray<NSString *> *names);
void SGAudioStubSetFailNextUserLoad(BOOL fail);
NSInteger SGAudioStubBuiltInLoads(void);
NSInteger SGAudioStubUserLoads(void);
NSInteger SGAudioStubRestoreCount(void);
BOOL SGAudioStubMaster(void);
NSString *SGAudioStubLoadedPreset(void);
double SGAudioStubGain(void);
void SGAudioStubSetState(BOOL master, NSString *preset, double gain);
