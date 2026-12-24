// Pure, host-testable parsing rules for GitHub Releases metadata and release-note changelogs.
// Update.m owns networking, caching and UI; this file decides what may be treated as a stable
// release, how versions compare, and how release notes become rows.
#import <Foundation/Foundation.h>

// YES only when candidate is a newer stable numeric version than current. Pre-release suffixes
// ("-beta.1", "-dev.2") are never newer stable versions and return NO.
FOUNDATION_EXPORT BOOL SGUpdateVersionIsNewer(NSString *candidate, NSString *current);

// YES when a tag names a stable numeric release (optional leading v, digits and dots only).
// Tags with -beta, -dev, -rc, +build or any other suffix are rejected.
FOUNDATION_EXPORT BOOL SGUpdateTagIsStable(NSString *tag);

// Parses a GitHub /releases JSON response. Returns nil for invalid JSON/shape or a non-array;
// returns an array (possibly empty) for a valid reply. Drafts, pre-releases and pre-release tags
// are filtered out before sorting newest first. Each entry has version, notes, date, url and
// download (empty when the release has no usable asset URL).
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateParseReleases(NSData *data);

// Parses a release body into change dictionaries with kind, text and url keys.
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateParseChanges(NSString *body);
/// User-facing failure text for a non-200 release-list response.
FOUNDATION_EXPORT NSString *SGUpdateFailureMessage(NSInteger status);
/// Cache key namespace for checked time and stored releases. Development preview builds read and
/// write their own keys so they never display releases cached by a production/PwEevee build.
FOUNDATION_EXPORT NSString *SGUpdateCacheKey(NSString *suffix);
