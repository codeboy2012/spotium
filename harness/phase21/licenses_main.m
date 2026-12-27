// Host checks for the in-app licence catalogue: every embedded text is byte-for-byte the tracked
// licence file, the catalogue has no empty or missing entries, and every new string is localized in
// all ten app languages.
#import <Foundation/Foundation.h>
#import <CommonCrypto/CommonDigest.h>
#import "Shared/Legal/SGLicenseCatalog.h"
#import "Shared/Legal/SGLicenseTexts.h"
#import "Shared/Localization/SGLocalization.h"

static int failures = 0;
#define CHECK(cond, ...) do { \
    NSString *message = [NSString stringWithFormat:__VA_ARGS__]; \
    if (!(cond)) { failures++; fprintf(stderr, "FAIL: %s\n", message.UTF8String); } \
    else { printf("ok: %s\n", message.UTF8String); } \
} while (0)

static NSString *fileAt(NSString *root, NSString *relative) {
    NSString *path = [root stringByAppendingPathComponent:relative];
    NSError *error = nil;
    NSString *text = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&error];
    if (!text) fprintf(stderr, "could not read %s: %s\n", path.UTF8String, error.description.UTF8String);
    return text;
}

static NSString *sha256(NSString *text) {
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [hex appendFormat:@"%02x", digest[i]];
    return hex;
}

