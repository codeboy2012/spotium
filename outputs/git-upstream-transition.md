# Spotium v4 — Git remotes, ancestry, and upstream transition proposal

Date: 21 December 2026. **No commit, merge, branch rewrite, tag change, or push was performed.** Only non-destructive remote configuration and a read-only fetch were done. Working-tree changes were preserved.

## 1. Repository state found

Local repository: `/Users/codeboy2012/Documents/Spotium` (existing repo, not re-initialized).

| Item | State |
|---|---|
| Local branch | `main` at `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (`Merge pull request #248 from skopevoj/docs/readme-1.2`, 2026-12-03) |
| Original upstream | `https://github.com/skopevoj/spoti.pw.git` (Chroma/spoti.pw) |
| Local `main` ancestry | 7 commits unique vs PwEevee main; 281 commits behind PwEevee main; merge base `f0fd8efd996719b8cf70adb3553be5c687af6b8e` (v0.22.0) |
| PwEevee (`codeboy2012/PwEevee`) | public, default branch `main`, HEAD `2c8494ce1bc66baac672149524b42986f4b8ea6e` (“Update README to reflect project name change to Spotium”, 2026-12-20); second branch `cla-signatures`; tags through `v3.6.2` (`cb99c41…`) |
| Spotium (`codeboy2012/Spotium`) | GitHub API returns 404; `GIT_TERMINAL_PROMPT=0 git ls-remote https://github.com/codeboy2012/Spotium.git` returns “remote: Repository not found.” It may not exist yet or may be private; no token/`gh` CLI is available here. |
| Worktree | 286 status entries: 285 pre-existing (76 modified tracked, 154 deleted — mostly pre-existing `.agents/skills` and `.claude/skills`; plus `.github/FUNDING.yml`, `.signing.env.example`, `CLAUDE.md`, `harness/donate`, `ipa/.gitkeep`, two old `tweak/Sources` files — and 55 untracked) plus this pass's new untracked `outputs/` directory. Includes pre-existing unrelated `CLA.md`/`README.md` modifications and untracked `COMMERCIAL-USE.md`; all preserved. |
| Existing tags | 13 local tags (through v1.2.0 Chroma history); untouched. |

Important content difference: local `main` is the Chroma/spoti.pw-derived **Spotium implementation** (this workspace; uncommitted work on top of `031be5d`). PwEevee `main` is the separate **PwEevee** project (EeveeSpotify-inside architecture, 281 commits after the shared v0.22.0 base, v3.6.2 release, landing/site, etc., with 1,051 files different from local). PwEevee's README announces that starting with v4 PwEevee will be renamed to Spotium and is an authorized successor project. The two histories are not unrelated: both descend from `f0fd8ef` (v0.22.0), but they diverged extensively.

## 2. Remotes configured now (non-destructive)

Existing `origin` (skopevoj/spoti.pw) was renamed to `upstream` so no remote named `origin` misleadingly points at Chroma. Local `main` now tracks `upstream/main`; all previous upstream remote-tracking branches were preserved under `upstream/*`.

Added both requested repositories as explicitly named remotes:

| Remote | URL | Fetch state |
|---|---|---|
| `pweevee` | `https://github.com/codeboy2012/PwEevee.git` | fetched `main` only into `refs/remotes/pweevee/main` (`2c8494c`); tags not fetched locally |
| `spotium` | `https://github.com/codeboy2012/Spotium.git` | configured for fetch/push; not reachable (404/Repository not found), no fetch/push |
| `upstream` | `https://github.com/skopevoj/spoti.pw.git` | original upstream preserved, existing remote-tracking refs retained |

Commands executed:

```sh
git remote rename origin upstream
git remote add -t main pweevee https://github.com/codeboy2012/PwEevee.git
git remote add -t main spotium https://github.com/codeboy2012/Spotium.git
GIT_TERMINAL_PROMPT=0 git fetch --no-tags pweevee main
```

No local branch, tag, commit, worktree file, or remote branch was overwritten or deleted. No push URL was changed to mix repositories.

## 3. Proposed ancestry-preserving transition (NOT executed)

