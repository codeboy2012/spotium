# Workflow: code, test and configuration changes

Use for normal source, harness, script or configuration work (not release policy changes, which
also need [releases.md](releases.md)).

1. **Inspect state.** Record `git status --short --branch`, `git rev-parse HEAD` and
   `git remote -v`. Read the files you will touch and the relevant detailed docs listed in
   [sensitive-subsystems.md](../references/sensitive-subsystems.md).
2. **Choose the smallest change.** Edit existing files first. Do not refactor unrelated code,
   rename keys, or mix look changes. If UI work is involved, remember that only one look runs at
   launch; a Native change must not alter Redesigned and vice versa.
3. **Keep architecture gates intact.**
   - `Core <- Settings <- Shared <- Native | Redesigned <- App`; run `sh scripts/check-layers.sh`.
   - `%ctor` gates for Native/Redesigned; `SGPrefs` helpers and restart notes.
   - No new hardcoded Spotify class/selector assumptions without tree or binary evidence; guard
     missing classes and fail soft.
4. **Test the behaviour where it can be tested.**
   - Pure model/parser/store logic → add or extend a host harness under `harness/` (Foundation
     compiled for macOS).
   - UI/format logic → use the existing iOS Simulator harness if practical
     ([simulator-media procedure](../procedures/simulator-media.md) for build patterns).
   - Keep tests honest: no skipped or weakened assertions; report pre-existing failures
     separately.
5. **Update docs and data when needed.**
   - Settings, paths, commands or claims changed → update the human page in `docs/` and/or the
     detailed page in `docs/detailed/`.
   - Feature status changed → update the authoritative disposition data and regenerate the matrix
     (`python3 scripts/generate-feature-matrix.py`), never edit the matrix by hand, and never set
     `implemented_verified` without recorded device evidence.
   - New preference key → document it in `docs/guides/settings-reference.md`.
6. **Check.** Run the focused test(s), `sh scripts/check-layers.sh` for tweak changes, and for
   docs `python3 scripts/validate-docs.py` plus `python3 scripts/branding-audit.py --quiet`.
   Inspect `git diff --stat` and the full diff of your files.
7. **Report.** Summarize changes, exact commands and results, unverified areas and anything you
   could not run. Commit or push only when asked, and only to `spotium`.
