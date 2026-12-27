#import "Core/SGCore.h"
#import "Shared/Workshop/SGWorkshopCatalog.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/Workshop/SGWorkshopShaderAdapter.h"
#import "Shared/Workshop/SGWorkshopLyricsAdapter.h"
#import "Shared/Workshop/SGWorkshopTabBarAdapter.h"
#import "Shared/Workshop/SGWorkshopLockScreenAdapter.h"
#import "Shared/Workshop/SGWorkshopPresetAdapter.h"
#import "Shared/Workshop/SGWorkshopAudioPresetAdapter.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import <CommonCrypto/CommonDigest.h>

static NSString *sgSelectionKey(NSString *typeIdentifier) {
    return [NSString stringWithFormat:@"spotifyglass.workshop.selected.%@", typeIdentifier];
}

static NSURL *sgDefaultWorkshopDirectory(void) {
    NSURL *documents = [[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
    return [[documents URLByAppendingPathComponent:@"Spotium" isDirectory:YES] URLByAppendingPathComponent:@"Workshop" isDirectory:YES];
}

static NSDictionary *sgIssue(NSURL *url, SGWorkshopErrorCode code, NSString *message) {
    return @{
        @"file": url.lastPathComponent ?: @"",
        @"path": url.path ?: @"",
        @"code": @(code),
        @"message": message ?: @"The file could not be loaded.",
    };
}

static BOOL sgIsSymlink(NSURL *url) {
    NSNumber *symlink = nil;
    return [url getResourceValue:&symlink forKey:NSURLIsSymbolicLinkKey error:nil] && symlink.boolValue;
}

static NSString *sgStandardPath(NSURL *url) {
    NSURL *standard = url.URLByStandardizingPath ?: url;
    return standard.path ?: @"";
}

static BOOL sgEnsureSafeDirectory(NSURL *directory, NSError **error) {
    if (!directory.isFileURL) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorIO, @"The content folder URL is invalid.");
        return NO;
    }
    NSFileManager *fm = NSFileManager.defaultManager;
    NSNumber *isDirectory = nil;
    if ([directory getResourceValue:&isDirectory forKey:NSURLIsDirectoryKey error:nil]) {
        if (isDirectory.boolValue && !sgIsSymlink(directory)) return YES;
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorIO, @"The content folder is not a regular directory.");
        return NO;
    }
    if (![fm createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:error]) return NO;
    NSNumber *createdDirectory = nil;
    if ([directory getResourceValue:&createdDirectory forKey:NSURLIsDirectoryKey error:nil]
        && createdDirectory.boolValue && !sgIsSymlink(directory)) return YES;
    if (error) *error = SGWorkshopMakeError(SGWorkshopErrorIO, @"The content folder could not be created safely.");
    return NO;
}

