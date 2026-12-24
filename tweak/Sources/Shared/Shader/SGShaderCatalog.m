#import "Shared/Shader/SGShaderCatalog.h"
#import "Core/SGPrefs.h"
#import "Core/SGLog.h"

NSNotificationName const SGShaderDidChangeNotification = @"spotifyglass.shader.didChange";

static NSString *const kOverridesKey = @"spotifyglass.shader.overrides";
static NSString *const kFavoritesKey = @"spotifyglass.shader.favorites";

@interface SGShaderCatalog ()
@property (nonatomic, readwrite) NSURL *customDirectory;
@property (nonatomic, readwrite) NSArray<SGShaderDefinition *> *builtInShaders;
@property (nonatomic, readwrite) NSArray<SGShaderDefinition *> *customShaders;
@property (nonatomic, readwrite) NSArray<SGShaderDefinition *> *shaders;
@property (nonatomic, copy) NSString *loadWarning;
@end

@implementation SGShaderCatalog

+ (instancetype)sharedCatalog {
    static SGShaderCatalog *catalog;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ catalog = [[self alloc] init]; });
    return catalog;
}

- (NSURL *)defaultCustomDirectory {
    NSURL *support = [NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
    if (!support) support = [NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES];
    return [[support URLByAppendingPathComponent:@"spotium" isDirectory:YES] URLByAppendingPathComponent:@"shaders" isDirectory:YES];
}

- (instancetype)init {
    return [self initWithCustomDirectory:nil];
}

- (instancetype)initWithCustomDirectory:(NSURL *)directory {
    if (!(self = [super init])) return nil;
    _customDirectory = directory ?: [self defaultCustomDirectory];
    _builtInShaders = [SGShaderDefinition builtInDefinitions];
    [self reload];
    return self;
}

- (void)notifyChanged {
    if (NSThread.isMainThread) [NSNotificationCenter.defaultCenter postNotificationName:SGShaderDidChangeNotification object:self];
    else dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:SGShaderDidChangeNotification object:self];
    });
}

#pragma mark - loading

- (void)reload {
    NSMutableArray<SGShaderDefinition *> *custom = [NSMutableArray array];
    NSString *warning = nil;
    NSFileManager *fm = NSFileManager.defaultManager;
    BOOL directory = NO;
    if ([fm fileExistsAtPath:self.customDirectory.path isDirectory:&directory] && directory) {
        NSError *error = nil;
        NSArray<NSURL *> *files = [fm contentsOfDirectoryAtURL:self.customDirectory
                                     includingPropertiesForKeys:@[NSURLIsRegularFileKey, NSURLIsSymbolicLinkKey, NSURLFileSizeKey]
                                                        options:NSDirectoryEnumerationSkipsHiddenFiles error:&error];
        if (!files) {
            warning = [NSString stringWithFormat:@"Imported shaders could not be read: %@", error.localizedDescription];
        }
        NSMutableSet<NSString *> *ids = [NSMutableSet set];
        for (SGShaderDefinition *builtIn in self.builtInShaders) [ids addObject:builtIn.identifier];
        for (NSURL *file in [files sortedArrayUsingComparator:^NSComparisonResult(NSURL *a, NSURL *b) {
            return [a.lastPathComponent compare:b.lastPathComponent];
        }]) {
            if (custom.count >= SGShaderMaxCustomShaders) {
                warning = @"Imported shader limit reached (64); extra files were ignored.";
                break;
            }
            if (![file.pathExtension.lowercaseString isEqualToString:@"json"]) continue;
            NSDictionary<NSURLResourceKey, id> *values = [file resourceValuesForKeys:@[NSURLIsRegularFileKey, NSURLIsSymbolicLinkKey, NSURLFileSizeKey] error:nil];
            if (![values[NSURLIsRegularFileKey] boolValue] || [values[NSURLIsSymbolicLinkKey] boolValue]) continue;
            if ([values[NSURLFileSizeKey] unsignedLongLongValue] > SGShaderMaxBytes) {
                warning = [NSString stringWithFormat:@"Skipped %@: larger than 32 KB.", file.lastPathComponent];
                continue;
            }
            NSData *data = [NSData dataWithContentsOfURL:file options:NSDataReadingMappedIfSafe error:nil];
            NSError *parseError = nil;
            SGShaderDefinition *definition = [SGShaderDefinition definitionWithManifestData:data error:&parseError];
            if (!definition) {
                warning = [NSString stringWithFormat:@"Skipped %@: %@", file.lastPathComponent, parseError.localizedDescription];
                continue;
            }
            if (![file.lastPathComponent isEqualToString:[definition.identifier stringByAppendingString:@".json"]]) {
                warning = [NSString stringWithFormat:@"Skipped %@: filename must match the shader id.", file.lastPathComponent];
                continue;
            }
            if ([ids containsObject:definition.identifier]) {
                warning = [NSString stringWithFormat:@"Skipped %@: id '%@' is already in use.", file.lastPathComponent, definition.identifier];
                continue;
            }
            [ids addObject:definition.identifier];
            [custom addObject:definition];
        }
        [custom sortUsingComparator:^NSComparisonResult(SGShaderDefinition *a, SGShaderDefinition *b) {
            return [a.name localizedCaseInsensitiveCompare:b.name];
        }];
    }
    self.customShaders = [custom copy];
    self.shaders = [self.builtInShaders arrayByAddingObjectsFromArray:self.customShaders];
    self.loadWarning = warning;
}