Goal: make the current Spotium implementation the upstream source for future Spotium development, preserve PwEevee's history and repository, preserve Chroma/spoti.pw ancestry, preserve Spotium repo history, and avoid any force-push, squash, rewrite, or repository deletion.

### Why a plain merge is unsafe

A normal three-way merge of `pweevee/main` into the local Chroma-derived Spotium tree would combine two different projects that diverged 281 vs 7 commits since `f0fd8ef`; PwEevee adds EeveeSpotify architecture and >1,000 differing files. That would create a huge conflict set and risk silently discarding either project's content. The worktree also has uncommitted Spotium and unrelated changes that must not be swept into a merge.

### Proposed strategy

1. **Commit the Spotium implementation on a new integration branch, selectively.** Create `spotium-v4-integration` from current `main` (`031be5d`) without disturbing the working tree (`git switch -c spotium-v4-integration` keeps uncommitted changes). Stage and commit only reviewed Spotium implementation files in coherent commits. Do **not** commit:
   - unrelated pre-existing `CLA.md`, `README.md`, `COMMERCIAL-USE.md` changes;
   - unrelated `.agents`/`.claude` deletions unless separately requested;
   - `.signing.env`, `Developer/`, generated build artifacts, `outputs/`, or ignored `SGFlagList.m` / vendor build outputs.
   Because `README.md` is one of the unrelated modifications per the task, it must stay unstaged unless you explicitly direct otherwise (the committed tree will then carry the previous README until you decide separately). Review the exact staged path list before committing.
2. **Verify the committed tree** (build IPA and run applicable checks from a clean worktree or after committing) before any remote action.
3. **Join the histories with an ancestry-preserving merge commit, adopting the Spotium tree.** From the integration branch, either:
   ```sh
   git merge --no-ff -s ours pweevee/main \
     -m "Merge PwEevee history into Spotium v4 (Spotium implementation as upstream source)"
   ```
   This creates a merge commit with both histories as parents, makes `pweevee/main` an ancestor, and keeps the Spotium implementation tree unchanged. Alternatively perform a normal merge and resolve to the Spotium tree; `-s ours` is the explicit, auditable form of that decision. Verify:
   ```sh
   git merge-base --is-ancestor pweevee/main HEAD && echo PwEevee-history-preserved
   git merge-base --is-ancestor upstream/main HEAD && echo Chroma-history-preserved
   ```
   PwEevee's old commits/tags remain reachable and unmodified; its old release tree remains in history.
4. **Establish destinations before pushing; do not force-push.**
   - **Spotium (intended primary upstream):** if `codeboy2012/Spotium` does not exist, create it under the owner's account (empty, no auto-README/license) or provide access if private. Then push the integration branch to Spotium `main` (first push or fast-forward). Future development uses `spotium` as primary upstream.
   - **PwEevee (preserved):** keep the repository accessible. Because the merge commit has `pweevee/main` as an ancestor, updating PwEevee `main` to the integration commit is a fast-forward (no force). Only do this with explicit approval after local verification; push the branch rather than any rewritten ref. Keep existing branches (`cla-signatures`, tags) untouched; do not delete the repo.
   - Keep `upstream` (skopevoj/spoti.pw) as read-only historical upstream; do not push Spotium to it.
5. **Potential risks/decisions requiring owner confirmation before execution:**
   - Spotium repository existence/visibility and push credentials (current 404; no token here).
   - Which pre-existing working-tree changes are truly Spotium vs unrelated (`CLA.md`, `README.md`, `COMMERCIAL-USE.md`, `.agents`/`.claude`, removed `harness/donate`, `.github/FUNDING.yml`, etc.); selective staging needs your decision if any of those should be part of Spotium.
   - Whether PwEevee `main` should be fast-forwarded to the Spotium tree or stay at v3.6.2 as an archived predecessor (both preserve history; updating it is a non-force fast-forward but changes what visitors see on PwEevee).
   - Whether any EeveeSpotify-specific files/features from PwEevee must be archived in a branch (history already keeps them) or ported into Spotium later (this build did not port them).

No potentially destructive step (commit is not destructive to worktree if staged selectively; push/merge on remotes) has been executed. The proposed commands above are for review and later execution once the destination, branch, credentials, and staging list are confirmed.