static BOOL sgVerifyContentAssets(SGWorkshopContent *content, NSError **error) {
    if (content.assets.count == 0) return YES;
    NSURL *directory = content.sourceDirectory;
    if (!directory || !directory.isFileURL) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset, @"Asset references need a local content folder.");
        return NO;
    }
    NSString *root = sgStandardPath(directory);
    NSString *prefix = [root hasSuffix:@"/"] ? root : [root stringByAppendingString:@"/"];
    for (SGWorkshopAssetReference *asset in content.assets) {
        if (!SGWorkshopAssetPathIsSafe(asset.path)) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset, @"An asset path is not safe.");
            return NO;
        }
        // Walk every component so a symlinked intermediate directory is rejected too, not only
        // a symlink at the final file path.
        NSURL *url = directory;
        for (NSString *component in [asset.path componentsSeparatedByString:@"/"]) {
            url = [url URLByAppendingPathComponent:component isDirectory:NO];
            if (sgIsSymlink(url)) {
                if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                    [NSString stringWithFormat:@"Asset '%@' is or uses a symbolic link and is not loaded.", asset.path]);
                return NO;
            }
        }
        if (![sgStandardPath(url) hasPrefix:prefix]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset '%@' points outside the content folder.", asset.path]);
            return NO;
        }
        NSNumber *regular = nil, *size = nil;
        if (![url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil] || !regular.boolValue) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset '%@' is missing.", asset.path]);
            return NO;
        }
        if ([url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] && size.unsignedLongLongValue > SGWorkshopMaxAssetBytes) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset '%@' is larger than the asset limit.", asset.path]);
            return NO;
        }
        NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
        if (!data) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset '%@' could not be read.", asset.path]);
            return NO;
        }
        if (data.length > SGWorkshopMaxAssetBytes) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset '%@' is larger than the asset limit.", asset.path]);
            return NO;
        }
        if (asset.size > 0 && (unsigned long long)data.length != asset.size) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset '%@' does not match its declared size.", asset.path]);
            return NO;
        }
        if (asset.sha256.length == 64) {
            unsigned char digest[CC_SHA256_DIGEST_LENGTH] = {0};
            CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
            NSMutableString *hex = [NSMutableString stringWithCapacity:64];
            for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [hex appendFormat:@"%02x", digest[i]];
            if (![hex isEqualToString:asset.sha256]) {
                if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                    [NSString stringWithFormat:@"Asset '%@' does not match its declared sha256.", asset.path]);
                return NO;
            }
        }
    }
    return YES;
}

static NSString *sgSlugForPresetName(NSString *name) {
    NSMutableString *slug = [NSMutableString string];
    NSString *lower = [name lowercaseString];
    BOOL lastDash = NO;
    for (NSUInteger i = 0; i < lower.length && slug.length < 40; i++) {
        unichar c = [lower characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')) {
            [slug appendFormat:@"%C", c];
            lastDash = NO;
        } else if (!lastDash && slug.length > 0) {
            [slug appendString:@"-"];
            lastDash = YES;
        }
    }
    while ([slug hasSuffix:@"-"]) [slug deleteCharactersInRange:NSMakeRange(slug.length - 1, 1)];
    return slug.length ? slug : @"preset";
}

@interface SGWorkshopCatalog ()
@property (nonatomic, readwrite) NSURL *directory;
@property (nonatomic, readwrite) NSArray<SGWorkshopContent *> *contents;
@property (nonatomic, readwrite) NSArray<NSDictionary *> *loadIssues;
@property (nonatomic, strong) SGShaderCatalog *shaderCatalog;
@property (nonatomic, strong) NSMutableArray<id<SGWorkshopContentAdapter>> *adapterOrder;
@property (nonatomic, strong) NSMutableDictionary<NSString *, id<SGWorkshopContentAdapter>> *adapters;
@end

@implementation SGWorkshopCatalog

+ (instancetype)sharedCatalog {
    static SGWorkshopCatalog *catalog;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        catalog = [[SGWorkshopCatalog alloc] initWithDirectory:sgDefaultWorkshopDirectory()
                                                 shaderCatalog:SGShaderCatalog.sharedCatalog];
    });
    return catalog;
}

- (instancetype)initWithDirectory:(NSURL *)directory shaderCatalog:(id)shaderCatalog {
    self = [super init];
    if (!self) return nil;
    _directory = directory ?: sgDefaultWorkshopDirectory();
    _shaderCatalog = ([shaderCatalog isKindOfClass:SGShaderCatalog.class] ? shaderCatalog : SGShaderCatalog.sharedCatalog);
    _adapterOrder = [NSMutableArray array];
    _adapters = [NSMutableDictionary dictionary];
    _contents = @[];
    _loadIssues = @[];
    [self registerAdapter:[[SGWorkshopShaderAdapter alloc] initWithShaderCatalog:_shaderCatalog]];
    [self registerAdapter:[SGWorkshopLyricsAdapter new]];
    [self registerAdapter:[SGWorkshopTabBarAdapter new]];
    // Lock-screen styles have no target in the Mac iPad compatibility environment.
    if (!SGDesignedForIPadOnMac()) [self registerAdapter:[SGWorkshopLockScreenAdapter new]];
    [self registerAdapter:[[SGWorkshopPresetAdapter alloc] initWithShaderCatalog:_shaderCatalog]];
    [self registerAdapter:[SGWorkshopAudioPresetAdapter new]];
    [self reload];
    return self;
}

