# Phase 15 Build Blockers

The source contract remains blocked because 67 of the 77 Chroma 1.2 records do not have the exact allowed status. The buckets are 10 missing-source, 10 authorization-blocked, 36 incomplete Spotium implementations, 5 reconstructable-but-not-built, 5 unknown, and 1 Vitrine-reusable external module. Ten records pass. No source-built candidate IPA was supplied, so `candidate.ipa` is also BLOCKED.

The Downloads ZIP does not resolve either blocker. It is a binary patch kit with four dylibs, binary icon resources, an appex and metadata. It has no source tree, headers, build files, or dependency declarations for the feature records. Its 1.2.0/9.2.4 metadata matches the target, so this is not a simple version or path mismatch.

No safe project-side correction was identified or made. The smallest legitimate next dependency is an authorized, buildable Chroma 1.2.0-compatible source kit or separately authorized source implementations/assets, plus a source-built candidate IPA that passes the existing verifier.