#pragma mark - lookup and selection

- (SGShaderDefinition *)definitionForIdentifier:(NSString *)identifier {
    if (identifier.length == 0) return nil;
    for (SGShaderDefinition *definition in self.shaders) {
        if ([definition.identifier isEqualToString:identifier]) return definition;
    }
    return nil;
}

- (SGShaderDefinition *)selectedDefinition {
    NSString *identifier = [NSUserDefaults.standardUserDefaults stringForKey:SGKeyShaderSelected];
    SGShaderDefinition *definition = [self definitionForIdentifier:identifier];
    if (!definition) {
        definition = self.builtInShaders.firstObject;
        if (definition && identifier.length) [NSUserDefaults.standardUserDefaults setObject:definition.identifier forKey:SGKeyShaderSelected];
    }
    return definition;
}

- (NSDictionary<NSString *, id> *)overridesForIdentifier:(NSString *)identifier {
    if (identifier.length == 0) return @{};
    id all = [NSUserDefaults.standardUserDefaults dictionaryForKey:kOverridesKey];
    id one = [all isKindOfClass:NSDictionary.class] ? all[identifier] : nil;
    return [one isKindOfClass:NSDictionary.class] ? one : @{};
}

- (SGShaderDefinition *)effectiveDefinitionForIdentifier:(NSString *)identifier {
    SGShaderDefinition *definition = [self definitionForIdentifier:identifier];
    if (!definition) return nil;
    return [definition copyWithOverrides:[self overridesForIdentifier:identifier]];
}

- (SGShaderDefinition *)selectedEffectiveDefinition {
    SGShaderDefinition *selected = [self selectedDefinition];
    return selected ? [self effectiveDefinitionForIdentifier:selected.identifier] : nil;
}

- (BOOL)isEnabled { return SGFlag(SGKeyShaderEnabled, NO); }

- (void)setEnabled:(BOOL)enabled {
    SGSetEnabled(SGKeyShaderEnabled, enabled);
    [self notifyChanged];
}

- (BOOL)isShuffleOnTrackChange { return SGFlag(SGKeyShaderShuffleOnTrack, NO); }

- (void)setShuffleOnTrackChange:(BOOL)on {
    SGSetEnabled(SGKeyShaderShuffleOnTrack, on);
    [self notifyChanged];
}

- (BOOL)selectShaderWithIdentifier:(NSString *)identifier {
    if (![self definitionForIdentifier:identifier]) return NO;
    NSString *current = [NSUserDefaults.standardUserDefaults stringForKey:SGKeyShaderSelected];
    if ([current isEqualToString:identifier]) return YES;
    [NSUserDefaults.standardUserDefaults setObject:identifier forKey:SGKeyShaderSelected];
    [self notifyChanged];
    return YES;
}

- (BOOL)selectNextShader {
    NSArray<SGShaderDefinition *> *all = self.shaders;
    if (!all.count) return NO;
    SGShaderDefinition *selected = [self selectedDefinition];
    NSUInteger index = selected ? [all indexOfObject:selected] : NSNotFound;
    SGShaderDefinition *next = all[(index == NSNotFound ? 0 : index + 1) % all.count];
    return [self selectShaderWithIdentifier:next.identifier];
}

- (BOOL)selectRandomShader {
    NSArray<SGShaderDefinition *> *all = self.shaders;
    if (!all.count) return NO;
    if (all.count == 1) return [self selectShaderWithIdentifier:all.firstObject.identifier];
    NSMutableArray<SGShaderDefinition *> *pool = [NSMutableArray array];
    for (NSString *favorite in [self favorites]) {
        for (SGShaderDefinition *definition in all) {
            if ([definition.identifier isEqualToString:favorite] && ![pool containsObject:definition]) [pool addObject:definition];
        }
    }
    if (pool.count == 0) pool = [NSMutableArray arrayWithArray:all];
    SGShaderDefinition *selected = [self selectedDefinition];
    NSMutableArray<SGShaderDefinition *> *choices = [NSMutableArray arrayWithArray:pool];
    if (choices.count > 1 && selected) [choices removeObject:selected];
    SGShaderDefinition *choice = choices[(NSUInteger)arc4random_uniform((uint32_t)choices.count)];
    return [self selectShaderWithIdentifier:choice.identifier];
}