- (instancetype)init {
    return [self initWithDirectory:sgDefaultWorkshopDirectory() shaderCatalog:SGShaderCatalog.sharedCatalog];
}

- (NSArray<NSString *> *)registeredTypeIdentifiers {
    NSMutableArray<NSString *> *identifiers = [NSMutableArray array];
    for (id<SGWorkshopContentAdapter> adapter in self.adapterOrder) {
        [identifiers addObject:adapter.contentTypeIdentifier];
    }
    return [identifiers copy];
}

- (void)registerAdapter:(id<SGWorkshopContentAdapter>)adapter {
    if (!adapter) return;
    NSString *identifier = [adapter contentTypeIdentifier];
    if (!SGWorkshopTypeIdentifierSyntaxIsValid(identifier)) return;
    if (self.adapters[identifier]) {
        [self.adapterOrder removeObject:self.adapters[identifier]];
    }
    self.adapters[identifier] = adapter;
    [self.adapterOrder addObject:adapter];
}

- (void)reload {
    NSMutableArray<NSDictionary *> *issues = [NSMutableArray array];
    NSMutableArray<SGWorkshopContent *> *all = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];

    // 1. Built-in entries, validated by their own adapter.
    for (id<SGWorkshopContentAdapter> adapter in self.adapterOrder) {
        NSString *typeIdentifier = adapter.contentTypeIdentifier;
        for (SGWorkshopContent *content in [adapter builtInContent]) {
            if (![content.typeIdentifier isEqualToString:typeIdentifier]) continue;
            // Keep the adapter's builtIn flag: adapters may expose imported shaders or saved user
            // audio presets alongside true Spotium-built-in entries.
            content.sourceDirectory = nil;
            NSError *validationError = nil;
            if (![adapter validateContent:content error:&validationError]) {
                content.validationStatus = SGWorkshopValidationStatusInvalid;
                content.validationMessage = validationError.localizedDescription ?: @"The adapter content is invalid.";
            } else if (!content.compatibilityRequirementMet) {
                content.validationStatus = SGWorkshopValidationStatusIncompatible;
                content.validationMessage = [NSString stringWithFormat:@"Requires Spotium %@; this build is %@.",
                    content.requiredSpotium, SGWorkshopCurrentVersionString()];
            } else {
                content.validationStatus = SGWorkshopValidationStatusValid;
                content.validationMessage = @"";
            }
            if ([seen containsObject:content.stableIdentifier]) {
                [issues addObject:sgIssue(nil, SGWorkshopErrorConflict,
                    [NSString stringWithFormat:@"Adapter content id '%@' is duplicated.", content.stableIdentifier])];
                continue;
            }
            [seen addObject:content.stableIdentifier];
            [all addObject:content];
        }
    }

    // 2. Local files, two directory levels deep, no symlinks, bounded in count and size.
    NSNumber *isDirectory = nil;
    if ([self.directory getResourceValue:&isDirectory forKey:NSURLIsDirectoryKey error:nil]) {
        if (!isDirectory.boolValue || sgIsSymlink(self.directory)) {
            [issues addObject:sgIssue(self.directory, SGWorkshopErrorInvalidAsset,
                @"The Workshop content folder is not a regular directory; local content was not loaded.")];
        } else {
            NSMutableArray<NSURL *> *files = [NSMutableArray array];
            [self collectJSONFilesInDirectory:self.directory depth:0 into:files issues:issues];
            NSUInteger scanned = 0;
            for (NSURL *url in files) {
                if (all.count >= SGWorkshopMaxContentItems) {
                    [issues addObject:sgIssue(url, SGWorkshopErrorTooLarge,
                        [NSString stringWithFormat:@"The Workshop holds at most %d items; remaining files were skipped.", SGWorkshopMaxContentItems])];
                    break;
                }
                if (scanned >= 512) {
                    [issues addObject:sgIssue(url, SGWorkshopErrorTooLarge, @"At most 512 local files are scanned.")];
                    break;
                }
                scanned++;
                [self loadLocalFileAtURL:url into:all seen:seen issues:issues];
            }
        }
    }

    self.contents = [all copy];
    self.loadIssues = [issues copy];
    [[NSNotificationCenter defaultCenter] postNotificationName:SGWorkshopDidChangeNotification object:self];
}

