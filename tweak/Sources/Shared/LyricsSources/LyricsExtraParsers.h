// Pure parsers for the Genius, PetitLyrics, QQ Music and KuGou sources. Kept separate from the
// network providers so the same code runs in the tweak and in host/simulator checks without network
// access. Genius/PetitLyrics parsers are independent implementations; the shared title/artist match
// helpers, YRC/KRC piece parsing and KRC unpacking are adapted for Spotium from Glassify (GPL-3.0;
// MVTTSUN/glassify contributors), Shared/LyricsSources/QQMusic.m, NetEase.m and KuGou.m at commit
// 9b72b51 (2026-10-11). LrcLib.m's shared SGLyricsLRCResult wrapper carries the same GPL-3.0
// provenance.
#import <Foundation/Foundation.h>
#import "Shared/Lyrics/Lyrics.h"

// Folded, lowercase, alphanumeric-space form used for title and artist matching.
NSString *SGLyricsMatchText(NSString *text);

// QQ Music/KuGou matching keys: lowercased without spaces, punctuation or symbols (including
// ideographic and fullwidth forms). The lead artist drops a featured credit ("A feat. B" is A).
NSString *SGLyricsMatchKey(NSString *text);
NSString *SGLyricsLeadArtist(NSString *artist);
// YES when either normalized name contains the other, with featured artists left out.
BOOL SGLyricsSameArtist(NSString *credited, NSString *artist);

// NetEase YRC (krc NO) or KuGou KRC (krc YES) piece-timed lines, nil when none are found.
NSArray<SGKaraokeLine *> *SGLyricsPieceLines(NSString *body, BOOL krc);
// KuGou download base64 content -> KRC word-timed lines, nil when it is not KRC or has no timed line.
NSArray<SGKaraokeLine *> *SGKuGouLines(NSString *content);

// Genius search JSON -> the best matching song id, or nil. Accepts both the website search shape
// (response.sections[].hits[].result) and response.hits[].
NSString *SGGeniusSongID(id root, NSString *title, NSString *artist);
// Genius embed.js script -> lyric rows (section labels dropped, HTML entities decoded), or nil.
NSArray<NSString *> *SGGeniusEmbedRows(NSString *script);
// YES when a Genius reply is a Cloudflare/browser challenge page, not JSON, a lyric embed or lyrics.
BOOL SGGeniusChallengePage(NSString *text);

// PetitLyrics search/detail XML -> song dictionaries, or nil unless status is 00000000 and the
// document has no DOCTYPE/external entities.
NSArray<NSDictionary<NSString *, NSString *> *> *SGPetitLyricsSongs(NSData *xml);
// PetitLyrics MHDROBJT/MLRCOBJT timing sheet -> line starts in milliseconds, or nil.
NSArray<NSNumber *> *SGPetitLyricsLineStarts(NSData *sheet);
