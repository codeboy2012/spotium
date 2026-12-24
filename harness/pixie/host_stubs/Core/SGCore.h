// Minimal Core/SGCore.h stand-in for harness/pixie's Mac host test: Foundation, dispatch and the
// flag-forcer registration PixieDownloads.m's constructor calls. The test's stub records the forcers.
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

void SGRegisterFlagForcer(BOOL beatsOverride, id (^atLaunch)(NSString *key), id (^locked)(NSString *key));