- (void)collectJSONFilesInDirectory:(NSURL *)directory depth:(NSUInteger)depth
                               into:(NSMutableArray<NSURL *> *)files issues:(NSMutableArray<NSDictionary *> *)issues {
    if (depth > 1) return;
    NSError *listError = nil;
    NSArray<NSURL *> *entries = [NSFileManager.defaultManager contentsOfDirectoryAtURL:directory
        includingPropertiesForKeys:@[NSURLIsRegularFileKey, NSURLIsDirectoryKey, NSURLIsSymbolicLinkKey, NSURLFileSizeKey]
                           options:NSDirectoryEnumerationSkipsHiddenFiles error:&listError];
    if (!entries) {
        if (listError) [issues addObject:sgIssue(directory, SGWorkshopErrorIO,
            [NSString stringWithFormat:@"Could not read the content folder: %@", listError.localizedDescription])];
        return;
    }
    NSArray<NSURL *> *sorted = [entries sortedArrayUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
        return [a.lastPathComponent localizedStandardCompare:b.lastPathComponent];
    }];
    for (NSURL *url in sorted) {
        BOOL json = [url.pathExtension.lowercaseString isEqualToString:@"json"];
        if (sgIsSymlink(url)) {
            if (json) [issues addObject:sgIssue(url, SGWorkshopErrorInvalidAsset,
                @"Symbolic links in the Workshop folder are not loaded.")];
            continue;
        }
        NSNumber *isDir = nil, *regular = nil;
        [url getResourceValue:&isDir forKey:NSURLIsDirectoryKey error:nil];
        if (isDir.boolValue) {
            if (depth < 1) [self collectJSONFilesInDirectory:url depth:depth + 1 into:files issues:issues];
            continue;
        }
        if (!json) continue;
        if (![url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil] || !regular.boolValue) {
            [issues addObject:sgIssue(url, SGWorkshopErrorInvalidAsset, @"The content file is not a regular file.")];
            continue;
        }
        [files addObject:url];
    }
}

