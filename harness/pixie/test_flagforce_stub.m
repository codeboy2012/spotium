// Records the flag forcers the production PixieDownloads.m constructor registers, so the host test
// can check what Pixie forces (and that nothing is registered when the engine is absent).
#import "Core/SGCore.h"

static NSMutableArray<id (^)(NSString *)> *sg_forcers;

void SGRegisterFlagForcer(BOOL beatsOverride, id (^atLaunch)(NSString *key), id (^locked)(NSString *key)) {
    if (!sg_forcers) sg_forcers = [NSMutableArray array];
    if (atLaunch) [sg_forcers addObject:[atLaunch copy]];
}

NSInteger TestFlagForcerCount(void) {
    return (NSInteger)sg_forcers.count;
}

id TestFlagForcedValue(NSString *key) {
    for (id (^forcer)(NSString *) in sg_forcers) {
        id value = forcer(key);
        if (value) return value;
    }
    return nil;
}
