// Workshop adapter for the shader category. Built-in entries come from SGShaderCatalog and the
// selection is the catalog's own stored selection, so Workshop and the Player's Shaders page stay
// in sync. Local shader files (format "spotium.shader") in the Workshop folder are recognised and
// imported through the catalog's validating importer before they are selected.
#import "Shared/Workshop/SGWorkshopAdapter.h"

@class SGShaderCatalog;

@interface SGWorkshopShaderAdapter : NSObject <SGWorkshopContentAdapter>
- (instancetype)initWithShaderCatalog:(SGShaderCatalog *)catalog NS_DESIGNATED_INITIALIZER;
- (instancetype)init;
@end
