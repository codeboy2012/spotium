// Clean shared links hooks: clean Spotify links put on the pasteboard or passed to the share sheet
// while SGKeyCleanLinks is on (unset means on). The pasteboard is hooked on _UIConcretePasteboard,
// the class UIKit hands out and whose setters override UIPasteboard's; hooking UIPasteboard itself
// does not catch Spotify's writes. Clean-room implementation from observed behavior.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Privacy.h"
#import "CleanLinks.h"

static BOOL SGCleanLinksEnabled(void) {
    return SGEnabled(SGKeyCleanLinks);
}

static NSArray *SGCleanLinkPasteboardItems(NSArray *items) {
    if (![items isKindOfClass:NSArray.class] || !items.count) return items;
    NSMutableArray *result = [NSMutableArray arrayWithCapacity:items.count];
    BOOL changed = NO;
    for (id item in items) {
        id cleaned = [item isKindOfClass:NSDictionary.class] ? SGCleanLinkItem(item) : SGCleanLinkObject(item);
        if (cleaned != item) changed = YES;
        [result addObject:cleaned ?: item];
    }
    return changed ? [result copy] : items;
}

%hook _UIConcretePasteboard
- (void)setString:(NSString *)string {
    %orig(SGCleanLinksEnabled() ? SGCleanLinksInText(string) : string);
}
- (void)setStrings:(NSArray<NSString *> *)strings {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkObjects(strings) : strings);
}
- (void)setURL:(NSURL *)url {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkURL(url) : url);
}
- (void)setURLs:(NSArray<NSURL *> *)urls {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkObjects(urls) : urls);
}
- (void)setObjects:(NSArray *)objects {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkObjects(objects) : objects);
}
- (void)setObjects:(NSArray *)objects localOnly:(BOOL)localOnly expirationDate:(NSDate *)date {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkObjects(objects) : objects, localOnly, date);
}
- (void)setObjects:(NSArray *)objects options:(NSDictionary *)options {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkObjects(objects) : objects, options);
}
- (void)setItems:(NSArray<NSDictionary *> *)items {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkPasteboardItems(items) : items);
}
- (void)setItems:(NSArray<NSDictionary *> *)items options:(NSDictionary *)options {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkPasteboardItems(items) : items, options);
}
- (void)addItems:(NSArray<NSDictionary *> *)items {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkPasteboardItems(items) : items);
}
- (void)setValue:(id)value forPasteboardType:(NSString *)type {
    id cleaned = value;
    if (SGCleanLinksEnabled() && [type isKindOfClass:NSString.class]) {
        if ([value isKindOfClass:NSData.class]) cleaned = SGCleanLinkData(value, type);
        else if (SGCleanLinkIsTextType(type)) cleaned = SGCleanLinkObject(value);
    }
    %orig(cleaned, type);
}
- (void)setData:(NSData *)data forPasteboardType:(NSString *)type {
    %orig(SGCleanLinksEnabled() ? SGCleanLinkData(data, type) : data, type);
}
%end

#pragma mark - share sheet items

// Adds a replacement for a method on cls that cleans the object the original returns. Each source
// class is handled once; inherited implementations are added as a method on cls so other classes
// sharing the superclass are not affected.
static void SGCleanLinksReplaceReturn(Class cls, SEL selector, id (^makeBlock)(IMP original)) {
    Method inherited = class_getInstanceMethod(cls, selector);
    if (!inherited) return;
    IMP original = NULL;
    Method own = NULL;
    unsigned int count = 0;
    Method *list = class_copyMethodList(cls, &count);
    for (unsigned int i = 0; i < count; i++) {
        if (method_getName(list[i]) == selector) {
            own = list[i];
            break;
        }
    }
    free(list);
    if (own) original = method_getImplementation(own);
    else {
        Class parent = class_getSuperclass(cls);
        if (parent) original = class_getMethodImplementation(parent, selector);
    }
    if (!original) return;
    IMP replacement = imp_implementationWithBlock(makeBlock(original));
    if (!replacement) return;
    if (own) method_setImplementation(own, replacement);
    else class_addMethod(cls, selector, replacement, method_getTypeEncoding(inherited));
}

static void SGCleanLinksPrepareSource(id item) {
    static NSMutableSet<NSString *> *handled;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ handled = [NSMutableSet set]; });
    Class cls = object_getClass(item);
    if (!cls) return;
    NSString *key = NSStringFromClass(cls);
    @synchronized (handled) {
        if ([handled containsObject:key]) return;
        [handled addObject:key];
    }
    SEL itemSelector = @selector(activityViewController:itemForActivityType:);
    SGCleanLinksReplaceReturn(cls, itemSelector, ^id(IMP original) {
        return ^id(id me, UIActivityViewController *sheet, UIActivityType type) {
            id value = ((id (*)(id, SEL, UIActivityViewController *, UIActivityType))original)(me, itemSelector, sheet, type);
            return SGCleanLinksEnabled() ? SGCleanLinkObject(value) : value;
        };
    });
    if ([item isKindOfClass:UIActivityItemProvider.class]) {
        SEL providerItem = @selector(item);
        SGCleanLinksReplaceReturn(cls, providerItem, ^id(IMP original) {
            return ^id(id me) {
                id value = ((id (*)(id, SEL))original)(me, providerItem);
                return SGCleanLinksEnabled() ? SGCleanLinkObject(value) : value;
            };
        });
    }
    SGLog(@"privacy: cleaning shared items from %@", key);
}

%hook UIActivityViewController
- (instancetype)initWithActivityItems:(NSArray *)items applicationActivities:(NSArray<UIActivity *> *)activities {
    if (!SGCleanLinksEnabled() || ![items isKindOfClass:NSArray.class]) return %orig;
    NSMutableArray *prepared = [NSMutableArray arrayWithCapacity:items.count];
    for (id item in items) {
        if ([item isKindOfClass:NSString.class] || [item isKindOfClass:NSURL.class]) {
            [prepared addObject:SGCleanLinkObject(item) ?: item];
            continue;
        }
        if ([item conformsToProtocol:@protocol(UIActivityItemSource)]) SGCleanLinksPrepareSource(item);
        [prepared addObject:item];
    }
    return %orig(prepared, activities);
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"_UIConcretePasteboard"]);
}
