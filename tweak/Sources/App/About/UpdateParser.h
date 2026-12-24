// Pure, host-testable parsing and validation rules for GitHub Releases metadata and release-note
// changelogs. Update.m owns networking, caching and UI; this file decides what may be treated as an
// update in each channel and how versions compare.
//
// Two strictly isolated policies exist:
//   * production: only valid stable releases, drafts and pre-releases rejected; the existing
//     production endpoint/cache/version comparison stay in use.
//   * development-preview (compiled only with SG_DEVELOPMENT_PREVIEW=1): only an explicitly marked
//     Spotium development pre-release from codeboy2012/spotium with a single, fully validated
//     expected IPA asset is accepted. Stable releases, drafts, malformed metadata, arbitrary
//     repositories and non-GitHub URLs are rejected. Preview builds have their own cache keys,
//     version comparison and persisted notice state.
#import <Foundation/Foundation.h>

// Explicit channel policy names. The compiled preview build selects the development-preview policy;
// every other build selects production (testing/unknown channels still fail closed in UpdateChannel).
FOUNDATION_EXPORT NSString *const SGUpdatePolicyProduction;
FOUNDATION_EXPORT NSString *const SGUpdatePolicyDevelopmentPreview;

// The exact visible marker a preview release body must contain. Empty in production builds (the
// preview parser and its repository constants are compiled only into development-preview builds).
FOUNDATION_EXPORT NSString *const SGUpdatePreviewMarker;

// Largest acceptable preview IPA asset. The current development IPA is about 150 MB.
#define SGUpdatePreviewMaxIPABytes (512ULL * 1024ULL * 1024ULL)

// Production rules: stable numeric versions only. Pre-release suffixes ("-beta.1", "-dev.2") are
// never newer stable versions and return NO.
FOUNDATION_EXPORT BOOL SGUpdateVersionIsNewer(NSString *candidate, NSString *current);
// YES when a tag names a stable numeric release (optional leading v, digits and dots only).
FOUNDATION_EXPORT BOOL SGUpdateTagIsStable(NSString *tag);

// Development-preview rules. Tags are v<major>.<minor>.<patch>-dev.<n>-preview with n > 0; the
// version string is <major>.<minor>.<patch>-dev.<n> (for example 3.6.2-dev.1). The expected asset is
// Spotium-<version>-unstable.ipa.
FOUNDATION_EXPORT BOOL SGUpdatePreviewTagIsValid(NSString *tag);
FOUNDATION_EXPORT NSString *SGUpdatePreviewVersionFromTag(NSString *tag);
FOUNDATION_EXPORT BOOL SGUpdatePreviewVersionStringIsValid(NSString *version);
FOUNDATION_EXPORT NSString *SGUpdatePreviewExpectedAssetName(NSString *tag);
FOUNDATION_EXPORT BOOL SGUpdatePreviewVersionIsNewer(NSString *candidate, NSString *current);
FOUNDATION_EXPORT NSString *SGUpdatePreviewExpectedDownloadURL(NSString *tag, NSString *assetName);
FOUNDATION_EXPORT BOOL SGUpdatePreviewDownloadURLIsValid(NSString *url, NSString *version);
// Validates name, state, size, content type, sha256 digest, repository download URL and optional
// API asset URL for the single expected IPA asset of `tag`.
FOUNDATION_EXPORT BOOL SGUpdatePreviewAssetIsValid(NSDictionary *asset, NSString *tag);

// Parses a GitHub /releases JSON response for an explicit policy. Returns nil for invalid JSON/shape
// or a non-array. For production the result may be empty; drafts, pre-releases and pre-release tags
// are filtered out before sorting newest first. For development-preview only fully valid, marked
// preview releases with the expected IPA asset are returned, newest preview first. Each entry has
// version, notes, date, url, download, channel and isDevelopmentPreview. `diagnostics` (optional)
// receives one dictionary per input release with tag_name, version, valid, offered, reason and,
// for valid preview tags, expectedAsset.
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateParseReleasesForPolicy(NSData *data, NSString *policy,
                                                                         NSMutableArray<NSDictionary *> *diagnostics);
// Compiled channel wrapper used by Update.m and the live parser CLI.
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateParseReleases(NSData *data);

// Handles a complete HTTP outcome: only HTTP 200 with valid JSON yields releases; any other status
// (including 0 for transport failure), HTTP 403/429, 404, malformed JSON and network failure yield
// nil and set a user-facing failure message.
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateResponseReleases(NSInteger status, NSData *data, NSString *policy,
                                                                    NSString **failure);
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateHandleResponse(NSInteger status, NSData *data, NSString **failure);
// User-facing failure text for a non-200 release-list response.
FOUNDATION_EXPORT NSString *SGUpdateFailureMessage(NSInteger status);

// Cache/state key namespace for checked time, stored releases and update-notice state. Development
// preview builds read and write only their own keys so production state never leaks either way.
FOUNDATION_EXPORT NSString *SGUpdateCacheKey(NSString *suffix);
// Validates a cached release entry for a policy. Production accepts legacy production entries (no
// channel fields) and rejects preview-marked entries; preview requires the explicit preview channel
// marker, a valid preview version and the expected GitHub preview download URL. Preview policy
// always fails closed in a production build.
FOUNDATION_EXPORT BOOL SGUpdateCacheEntryBelongsToPolicy(NSDictionary *entry, NSString *policy);

// The policy selected at compile time ("development-preview" only when SG_DEVELOPMENT_PREVIEW=1,
// otherwise "production"), the current preview version (SG_VERSION plus the preview build number)
// and the user-facing update label. A preview label always says unstable development preview.
FOUNDATION_EXPORT NSString *SGUpdatePolicyForBuild(void);
FOUNDATION_EXPORT NSString *SGUpdateCurrentPreviewVersion(void);
FOUNDATION_EXPORT NSString *SGUpdateReleaseLabel(NSString *version, BOOL developmentPreview);

// Parses a release body into change dictionaries with kind, text and url keys.
FOUNDATION_EXPORT NSArray<NSDictionary *> *SGUpdateParseChanges(NSString *body);
