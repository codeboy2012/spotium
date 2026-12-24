// Clean-room Metal Shading Language source for Spotium's declarative shaders. Every fragment
// function is written for this project; nothing is taken from private compiled shaders or WGSL.
// The source compiles at runtime through -[MTLDevice newLibraryWithSource:options:error:], so a
// compile problem is reported per renderer and falls back to the existing player background.
#import <Foundation/Foundation.h>
#import "Shared/Shader/SGShaderTypes.h"

NSString *SGShaderMetalSource(void);
NSString *SGShaderVertexFunctionName(void);
NSString *SGShaderFragmentFunctionName(SGShaderTemplate kind);
