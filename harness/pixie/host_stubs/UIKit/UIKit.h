// Minimal UIKit stand-in for harness/pixie's Mac host test. Only the type names PixieDownloads.m
// passes around are declared; no view or controller API is used by the host glue under test.
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

@interface UIViewController : NSObject
@end
