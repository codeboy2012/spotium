// Local presets: a validated, versioned recipe of supported Spotium settings and an optional audio
// preset. Applying one validates everything first, snapshots the previous values, applies through
// the ordinary setters and rolls every value back if any step fails. Unsupported keys are rejected
// rather than silently ignored.
#import <Foundation/Foundation.h>

@class SGShaderCatalog;

extern NSString *const SGWorkshopPresetKeySettings;   // @"settings"
extern NSString *const SGWorkshopPresetKeyAudio;      // @"audioPreset"

// The scalar settings a preset may carry. They are all existing Spotium preference keys.
NSArray<NSString *> *SGWorkshopPresetSupportedSettingKeys(void);
BOOL SGWorkshopPresetValidateSettings(NSDictionary<NSString *, id> *settings, NSError **error);
BOOL SGWorkshopPresetValidatePayload(NSDictionary<NSString *, id> *payload, NSError **error);
// Catalog-scoped variants: a preset that selects a shader validates against the shader catalogue
// that owns the Workshop content (tests and isolated catalogues can supply their own).
BOOL SGWorkshopPresetValidatePayloadWithShaderCatalog(NSDictionary<NSString *, id> *payload,
                                                       SGShaderCatalog *shaderCatalog, NSError **error);
// Atomic application with rollback. On failure, all settings and audio state are restored.
BOOL SGWorkshopPresetApplyPayload(NSDictionary<NSString *, id> *payload, NSError **error);
BOOL SGWorkshopPresetApplyPayloadWithShaderCatalog(NSDictionary<NSString *, id> *payload,
                                                   SGShaderCatalog *shaderCatalog, NSError **error);
// The supported settings currently stored (unset and out-of-range values are left out).
NSDictionary<NSString *, id> *SGWorkshopPresetCaptureCurrentSettings(void);
// The current state as a preset payload, ready to save as a local preset.
NSDictionary<NSString *, id> *SGWorkshopPresetCurrentPayload(void);