- (void)loadLocalFileAtURL:(NSURL *)url into:(NSMutableArray<SGWorkshopContent *> *)all
                      seen:(NSMutableSet<NSString *> *)seen issues:(NSMutableArray<NSDictionary *> *)issues {
    NSNumber *size = nil;
    if ([url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] && size.unsignedLongLongValue > SGWorkshopMaxManifestBytes) {
        [issues addObject:sgIssue(url, SGWorkshopErrorTooLarge,
            [NSString stringWithFormat:@"The content file is larger than %d KB.", SGWorkshopMaxManifestBytes / 1024])];
        return;
    }
    NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
    if (!data || data.length == 0) {
        [issues addObject:sgIssue(url, SGWorkshopErrorInvalidJSON, @"The content file is empty or unreadable.")];
        return;
    }
    if (data.length > SGWorkshopMaxManifestBytes) {
        [issues addObject:sgIssue(url, SGWorkshopErrorTooLarge,
            [NSString stringWithFormat:@"The content file is larger than %d KB.", SGWorkshopMaxManifestBytes / 1024])];
        return;
    }
    id top = nil;
    @try { top = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil]; } @catch (__unused NSException *exception) { top = nil; }
    if (![top isKindOfClass:NSDictionary.class]) {
        [issues addObject:sgIssue(url, SGWorkshopErrorInvalidJSON, @"The content file is not a JSON object.")];
        return;
    }
    NSURL *sourceDirectory = url.URLByDeletingLastPathComponent;
    SGWorkshopContent *content = nil;
    NSError *decodeError = nil;
    if ([top[@"format"] isEqual:SGWorkshopManifestFormat]) {
        SGWorkshopManifest *manifest = [SGWorkshopManifest manifestWithData:data error:&decodeError];
        if (!manifest) {
            [issues addObject:sgIssue(url, (SGWorkshopErrorCode)decodeError.code,
                decodeError.localizedDescription ?: @"The content manifest is invalid.")];
            return;
        }
        content = manifest.content;
        if (!self.adapters[content.typeIdentifier]) {
            [issues addObject:sgIssue(url, SGWorkshopErrorUnknownContentType,
                [NSString stringWithFormat:@"Unknown content type '%@'; this file needs a Workshop adapter.", content.typeIdentifier])];
            return;
        }
    } else {
        NSString *format = [top[@"format"] isKindOfClass:NSString.class] ? top[@"format"] : @"";
        if (format.length == 0) {
            [issues addObject:sgIssue(url, SGWorkshopErrorUnsupportedFormat, @"The content file has no format field.")];
            return;
        }
        for (id<SGWorkshopContentAdapter> adapter in self.adapterOrder) {
            if (![adapter respondsToSelector:@selector(contentFromData:format:sourceDirectory:error:)]) continue;
            NSError *adapterError = nil;
            content = [adapter contentFromData:data format:format sourceDirectory:sourceDirectory error:&adapterError];
            if (content) break;
            if (adapterError) {
                [issues addObject:sgIssue(url, (SGWorkshopErrorCode)adapterError.code,
                    adapterError.localizedDescription ?: @"The content file is invalid.")];
                return;
            }
        }
        if (!content) {
            [issues addObject:sgIssue(url, SGWorkshopErrorUnsupportedFormat,
                [NSString stringWithFormat:@"The format '%@' is not supported by any registered content type.", format])];
            return;
        }
        if (!self.adapters[content.typeIdentifier]) {
            [issues addObject:sgIssue(url, SGWorkshopErrorUnknownContentType,
                [NSString stringWithFormat:@"Unknown content type '%@'; this file needs a Workshop adapter.", content.typeIdentifier])];
            return;
        }
    }
    content.sourceDirectory = sourceDirectory;
    content.builtIn = NO;
    id<SGWorkshopContentAdapter> adapter = self.adapters[content.typeIdentifier];
    NSError *validationError = nil;
    if (!sgVerifyContentAssets(content, &validationError)) {
        content.validationStatus = SGWorkshopValidationStatusInvalid;
        content.validationMessage = validationError.localizedDescription ?: @"An asset reference is invalid.";
    } else if (![adapter validateContent:content error:&validationError]) {
        content.validationStatus = SGWorkshopValidationStatusInvalid;
        content.validationMessage = validationError.localizedDescription ?: @"The content is invalid.";
    } else if (!content.compatibilityRequirementMet) {
        content.validationStatus = SGWorkshopValidationStatusIncompatible;
        content.validationMessage = [NSString stringWithFormat:@"Requires Spotium %@; this build is %@.",
            content.requiredSpotium, SGWorkshopCurrentVersionString()];
    } else {
        content.validationStatus = SGWorkshopValidationStatusValid;
        content.validationMessage = @"";
    }
    if ([seen containsObject:content.stableIdentifier]) {
        // A local shader file that was selected is imported into the shader catalogue; on the next
        // reload the adapter lists that imported definition too. When the adapter entry is a
        // non-built-in with the same payload, keep the local source item as the canonical entry
        // instead of reporting a false duplicate conflict.
        SGWorkshopContent *existing = nil;
        for (SGWorkshopContent *item in all) {
            if ([item.stableIdentifier isEqualToString:content.stableIdentifier]) { existing = item; break; }
        }
        if (existing && !existing.builtIn && content.isUsable
            && [existing.typeIdentifier isEqualToString:content.typeIdentifier]
            && [existing.payload isEqualToDictionary:content.payload]) {
            NSUInteger index = [all indexOfObjectIdenticalTo:existing];
            if (index != NSNotFound) {
                all[index] = content;
                return;
            }
        }
        [issues addObject:sgIssue(url, SGWorkshopErrorConflict,
            [NSString stringWithFormat:@"Content id '%@' is already in use; this file was ignored.", content.stableIdentifier])];
        return;
    }
    [seen addObject:content.stableIdentifier];
    [all addObject:content];
}

