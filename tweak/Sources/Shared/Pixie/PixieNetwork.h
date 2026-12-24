// Remote-config rewriting needed by Pixie's Offline Backup patch, adapted from Vitrine's
// Shared/AdBlock/Premium.m SGForceRemoteBool (GPL-3.0; see vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md).
#import <Foundation/Foundation.h>

// Forces core-offline.offline_playable_cache to true in a ResolveResponse body, adding the
// assigned value when the server did not send it. Returns nil when the body is not a message.
NSData *SGPixieForceOfflineBackup(NSData *body);
