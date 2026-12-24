// Workshop adapter for local settings presets. Payloads are validated by SGWorkshopPreset and
// applied atomically with rollback.
#import "Shared/Workshop/SGWorkshopAdapter.h"

@class SGShaderCatalog;

@interface SGWorkshopPresetAdapter : NSObject <SGWorkshopContentAdapter>
// The shader catalogue that owns shader ids for this Workshop catalog (defaults to the shared one).
- (instancetype)initWithShaderCatalog:(SGShaderCatalog *)shaderCatalog;
+ (BOOL)validatePayload:(NSDictionary<NSString *, id> *)payload error:(NSError **)error;
@end
