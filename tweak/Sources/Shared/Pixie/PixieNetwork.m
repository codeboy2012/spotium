// Remote-config rewriting needed by Pixie's Offline Backup patch. Adapted from Vitrine's
// Shared/AdBlock/Premium.m SGForceRemoteBool (GPL-3.0; Vitrine contributors; see
// vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md). Only the core-offline flag is forced; no other
// remote-config value is changed.
#import "PixieNetwork.h"
#import "Shared/Lyrics/Protobuf.h"

static NSData *boolValue(BOOL on) {
    return on ? SGPBSerialize(@[SGPBVarint(1, 1)]) : [NSData data];
}

static void setValue(NSMutableArray<SGPBField *> *value, SGPBField *replacement) {
    [value filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(SGPBField *field, NSDictionary *bindings) {
        return field.number < 3 || field.number > 5;
    }]];
    [value addObject:replacement];
}

// 9.2+: remote-config-resolver/v3/configuration returns a bare ResolveResponse:
//   ResolveResponse { 1: ResolveConfiguration { 3: repeated AssignedValue } }
//   AssignedValue { 1: identifier { 1: scope, 2: name }, 3: bool, 4: int, 5: string }
// The existing entry is replaced in place, or one is added, and every other field is left alone.
NSData *SGPixieForceOfflineBackup(NSData *body) {
    if (!body.length) return nil;
    return SGPBEdit(body, @[@1], ^NSData *(NSData *configuration) {
        NSMutableArray<SGPBField *> *fields = SGPBParse(configuration);
        if (!fields) return nil;
        BOOL found = NO;
        for (SGPBField *field in fields) {
            if (field.number != 3 || field.wire != 2) continue;
            NSMutableArray<SGPBField *> *value = SGPBParse(field.payload);
            SGPBField *identifier = value ? SGPBFirst(value, 1) : nil;
            NSArray<SGPBField *> *parts = identifier && identifier.wire == 2 ? SGPBParse(identifier.payload) : nil;
            if (![SGPBText(SGPBFirst(parts, 1)) isEqualToString:@"core-offline"] ||
                ![SGPBText(SGPBFirst(parts, 2)) isEqualToString:@"offline_playable_cache"]) continue;
            setValue(value, SGPBBytes(3, boolValue(YES)));
            field.payload = SGPBSerialize(value);
            found = YES;
        }
        if (!found) {
            NSData *identifier = SGPBSerialize(@[SGPBString(1, @"core-offline"), SGPBString(2, @"offline_playable_cache")]);
            [fields addObject:SGPBBytes(3, SGPBSerialize(@[SGPBBytes(1, identifier), SGPBBytes(3, boolValue(YES))]))];
        }
        return SGPBSerialize(fields);
    });
}