static void checkText(NSString *name, NSString *embedded, NSString *relative, NSString *root) {
    NSString *file = fileAt(root, relative);
    CHECK(file.length > 0, @"%@ source file exists (%@)", name, relative);
    CHECK(embedded.length == file.length, @"%@ length matches %@ (%lu == %lu)", name, relative,
          (unsigned long)embedded.length, (unsigned long)file.length);
    CHECK([embedded isEqualToString:file], @"%@ is byte-for-byte %@", name, relative);
    if ([embedded isEqualToString:file]) {
        CHECK([sha256(embedded) isEqualToString:sha256(file)], @"%@ SHA-256 matches %@ (%@)", name, relative, sha256(file));
    }
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "usage: licenses_main <repo-root>\n");
            return 2;
        }
        NSString *root = [NSString stringWithUTF8String:argv[1]];
        NSArray<SGLicenseDocument *> *docs = SGLicenseDocuments();
        CHECK(docs.count == 7, @"seven licence documents listed (got %lu)", (unsigned long)docs.count);
        NSArray<NSString *> *ids = @[@"spotium", @"pixie", @"eeveespotify", @"libbs2b", @"wdl", @"stb_vorbis", @"cloudflare-tunnel"];
        for (NSUInteger i = 0; i < docs.count && i < ids.count; i++) {
            SGLicenseDocument *doc = docs[i];
            CHECK([doc.identifier isEqualToString:ids[i]], @"document %lu is %@ (got %@)", (unsigned long)i, ids[i], doc.identifier);
            CHECK(doc.name.length > 0 && doc.subtitleKey.length > 0 && doc.licenseName.length > 0 && doc.text.length > 0,
                  @"%@ has name, subtitle key, licence name and text", doc.identifier);
            CHECK(SGLicenseDocumentForIdentifier(doc.identifier) == doc, @"lookup by identifier returns %@", doc.identifier);
        }
        CHECK(SGLicenseDocumentForIdentifier(@"missing") == nil, @"unknown identifier returns nil");
        CHECK(SGLicenseDocumentForIdentifier(@"") == nil, @"empty identifier returns nil");
        CHECK(SGLicenseDocumentForIdentifier(nil) == nil, @"nil identifier returns nil");

        NSString *gpl = fileAt(root, @"LICENSE");
        NSString *pixie = fileAt(root, @"vendor/vitrine-pixie/LICENSE");
        NSString *bs2b = fileAt(root, @"vendor/audio/libbs2b/COPYING");
        NSString *wdl = fileAt(root, @"vendor/audio/wdl/LICENSE");
        NSString *stb = fileAt(root, @"vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md");
        NSString *cfMIT = fileAt(root, @"vendor/cloudflare-tunnel/upstream/LICENSE-MIT");
        NSString *cfApache = fileAt(root, @"vendor/cloudflare-tunnel/upstream/LICENSE-APACHE");
        checkText(@"SGLicenseTextGPLv3", SGLicenseTextGPLv3, @"LICENSE", root);
        checkText(@"SGLicenseTextLibbs2b", SGLicenseTextLibbs2b, @"vendor/audio/libbs2b/COPYING", root);
        checkText(@"SGLicenseTextWDL", SGLicenseTextWDL, @"vendor/audio/wdl/LICENSE", root);
        checkText(@"SGLicenseTextStbVorbis", SGLicenseTextStbVorbis, @"vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md", root);
        checkText(@"SGLicenseTextCloudflareMIT", SGLicenseTextCloudflareMIT, @"vendor/cloudflare-tunnel/upstream/LICENSE-MIT", root);
        checkText(@"SGLicenseTextCloudflareApache", SGLicenseTextCloudflareApache, @"vendor/cloudflare-tunnel/upstream/LICENSE-APACHE", root);
        CHECK(pixie.length > 0 && pixie.length == gpl.length, @"pixie GPL text matches the project GPL file length (%lu/%lu)",
              (unsigned long)pixie.length, (unsigned long)gpl.length);
        CHECK([pixie isEqualToString:gpl], @"pixie licence text equals GPL-3.0 text");
        CHECK(bs2b.length > 0 && wdl.length > 0 && stb.length > 0 && cfMIT.length > 0 && cfApache.length > 0,
              @"all tracked licence files have text");

        CHECK([docs[0].text isEqualToString:SGLicenseTextGPLv3], @"Spotium entry shows the full GPL-3.0 text");
        CHECK([docs[1].text isEqualToString:SGLicenseTextGPLv3], @"Pixie entry shows the full GPL-3.0 text");
        CHECK([docs[2].name isEqualToString:@"EeveeSpotify"], @"EeveeSpotify entry uses its component name");
        CHECK([docs[2].licenseName isEqualToString:@"GPL-3.0"], @"EeveeSpotify entry names GPL-3.0");
        CHECK([docs[2].subtitleKey isEqualToString:@"licenses.eevee_subtitle"], @"EeveeSpotify entry uses its localized subtitle");
        CHECK([docs[2].text isEqualToString:SGLicenseTextGPLv3], @"EeveeSpotify entry shows the full GPL-3.0 text");
        CHECK([docs[3].text isEqualToString:SGLicenseTextLibbs2b], @"libbs2b entry shows the full MIT text");
        CHECK([docs[4].text isEqualToString:SGLicenseTextWDL], @"WDL entry shows the full zlib text");
        CHECK([docs[5].text isEqualToString:SGLicenseTextStbVorbis], @"stb_vorbis entry shows the full notice");
        NSString *combinedCloudflare = [SGLicenseTextCloudflareMIT stringByAppendingFormat:@"\n\n%@", SGLicenseTextCloudflareApache];
        CHECK([docs[6].text isEqualToString:combinedCloudflare], @"Cloudflare entry shows both MIT and Apache texts");
        CHECK([docs[0].text containsString:@"GNU GENERAL PUBLIC LICENSE"], @"GPL text carries the licence heading");
        CHECK([docs[2].text containsString:@"GNU GENERAL PUBLIC LICENSE"], @"EeveeSpotify entry shows the GPL-3.0 notice");
        CHECK([docs[3].text containsString:@"MIT"], @"libbs2b text names MIT");
        CHECK([docs[4].text containsString:@"zlib"], @"WDL text names zlib");
        CHECK([docs[6].text containsString:@"Apache License"], @"Cloudflare text includes Apache License");
        CHECK([docs[6].text containsString:@"Permission is hereby granted"], @"Cloudflare text includes MIT permission");

        NSMutableArray<NSString *> *codes = [NSMutableArray array];
        for (NSString *code in SGAppLanguageCodes()) if (![code isEqualToString:@"auto"]) [codes addObject:code];
        CHECK(codes.count == 10, @"ten app language codes (%lu)", (unsigned long)codes.count);
        NSArray<NSString *> *keys = @[@"licenses.intro", @"licenses.third_party", @"licenses.footer",
                                      @"licenses.mod_subtitle", @"licenses.pixie_subtitle", @"licenses.eevee_subtitle",
                                      @"licenses.bs2b_subtitle", @"licenses.wdl_subtitle", @"licenses.stb_subtitle",
                                      @"licenses.tunnel_subtitle", @"settings.dependent_hint"];
        NSArray<NSString *> *allKeys = SGLocalizationKeys();
        for (NSString *key in keys) {
            CHECK([allKeys containsObject:key], @"localization table contains %@", key);
            for (NSString *code in codes) {
                NSString *value = SGLocalizedForCode(key, code);
                CHECK(value.length > 0 && ![value isEqualToString:key], @"%@ has a %@ string (%@)", key, code, value);
            }
            if ([key isEqualToString:@"settings.dependent_hint"]) {
                for (NSString *code in codes) {
                    CHECK([SGLocalizedForCode(key, code) containsString:@"%@"], @"settings.dependent_hint keeps %% in %@", code);
                }
            }
        }
        for (NSString *key in keys) {
            for (SGLicenseDocument *doc in docs) if ([doc.subtitleKey isEqualToString:key]) {
                for (NSString *code in codes) {
                    NSString *value = SGLocalizedForCode(key, code);
                    CHECK(value.length > 0 && ![value isEqualToString:key], @"%@ subtitle localizes in %@", doc.identifier, code);
                }
            }
        }
        NSString *hint = SGLocalizedForCode(@"settings.dependent_hint", @"en");
        NSString *formatted = [NSString stringWithFormat:hint, @"Pairing mode"];
        CHECK([formatted isEqualToString:@"Turn on Pairing mode to change this setting."], @"hint formats the parent switch name (%@)", formatted);

        printf("licenses tests: %d failures\n", failures);
        return failures ? 1 : 0;
    }
}