- (NSArray<NSString *> *)favorites {
    id stored = [NSUserDefaults.standardUserDefaults objectForKey:kFavoritesKey];
    if ([stored isKindOfClass:NSArray.class]) return stored;
    if ([stored isKindOfClass:NSString.class] && [(NSString *)stored length]) return [(NSString *)stored componentsSeparatedByString:@","];
    return @[];
}

- (BOOL)isFavorite:(NSString *)identifier {
    return [identifier isKindOfClass:NSString.class] && [[self favorites] containsObject:identifier];
}

- (void)setFavorite:(BOOL)favorite forIdentifier:(NSString *)identifier {
    if (![self definitionForIdentifier:identifier]) return;
    NSMutableArray<NSString *> *list = [NSMutableArray arrayWithArray:[self favorites]];
    if (favorite && ![list containsObject:identifier]) [list addObject:identifier];
    if (!favorite) [list removeObject:identifier];
    [NSUserDefaults.standardUserDefaults setObject:list forKey:kFavoritesKey];
    [self notifyChanged];
}

#pragma mark - overrides

static BOOL SGShaderOverrideNumber(id value, double minimum, double maximum) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    double number = [value doubleValue];
    return isfinite(number) && number >= minimum && number <= maximum;
}

static BOOL SGShaderOverrideValid(NSString *key, id value) {
    if (value == nil) return YES;
    if ([key isEqualToString:@"speed"]) return SGShaderOverrideNumber(value, 0.10, 4.0);
    if ([key isEqualToString:@"intensity"]) return SGShaderOverrideNumber(value, 0.0, 2.0);
    if ([key isEqualToString:@"artworkMix"]) return SGShaderOverrideNumber(value, 0.0, 1.0);
    if ([key isEqualToString:@"audioReactive"] || [key isEqualToString:@"lyricsReactive"]) {
        return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID();
    }
    if ([key isEqualToString:@"palette"]) {
        if (![value isKindOfClass:NSArray.class] || [value count] < 3 || [value count] > 4) return NO;
        for (id entry in value) {
            if (![entry isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)entry) == CFBooleanGetTypeID()) return NO;
            long long rgb = [entry longLongValue];
            if (rgb < 0 || rgb > 0xFFFFFF) return NO;
        }
        return YES;
    }
    return NO;
}

- (BOOL)setOverrideValue:(id)value forKey:(NSString *)key identifier:(NSString *)identifier {
    if (![self definitionForIdentifier:identifier] || key.length == 0) return NO;
    if (!SGShaderOverrideValid(key, value)) return NO;
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:([NSUserDefaults.standardUserDefaults dictionaryForKey:kOverridesKey] ?: @{})];
    NSMutableDictionary *one = [NSMutableDictionary dictionaryWithDictionary:[self overridesForIdentifier:identifier]];
    if (value == nil) [one removeObjectForKey:key];
    else [one setObject:value forKey:key];
    if (one.count) all[identifier] = one;
    else [all removeObjectForKey:identifier];
    [NSUserDefaults.standardUserDefaults setObject:all forKey:kOverridesKey];
    [self notifyChanged];
    return YES;
}

- (void)resetOverridesForIdentifier:(NSString *)identifier {
    if (identifier.length == 0) return;
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:([NSUserDefaults.standardUserDefaults dictionaryForKey:kOverridesKey] ?: @{})];
    [all removeObjectForKey:identifier];
    [NSUserDefaults.standardUserDefaults setObject:all forKey:kOverridesKey];
    [self notifyChanged];
}

- (void)resetAllOverrides {
    [NSUserDefaults.standardUserDefaults removeObjectForKey:kOverridesKey];
    [self notifyChanged];
}

#pragma mark - import / export

