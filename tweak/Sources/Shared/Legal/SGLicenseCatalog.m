#import "SGLicenseCatalog.h"
#import "SGLicenseTexts.h"

@interface SGLicenseDocument ()
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *subtitleKey;
@property (nonatomic, copy) NSString *licenseName;
@property (nonatomic, copy) NSString *text;
@end

@implementation SGLicenseDocument
@end

static SGLicenseDocument *document(NSString *identifier, NSString *name, NSString *subtitleKey,
                                   NSString *licenseName, NSString *text) {
    SGLicenseDocument *doc = [SGLicenseDocument new];
    doc.identifier = identifier;
    doc.name = name;
    doc.subtitleKey = subtitleKey;
    doc.licenseName = licenseName;
    doc.text = text;
    return doc;
}

NSArray<SGLicenseDocument *> *SGLicenseDocuments(void) {
    static NSArray<SGLicenseDocument *> *documents;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // The order is the display order: Spotium first, then the components it includes. Texts are
        // verbatim from LICENSE, vendor/audio/libbs2b/COPYING, vendor/audio/wdl/LICENSE,
        // vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md and the Cloudflare tunnel's
        // upstream LICENSE-MIT / LICENSE-APACHE files (see SGLicenseTexts.m and the generator).
        // EeveeSpotify lineage uses the same GPL-3.0 text as the root LICENSE.
        documents = @[
            document(@"spotium", @"Spotium", @"licenses.mod_subtitle", @"GPL-3.0", SGLicenseTextGPLv3),
            document(@"pixie", @"Pixie Download Manager 1.5 (Vitrine-Pixie)", @"licenses.pixie_subtitle",
                     @"GPL-3.0", SGLicenseTextGPLv3),
            document(@"eeveespotify", @"EeveeSpotify", @"licenses.eevee_subtitle",
                     @"GPL-3.0", SGLicenseTextGPLv3),
            document(@"libbs2b", @"libbs2b", @"licenses.bs2b_subtitle", @"MIT", SGLicenseTextLibbs2b),
            document(@"wdl", @"WDL EEL2 (Liveprog)", @"licenses.wdl_subtitle", @"Zlib", SGLicenseTextWDL),
            document(@"stb_vorbis", @"stb_vorbis", @"licenses.stb_subtitle", @"MIT", SGLicenseTextStbVorbis),
            document(@"cloudflare-tunnel", @"Cloudflare Quick Tunnel", @"licenses.tunnel_subtitle",
                     @"MIT OR Apache-2.0", [SGLicenseTextCloudflareMIT stringByAppendingFormat:@"\n\n%@", SGLicenseTextCloudflareApache]),
        ];
    });
    return documents;
}

SGLicenseDocument *SGLicenseDocumentForIdentifier(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || !identifier.length) return nil;
    for (SGLicenseDocument *doc in SGLicenseDocuments()) {
        if ([doc.identifier isEqualToString:identifier]) return doc;
    }
    return nil;
}