- (NSArray<SGWorkshopContent *> *)contentsForTypeIdentifier:(NSString *)typeIdentifier {
    if (![typeIdentifier isKindOfClass:NSString.class]) return @[];
    NSMutableArray<SGWorkshopContent *> *items = [NSMutableArray array];
    for (SGWorkshopContent *content in self.contents) {
        if ([content.typeIdentifier isEqualToString:typeIdentifier]) [items addObject:content];
    }
    return [items copy];
}

- (SGWorkshopContent *)contentForStableIdentifier:(NSString *)stableIdentifier {
    for (SGWorkshopContent *content in self.contents) {
        if ([content.stableIdentifier isEqualToString:stableIdentifier]) return content;
    }
    return nil;
}

- (SGWorkshopContent *)selectedContentForTypeIdentifier:(NSString *)typeIdentifier {
    id<SGWorkshopContentAdapter> adapter = self.adapters[typeIdentifier];
    if (!adapter) return nil;
    NSArray<SGWorkshopContent *> *items = [self contentsForTypeIdentifier:typeIdentifier];
    if (items.count == 0) return nil;
    NSString *identifier = nil;
    if ([adapter respondsToSelector:@selector(currentSelectedIdentifierAmongContent:)]) {
        identifier = [adapter currentSelectedIdentifierAmongContent:items];
    }
    if (identifier) {
        for (SGWorkshopContent *content in items) {
            if ([content.identifier isEqualToString:identifier] && content.isUsable) return content;
        }
        return nil;
    }
    NSString *stored = [NSUserDefaults.standardUserDefaults stringForKey:sgSelectionKey(typeIdentifier)];
    if (!stored.length) return nil;
    for (SGWorkshopContent *content in items) {
        if ([content.stableIdentifier isEqualToString:stored] && content.isUsable) return content;
    }
    return nil;
}

- (BOOL)selectContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content isKindOfClass:SGWorkshopContent.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorNotFound, @"No content item was selected.");
        return NO;
    }
    SGWorkshopContent *known = [self contentForStableIdentifier:content.stableIdentifier];
    if (!known) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorNotFound,
            [NSString stringWithFormat:@"Content '%@' is not in the Workshop catalogue.", content.stableIdentifier]);
        return NO;
    }
    id<SGWorkshopContentAdapter> adapter = self.adapters[known.typeIdentifier];
    if (!adapter) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorUnknownContentType,
            [NSString stringWithFormat:@"No adapter is registered for content type '%@'.", known.typeIdentifier]);
        return NO;
    }
    if (!known.isUsable) {
        SGWorkshopErrorCode code = known.validationStatus == SGWorkshopValidationStatusIncompatible
            ? SGWorkshopErrorIncompatible : SGWorkshopErrorInvalidPayload;
        if (error) *error = SGWorkshopMakeError(code, known.validationMessage.length
            ? known.validationMessage : @"The content cannot be used in this build.");
        return NO;
    }
    NSError *applyError = nil;
    if (![adapter applyContent:known error:&applyError]) {
        if (error) *error = applyError ?: SGWorkshopMakeError(SGWorkshopErrorApplyFailed, @"The content could not be applied.");
        return NO;
    }
    [NSUserDefaults.standardUserDefaults setObject:known.stableIdentifier forKey:sgSelectionKey(known.typeIdentifier)];
    [[NSNotificationCenter defaultCenter] postNotificationName:SGWorkshopDidChangeNotification object:self];
    return YES;
}

