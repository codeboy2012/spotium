// Host-test shim for Core/SGCore.h: the production header pulls in UIKit-backed view helpers that
// the macOS host test does not compile. AudioEffectsSettings.m and AudioEffectsOutputs.m only need
// SGPrefs' accessors and SGLog's declaration, which this header brings in from the real sources.
#import <Foundation/Foundation.h>
#import "Core/SGPrefs.h"
#import "Core/SGLog.h"