- (SGShaderDefinition *)importShaderData:(NSData *)data error:(NSError **)error {
    SGShaderDefinition *definition = [SGShaderDefinition definitionWithManifestData:data error:error];
    if (!definition) return nil;
    if ([self definitionForIdentifier:definition.identifier]) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIdentifierConflict
                                           userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"A shader with the id '%@' already exists. Change 'id' in the manifest first.", definition.identifier]}];
        return nil;
    }
    if (self.customShaders.count >= SGShaderMaxCustomShaders) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorTooLarge
                                           userInfo:@{NSLocalizedDescriptionKey: @"The imported shader limit (64) has been reached. Remove an imported shader first."}];
        return nil;
    }
    NSData *canonical = [definition manifestDataWithError:error];
    if (!canonical) return nil;
    NSFileManager *fm = NSFileManager.defaultManager;
    NSError *directoryError = nil;
    if (![fm createDirectoryAtURL:self.customDirectory withIntermediateDirectories:YES attributes:nil error:&directoryError]) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"The shader folder could not be created: %@", directoryError.localizedDescription]}];
        return nil;
    }
    NSURL *destination = [self.customDirectory URLByAppendingPathComponent:[definition.identifier stringByAppendingString:@".json"] isDirectory:NO];
    if (![[destination URLByStandardizingPath].path hasPrefix:[self.customDirectory URLByStandardizingPath].path]) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorInvalidManifest
                                           userInfo:@{NSLocalizedDescriptionKey: @"The shader path is not allowed."}];
        return nil;
    }
    if ([fm fileExistsAtPath:destination.path]) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIdentifierConflict
                                           userInfo:@{NSLocalizedDescriptionKey: @"A shader file with this id already exists."}];
        return nil;
    }
    if (![canonical writeToURL:destination options:NSDataWritingAtomic error:error]) return nil;
    [self reload];
    [self notifyChanged];
    return [self definitionForIdentifier:definition.identifier];
}

- (SGShaderDefinition *)importShaderFromURL:(NSURL *)url error:(NSError **)error {
    if (![url isKindOfClass:NSURL.class] || !url.isFileURL) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: @"Choose a local JSON shader file."}];
        return nil;
    }
    NSNumber *isLink = nil;
    NSNumber *isRegular = nil;
    NSNumber *size = nil;
    if (![url getResourceValue:&isLink forKey:NSURLIsSymbolicLinkKey error:error]) return nil;
    if ([isLink boolValue]) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: @"Symbolic links cannot be imported as shader files."}];
        return nil;
    }
    if (![url getResourceValue:&isRegular forKey:NSURLIsRegularFileKey error:error]) return nil;
    if (![isRegular boolValue]) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: @"Choose a local JSON shader file."}];
        return nil;
    }
    if (![url getResourceValue:&size forKey:NSURLFileSizeKey error:error]) return nil;
    if ([size unsignedLongLongValue] > SGShaderMaxBytes) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorTooLarge
                                           userInfo:@{NSLocalizedDescriptionKey: @"The shader file is larger than 32 KB."}];
        return nil;
    }
    BOOL scoped = [url startAccessingSecurityScopedResource];
    NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:error];
    if (scoped) [url stopAccessingSecurityScopedResource];
    if (!data) return nil;
    return [self importShaderData:data error:error];
}

- (BOOL)removeCustomShaderWithIdentifier:(NSString *)identifier error:(NSError **)error {
    SGShaderDefinition *definition = [self definitionForIdentifier:identifier];
    if (!definition || definition.builtIn) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorInvalidManifest
                                           userInfo:@{NSLocalizedDescriptionKey: @"Only imported shaders can be removed."}];
        return NO;
    }
    if (![SGShaderDefinition isValidIdentifier:identifier]) return NO;
    NSURL *file = [self.customDirectory URLByAppendingPathComponent:[identifier stringByAppendingString:@".json"] isDirectory:NO];
    NSError *removeError = nil;
    if (![NSFileManager.defaultManager removeItemAtURL:file error:&removeError]) {
        if (error) *error = removeError;
        return NO;
    }
    NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:([NSUserDefaults.standardUserDefaults dictionaryForKey:kOverridesKey] ?: @{})];
    [all removeObjectForKey:identifier];
    [NSUserDefaults.standardUserDefaults setObject:all forKey:kOverridesKey];
    NSMutableArray *favorites = [NSMutableArray arrayWithArray:[self favorites]];
    [favorites removeObject:identifier];
    [NSUserDefaults.standardUserDefaults setObject:favorites forKey:kFavoritesKey];
    if ([[NSUserDefaults.standardUserDefaults stringForKey:SGKeyShaderSelected] isEqualToString:identifier]) {
        [NSUserDefaults.standardUserDefaults setObject:self.builtInShaders.firstObject.identifier forKey:SGKeyShaderSelected];
    }
    [self reload];
    [self notifyChanged];
    return YES;
}

- (NSData *)exportDataForIdentifier:(NSString *)identifier error:(NSError **)error {
    SGShaderDefinition *definition = [self definitionForIdentifier:identifier];
    if (!definition) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorInvalidManifest
                                           userInfo:@{NSLocalizedDescriptionKey: @"No such shader to export."}];
        return nil;
    }
    return [definition manifestDataWithError:error];
}

@end