- (BOOL)saveLocalPresetWithName:(NSString *)name payload:(NSDictionary<NSString *, id> *)payload
                          error:(NSError **)error {
    if (![name isKindOfClass:NSString.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"A preset needs a name.");
        return NO;
    }
    NSString *trimmed = [name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (trimmed.length == 0 || trimmed.length > 80) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"A preset name must be from 1 to 80 characters.");
        return NO;
    }
    id<SGWorkshopContentAdapter> adapter = self.adapters[@"presets"];
    if (!adapter) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorNotFound, @"No preset adapter is registered.");
        return NO;
    }
    NSURL *presetsDirectory = [self.directory URLByAppendingPathComponent:@"presets" isDirectory:YES];
    if (!sgEnsureSafeDirectory(self.directory, error) || !sgEnsureSafeDirectory(presetsDirectory, error)) return NO;
    NSString *slug = sgSlugForPresetName(trimmed);
    NSString *identifier = nil;
    NSURL *destination = nil;
    for (NSUInteger suffix = 1; suffix <= 99; suffix++) {
        NSString *candidate = suffix == 1 ? slug : [NSString stringWithFormat:@"%@-%lu", slug, (unsigned long)suffix];
        if (!SGWorkshopIdentifierIsValid(candidate)) continue;
        NSURL *file = [presetsDirectory URLByAppendingPathComponent:[candidate stringByAppendingString:@".json"] isDirectory:NO];
        if (SGWorkshopAssetPathIsSafe(file.lastPathComponent) && ![[NSFileManager defaultManager] fileExistsAtPath:file.path]
            && ![self contentForStableIdentifier:[@"presets/" stringByAppendingString:candidate]]) {
            identifier = candidate;
            destination = file;
            break;
        }
    }
    if (!identifier || !destination) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorConflict, @"Could not choose a free file name for the preset.");
        return NO;
    }
    NSDictionary *fields = @{
        @"id": identifier,
        @"name": trimmed,
        @"description": @"",
        @"type": @"presets",
        @"contentVersion": @"1.0.0",
        @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
        @"author": SGWorkshopUnknownValue,
        @"license": SGWorkshopUnknownValue,
        @"provenance": @"local-user",
        @"payload": payload ?: @{},
    };
    NSError *fieldError = nil;
    SGWorkshopContent *content = SGWorkshopContentFromFields(fields, NO, &fieldError);
    if (!content) {
        if (error) *error = fieldError;
        return NO;
    }
    if (![adapter validateContent:content error:error]) return NO;
    NSData *data = SGWorkshopEnvelopeDataForContent(content, error);
    if (!data) return NO;
    // Round-trip through the envelope decoder so what is stored is known to load.
    if (![SGWorkshopManifest manifestWithData:data error:error]) return NO;
    if (![data writeToURL:destination options:NSDataWritingAtomic error:error]) return NO;
    [self reload];
    return YES;
}

- (NSData *)exportDataForContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content isKindOfClass:SGWorkshopContent.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorNotFound, @"No content item to export.");
        return nil;
    }
    SGWorkshopContent *known = [self contentForStableIdentifier:content.stableIdentifier];
    if (!known) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorNotFound, @"The content is not in the Workshop catalogue.");
        return nil;
    }
    return SGWorkshopEnvelopeDataForContent(known, error);
}

@end
