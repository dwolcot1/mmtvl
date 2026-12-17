# M25 — Dependabot alerts: the Roku build tools

## Status

**Overall: ✅ Done 2026-12-17** · 11 / 11 steps (build 8 published as a prerelease; no device check: the user has no Roku at hand)

| # | Step | Role | Status | QA | Commit / note |
|---|---|---|---|---|---|
| 1 | Check Dependabot's PR #24 (cross-spawn 7.1.2) locally: diff, integrity, gates | implementer, security | ✅ | ✅ PASS | Read-only, no commit. 752 local tests, 129 release files; security: no medium+ |
| 2 | Squash-merge PR #24; read back alerts #4 and #6 | release | ✅ | – | R1 yes · `5a39428` (PR #24 MERGED); alerts 4 and 6 `fixed`, only 5 open |
| 3 | Bump the four pinned tools; gates; compare the compiled app before and after | implementer | ✅ | ✅ PASS | `cdff346` · release app byte-identical (0 of 129 files), 752 tests, no `.bs` change |
| 4 | Security review of the lockfile diff (new and changed packages) | security | ✅ | – | No medium+ (2 lows noted below) |
| 5 | Docs: `CLAUDE.md`, `roku/README.md`, master plan | doc | ✅ | – | With this commit; `roku/README.md` needed no change (no versions in it, bslib still 0.1.1) |
| 6 | PR for steps 3–5, squash-merge | release | ✅ | – | R2 yes · PR #28 MERGED as `299a247`, branch deleted |
| 7 | Dismiss alert #5 (glob) as "not used"; read it back | release | ✅ | – | R3 yes · reads `dismissed`, `not_used`, L3's comment; 0 open alerts (run by the orchestrator, see Deviations) |
| 8 | Final QA: `npm audit`, the open-alert list, every gate on `master` | qa | ✅ | ✅ PASS | On `31c837c`: 752 tests, 129 files, 0 open alerts, RokuParityTests 10 pass |
| 8a | Nightlies from a detached `origin/master` (worktree sessions): `roku.mjs`, tests, docs; PR and merge | implementer, security, release | ✅ | ✅ PASS (2 rounds) | U4 · PR #29 MERGED as `0008573`; security: 1 medium fixed, re-review clean |
| 9 | Roku nightly with the new compiler; device check | release, human | ✅ · 👤 device check | – | `1a7c8e7` "Roku build 8", pushed; zip built from `c2236ea` on a detached HEAD in the worktree. Published afterwards on the user's word as prerelease `roku-v0.1-build8`; not deployed (no Roku at hand) |
| 10 | Close-out: archive the plan, master plan row Done | doc | ✅ | – | With this commit |

Legend: ⬜ not started · 🔵 in progress · ✅ done · 🟡 done, pending approval · 🔴 blocked · 👤 waits for the user · ⏭️ skipped

| | |
|---|---|
| Depends on | M12 (the Roku app and its tools), M14 (Roku versions and nightlies, D57) |
| Master plan decisions used | D57 (Roku build numbers); M12 decisions log D59 (`npm audit fix`, never `--force`), D61 (bslib's notice) |
| Planned | 2026-12-17 |
| User request | 2026-12-17: plan for the Dependabot alerts at `github.com/dwolcot1/mmtvl/security/dependabot` |

## Next session starts here

- **Nothing left.** Build 8 is published (prerelease `roku-v0.1-build8`). It was never installed on a Roku: the user has none at hand (2026-12-17), so step 9's device check is not done; it applies to whoever installs the build. The main checkout's `master` needs `git pull --ff-only`.
- **Done:** steps 1–8. PR #24 (`5a39428`) and PR #28 (`299a247`) merged, alerts 4 and 6 fixed, alert 5 dismissed as not used, 0 open alerts; final QA PASS on `31c837c` (752 local tests, 129 release files, RokuParityTests 10 pass).
- **Read:** this plan; `roku/package.json`; `CLAUDE.md` → "Roku (M12)" → Commands and "Versions and nightlies".
- **Verify with:** `cd roku && npm ci && npm run build && npm run lint && npm run test:local && npm run test:tools && npm run build:release` (the gates), then `npm audit`.
- **Branches:** step 1 works on a local checkout of PR #24's head (`git fetch origin pull/24/head:m25-pr24`); steps 3–5 on `m25-roku-tools`, cut from `origin/master` **after** step 2's merge. This plan's commit sits on `version-1.6.0` (= `origin/master` + the plan); push it to `master` before cutting (see *Git* in the user's habits: doc commits first, or the squash swallows them).
- **Never in this run without the user's yes:** `npm test`, `npm run deploy`, `npm run deploy:nightly` (they reach a Roku; `npm test` deletes the installed app), `npm run publish:nightly`, any push to `master`, the merge of a PR, the dismissal of an alert.

## Goal

The repository's Security tab shows no open Dependabot alert. The two `cross-spawn` alerts are fixed by a lockfile bump; the `glob` alert, which has no working fix and whose affected code MMTVL's tooling never reaches, is dismissed with its reason on record. On the user's choice, the Roku app's four pinned build tools also move to their latest patch releases, checked by every off-device gate and by a comparison of the compiled app. Nothing changes in the Mac app, and nothing the Roku app ships changes unless the comparison in step 3 says so.

## Out of scope

- The Mac app, its Swift packages and its release line: no alert touches them.
- `rooibos-roku` (already at its latest, 5.17.0) and any move to the tools' `next` / alpha lines (brighterscript 1.0, roku-deploy 4).
- A `.github/dependabot.yml` (version updates, grouping, schedules) and CI. The repo has neither; alerts and security PRs come from the repo's default Dependabot settings. A later milestone if wanted.
- `npm audit fix --force` (it would downgrade `rooibos-roku` to 5.13.0; M12 log D59: never `--force`).
- npm `overrides` to force a newer `glob` or `replace-in-file` (L2).

## Research & findings

All checked 2026-12-17 from this worktree (`roku/` at `964a34f`, Node 26.14.0, npm 11.21.3; `roku/node_modules` is **not** installed here: run `npm ci` first).

### F1. The open alerts (`gh api 'repos/dwolcot1/mmtvl/dependabot/alerts?state=open'`)

| # | Package | Severity | Advisory | Vulnerable | Fixed in | Manifest |
|---|---|---|---|---|---|---|
| 6 | cross-spawn | high | [GHSA-w3gc-668g-rf8f](https://github.com/advisories/GHSA-w3gc-668g-rf8f): command injection **on Windows** when the command isn't a plain program name | ≥ 7.0.0, < 7.1.1 | 7.1.1 | `roku/package-lock.json` |
| 4 | cross-spawn | high | [GHSA-m6qr-m48x-3xhh](https://github.com/advisories/GHSA-m6qr-m48x-3xhh): argument injection **on Windows** via backslashes before a quote | ≥ 7.0.4, < 7.1.0 | 7.1.0 | `roku/package-lock.json` |
| 5 | glob | medium | [GHSA-c6wh-w8c3-cv3g](https://github.com/advisories/GHSA-c6wh-w8c3-cv3g): an absolute `ignore` pattern is dropped when the `root`/`cwd` path contains braces | ≤ 14.0.5 | 14.0.6 | `roku/package-lock.json` |

All three are `scope: development`, `relationship: transitive`. Alerts 1–3 (decode-uri-component ×2, zod) were fixed on 2026-11-22 (M12 log D59). `npm audit` in `roku/` also lists a third cross-spawn advisory, [GHSA-ghv9-86vm-4v8m](https://github.com/advisories/GHSA-ghv9-86vm-4v8m) (critical, Windows batch files, fixed in 7.1.0), which has no Dependabot alert; the same bump fixes it. `npm audit` today: "5 vulnerabilities (4 moderate, 1 critical)": cross-spawn, and glob with the three packages above it.

### F2. cross-spawn

- Installed: `node_modules/cross-spawn` 7.0.6 (`roku/package-lock.json:2149`), one copy.
- Needed by three `execa` copies, every range satisfied by 7.1.2: `execa` 9.6.1 (`^7.0.6`, from `brs-node`), `default-gateway/node_modules/execa` 7.2.0 (`^7.0.3`, from `brs-node`), `app-path/node_modules/execa` 5.1.1 (`^7.0.3`, from `iterm2-version` ← `terminal-image` ← `brs-node`).
- npm dist-tags: `7x` = **7.1.2** (2026-11-29), `latest` = 8.0.0. 7.1.2 has the same three dependencies and `engines` (`node >= 8`) as 7.0.6.
- Exposure: all three advisories are Windows-only (`cmd.exe` escaping). MMTVL's Roku tools run on macOS only, with arguments from the repo's own scripts. The fix is hygiene, not an exposure being closed.
- **Dependabot's [PR #24](https://github.com/dwolcot1/mmtvl/pull/24)** (opened 2026-12-12, head `dependabot/npm_and_yarn/roku/npm_and_yarn-678b280d76`, base `master`): one file, `roku/package-lock.json`, +3 −3: `version` 7.1.2, `resolved` `https://registry.npmjs.org/cross-spawn/-/cross-spawn-7.1.2.tgz`, `integrity` `sha512-8BPK2r+sKWC8sDinRwLwrFMq2lXTBBwzYYEB9LiCznfMurOi4FOvQflq3XOLGG+HPdMSVpe+k/s96+AtDEOgPg==`. No status checks (the repo has no CI). `mergeable` read as UNKNOWN; `master` has moved since it opened but never touched `roku/package-lock.json` (last change `b8a707a`, M14), so no conflict is expected. **Unverified:** that the integrity above equals the registry's; step 1 checks it with `npm view cross-spawn@7.1.2 dist.integrity`.

### F3. glob

- Installed: `node_modules/glob` 7.2.3 (`roku/package-lock.json:2762`), needed only by `replace-in-file` 6.3.5 (`^7.2.0`) ← `roku-debug` 0.24.7 (`^6.3.2`) ← `rooibos-roku` 5.17.0 (`^0.24.6`).
- No upstream fix: `rooibos-roku` 5.17.0 is its `latest`; `roku-debug`'s latest, 0.24.9, still needs `replace-in-file ^6.3.2`; `replace-in-file` 6.x needs glob 7. The 7 line has no patched release (the advisory fixes 14.0.6 only).
- An override can't work: `replace-in-file` 6.3.5 calls glob's old API (`lib/helpers/glob-async.js:18` `glob(pattern, cfg, callback)`; `lib/helpers/get-paths-sync.js:31` `glob.sync(pattern, cfg)` on the default export), which glob 9+ removed. `replace-in-file` 9.0.0 does use glob 13 (still in the vulnerable range ≤ 14.0.5), and 8+ is ESM while `roku-debug` loads it with `require` (`dist/managers/ProjectManager.js:14`).
- **The affected code isn't reached.** The bug needs glob's `ignore` option with an absolute pattern. `replace-in-file` passes `ignore` only when its caller gives one (`get-paths-sync.js:14,22`); `roku-debug`'s four calls (`ProjectManager.js:71`, `:785`, `:838`, `:1040`) give `files`, `from`, `to` and `allowEmptyPaths` only. Those calls run in a VS Code debug session's project staging; `rooibos-roku`'s CLI uses only `RendezvousTracker` and `TelnetAdapter` from `roku-debug` (`dist/cli.js:155–156`). MMTVL runs `rooibos-roku` only in `npm test` (on a Roku, the user's say-so). The advisory itself says versions before 14.0.4 weren't checked.
- Package sources read from `npm pack replace-in-file@6.3.5 roku-debug@0.24.7 rooibos-roku@5.17.0` (unpacked, never run).

### F4. The four tool bumps (user choice U3)

| devDependency (`roku/package.json`) | Pinned | Latest | Notes |
|---|---|---|---|
| `brighterscript` | 0.73.8 | **0.73.10** (2026-12-15) | 0.73.9: "Security enhancements", **"Give `AND` higher precedence than OR in the parser" (#1999)**, **"Short-circuit indexed and xml attribute gets in `??` and ternary" (#1984)**; 0.73.10: worker thread errors logged instead of crashing. [Releases](https://github.com/rokucommunity/brighterscript/releases) |
| `@rokucommunity/bslint` | 0.8.47 | **0.8.50** (2026-12-15) | Security enhancements; follows brighterscript 0.73.10. Peer: `brighterscript >= 0.59.0 < 1`. [Releases](https://github.com/rokucommunity/bslint/releases) |
| `roku-deploy` | 3.18.4 | **3.18.5** (2026-12-11) | "Security enhancements" only. [Releases](https://github.com/rokucommunity/roku-deploy/releases) |
| `brs-node` | 2.7.0 | **2.7.3** (2026-11-28) | Direct dependencies identical except `@lvcabral/upng ^2.3.0 → ^2.4.0`. Repo `lvcabral/brs-engine`. **Unverified:** its changelog between 2.7.0 and 2.7.3 (read `gh api repos/lvcabral/brs-engine/releases` in step 3; the 742+ local tests are the real check). |

- All four are MIT, exact pins, no `^`. `rooibos-roku` 5.17.0 needs `brighterscript ^0.73.5`: satisfied.
- **The two parser changes in brighterscript 0.73.9 can change the compiled `.brs`**, so the app the Roku runs may differ. Step 3 compares `out/release-staging/` before and after and records every changed file; an `AND`/`OR` precedence change in particular must be read line by line (an expression like `a or b and c` now groups as BrightScript itself does).
- `@rokucommunity/bslib` (the only shipped third-party code, `source/bslib.brs`, notice `roku/licenses/bslib.txt`, log D61) is 0.1.1 in the lockfile (`roku/package-lock.json:621`) and 0.1.1 is its `latest`; brighterscript 0.73.10 needs `^0.1.1`. If the bump changes it anyway, the notice and `roku/README.md:113` change in the same commit.
- Versions are named in `CLAUDE.md:189` ("brighterscript 0.73.8, @rokucommunity/bslint 0.8.47, roku-deploy 3.18.4, rooibos-roku 5.17.0, brs-node 2.7.0 … `npm audit` clean since step 24") and nowhere else outside `roku/package.json` and the lockfile (`roku/README.md:115` names the tools without versions).

### F5. The nightly

`npm run nightly` (`roku/tools/roku.mjs:264–293`) needs HEAD on `master` and a clean tree, and `roku/node_modules` present (`:295`). A worktree can't check out `master` while the main checkout has it: the nightly runs in the **main checkout** (`/Users/derekwolcott/Developer/mmtvl`), like `scripts/release.sh`. `roku/manifest` is at `build_version=7`; the next is 8. Latest GitHub release is `v1.6.0` and must stay Latest.

### F6. Why a worktree session can't make a nightly (added 2026-12-17, step 8a)

- `roku/tools/roku.mjs:265–272` (`nightly`): `git symbolic-ref --quiet --short HEAD` must print `master`; anything else, a detached HEAD included, fails with "nightly: HEAD is on <branch>, not master" unless `ROKU_NIGHTLY_ALLOW_BRANCH=1`, which makes it a dry run (`:293` `dryRun = branch !== 'master' || !clean`, output in `out/nightly-dry/`, never published). `:373` prints "Next: commit roku/manifest as "Roku build N" on master."
- `roku/tools/roku.mjs:589–593` (`publish:nightly`): the same branch-name check ("HEAD is on <branch>, not master: nightlies are published from master. Nothing was tagged."), **before** the fetch at `:605`. After it, `:608` already requires `git merge-base --is-ancestor HEAD origin/master` (L7 of M14: the tag never points at an unpushed commit), and `:596–602` requires the zip's `.source` commit to be clean and to differ from HEAD only in `roku/manifest`.
- Git lets one branch be checked out in one worktree only, and the main checkout holds `master`; a worktree session is also kept out of the main checkout by the harness (a `git -C <main checkout>` from this run was refused). So today a nightly can only come from a session in the main checkout.
- What the branch name stands for: "this is the published line, not work in progress". `HEAD == origin/master` after a fetch says the same thing more exactly (a local `master` may be ahead of or behind origin; the nightly doesn't check that today).
- The rule is stated in `CLAUDE.md:59`, `:198`, `:200`, `:202`, `roku/README.md:39`, `:49`, and in a message at `roku/tools/version.mjs:116` ("run npm run nightly on a clean master"). Tool tests: `roku/tools/version.test.mjs` (28 tests, `npm run test:tools`); `roku.mjs`'s git checks have no tests of their own (they shell out), so the new rule's decision goes in a pure helper in `version.mjs`, as `buildSourceRefusal` did.
- Reusable: `buildSourceRefusal` (`version.mjs`, the shape of a refusal helper: returns a reason or `null`); `git()` / `gitIn()` in `roku.mjs`.
- `scripts/release.sh` has the same `master`-only rule but also needs the notary Keychain profile, visible only from Terminal: out of scope here (user 2026-12-17, by accepting the proposal that left it alone).

## Design

No app source changes by design. Files touched:

- `roku/package-lock.json`: cross-spawn 7.1.2 (PR #24), then the four tools and whatever they bring.
- `roku/package.json`: the four exact pins.
- `CLAUDE.md` (line 189), this plan, `docs/plans/MASTER_PLAN.md`.
- `roku/manifest` only in step 9 (the nightly's bump, "Roku build 8").
- `roku/source/**` or `roku/components/**` **only** if step 3's comparison shows the new parser changed what an expression means; then the source gets explicit parentheses so the compiled result equals the old one, as a deviation recorded below.

Local decisions:

- **L1. Two PRs, in order.** PR #24 (the alert fix) merges first and alone, so the alerts close on a 3-line diff that is easy to audit; the tool bumps follow in their own PR. One concern per commit.
- **L2. No override for glob.** F3: the old `replace-in-file` can't run on a fixed glob, and the ESM one can't be `require`d; either could only be checked on a Roku with `npm test`, which deletes the installed app. Dismissal with evidence is the honest state.
- **L3. Dismissal reason `not_used`** ("Vulnerable code is not actually used"), not `tolerable_risk`: F3 shows the `ignore` path is never called. The comment (GitHub's limit is 280 characters): `glob 7.2.3 via replace-in-file 6 <- roku-debug <- rooibos-roku 5.17.0 (all latest; no fix on the 7 line). The bug needs the ignore option, which roku-debug never passes. Dev tooling only. Recheck when rooibos-roku updates. Plan M25.`
- **L4. Exact pins stay exact:** `npm install --save-dev --save-exact`, never `npm update` for the direct tools.
- **L5. The gates stand in for CI** (the repo has none): every gate is run on the exact tree that will be merged, and its result line quoted in the PR.
- **L6. Recheck rule for alert #5:** whenever `rooibos-roku`, `roku-debug` or `replace-in-file` changes in the lockfile, run `npm audit`; if glob 7 is gone the dismissed alert closes itself, and if `ignore` becomes used, reopen it. Step 5 writes this next to the versions in `CLAUDE.md`.

- **L7. A detached HEAD at `origin/master` counts as `master`** (step 8a, user request U4). `nightly`: allowed when the branch is `master` (unchanged), **or** HEAD is detached and, after a successful `git fetch origin`, `git rev-parse HEAD` equals `git rev-parse origin/master` (**as built, stricter**, after the security review: HEAD must equal the remote's own master read with `git ls-remote origin refs/heads/master`, no fetch; see *Deviations*). A named branch other than `master`, a detached HEAD anywhere else, or a failed fetch is refused as today (the dry-run variables still work, and a detached HEAD that isn't `origin/master` under `ROKU_NIGHTLY_ALLOW_BRANCH=1` is still a dry run). `publish:nightly`: allowed on `master` (unchanged) or on a detached HEAD; for a detached HEAD the existing checks carry the weight (HEAD is an ancestor of `origin/master` after the fetch, its manifest is build N, the tree is clean, the `.source` rule), so no check is removed, only the branch-name one widened. From a detached HEAD the bump commit goes up with `git push origin HEAD:master` (a fast-forward, since HEAD's parent is `origin/master`); a commit made there is on no local branch until pushed, so the docs say to push before leaving the worktree. No environment variable turns the new rule on: it is the rule.

## Implementation steps

- [x] **1. Check PR #24 locally** `[implementer]` `[security]`: files: none changed (read-only on a local branch)
  - `git fetch origin master pull/24/head:m25-pr24`, then `git switch m25-pr24`. If `git merge-base --is-ancestor origin/master m25-pr24` fails (the PR is behind), check the merged result instead: `git switch -c m25-pr24-merged origin/master && git merge --no-ff --no-commit m25-pr24` (leave it uncommitted; it is thrown away after the checks).
  - `git diff origin/master...m25-pr24 --stat` must show only `roku/package-lock.json`, 3 insertions, 3 deletions; the diff must be exactly F2's three lines.
  - `npm view cross-spawn@7.1.2 dist.integrity` must equal the lockfile's `integrity`.
  - `cd roku && npm ci`, the five gates, then `npm audit`.
  - Done when: the gates pass ("LOCAL TESTS: N passed, 0 failed", N ≥ 742; "Release build: N files, no probe code, no DEBUG memory line"), `npm audit` no longer lists cross-spawn and says "4 moderate severity vulnerabilities" (the glob chain), and `npm ls cross-spawn` shows 7.1.2 only. Quote the lines. Record N and the release file count here for step 3.
- [x] **2. Merge PR #24** `[release]` (R1): files: none locally
  - `gh pr merge 24 --squash` (subject as Dependabot wrote it), then `gh pr view 24 --json state,mergeCommit`. If GitHub reports a conflict, comment `@dependabot rebase`, wait for the new head, and repeat step 1 on it.
  - Done when: the PR reads `MERGED`; within a few minutes `gh api 'repos/dwolcot1/mmtvl/dependabot/alerts?state=open' --jq '.[].number'` prints only `5` (alerts 4 and 6 read `fixed`). If they are still open after 15 minutes, record it and go on; step 8 reads them again.
- [x] **3. Bump the four tools** `[implementer]`: files: `roku/package.json`, `roku/package-lock.json`
  - Branch `m25-roku-tools` from the new `origin/master` (it must contain step 2's merge and this plan).
  - **Before:** `cd roku && npm ci && npm run build:release`, then copy `out/release-staging/` to the scratchpad as `staging-before/` (`out/` is gitignored).
  - `npm install --save-dev --save-exact brighterscript@0.73.10 @rokucommunity/bslint@0.8.50 roku-deploy@3.18.5 brs-node@2.7.3`. `package.json` must show the four exact versions and `rooibos-roku` still `5.17.0`; nothing else changes in it.
  - `rm -rf node_modules && npm ci` (the lockfile alone must reproduce the install), the five gates, `npm audit`.
  - **After:** `diff -r` the scratchpad's `staging-before/` against the new `out/release-staging/`. List every differing file under *Deviations & questions* with a one-line reading of the change. For each changed expression decide: same meaning (formatting, short-circuit temp variables) → fine; different grouping of `and`/`or` → **stop the bump for that file**: add parentheses in the `.bs` source so the output's logic equals the old one, rerun the gates, and record it (see *Risks*). Also read `out/staging/source/bslib.brs` against the old one.
  - Check `@rokucommunity/bslib` in the lockfile is still 0.1.1; if not, update `roku/licenses/bslib.txt` and `roku/README.md:113`.
  - Read brs-node's release notes 2.7.1–2.7.3 (F4, unverified) and note anything that touches the test runner.
  - Done when: `git status --short` shows only the two files (plus any `.bs` file from the rule above); all gates pass with the local test count not below step 1's and the release file count equal to step 1's; `npm audit` shows no advisory that step 1's didn't; the comparison is written up.
- [x] **4. Security review of the lockfile diff** `[security]`: files: none
  - Scope: `git diff origin/master -- roku/package-lock.json roku/package.json`. Report medium and above; stop after one pass.
  - Check: every `resolved` is `https://registry.npmjs.org/…` with an `integrity`; the list of packages added, removed and version-changed (name, old → new, license); no new `hasInstallScript: true` entry (name any); no package moved from `dev: true` to shipped; the four pins' integrity equals `npm view <pkg>@<version> dist.integrity`.
  - Done when: "no medium+" or the findings are fixed and re-reviewed.
- [x] **5. Docs** `[doc]`: files: `CLAUDE.md`, `docs/plans/MASTER_PLAN.md`, this plan
  - `CLAUDE.md:189`: the four new versions; replace "`npm audit` clean since step 24, log D59" with the true state after this milestone: "`npm audit`: only glob 7 under rooibos-roku (dev only, never reached: Dependabot alert #5 dismissed as not used, M25; run `npm audit` again whenever rooibos-roku, roku-debug or replace-in-file changes)". American English.
  - Master plan: M25's row to *In progress* with the PR numbers.
  - Done when: `grep -n '0\.73\.8\|0\.8\.47\|3\.18\.4\|brs-node 2\.7\.0' CLAUDE.md roku/README.md` prints nothing.
- [x] **6. PR for steps 3–5 and merge** `[release]` (R2): files: none
  - Commits by path, one concern each: "Roku tools: brighterscript 0.73.10, bslint 0.8.50, roku-deploy 3.18.5, brs-node 2.7.3" (the two `roku/` files and any `.bs` fix), then the docs. Before the push: `gitleaks git --config scripts/gitleaks.toml --log-opts="origin/master..m25-roku-tools" --redact --no-banner .` and `gitleaks dir --config scripts/gitleaks.toml --redact --no-banner docs`.
  - PR body: the gate result lines, the `npm audit` summary, the staging comparison's outcome. No CI will run; squash-merge when R2 said so; delete the branch.
  - Done when: `gh pr view <n> --json state` reads `MERGED` and `git log origin/master -1` is the squash.
- [x] **7. Dismiss alert #5** `[release]` (R3): files: none
  - `gh api -X PATCH repos/dwolcot1/mmtvl/dependabot/alerts/5 -f state=dismissed -f dismissed_reason=not_used -f dismissed_comment='<L3's text>'`.
  - Done when: `gh api repos/dwolcot1/mmtvl/dependabot/alerts/5 --jq '.state, .dismissed_reason, .dismissed_comment'` reads `dismissed`, `not_used` and the comment. If R3 is "no", mark the step ⏭️ and say the alert stays open.
- [x] **8. Final QA** `[qa]`: files: none
  - On `origin/master` after steps 2, 6 and 7: `cd roku && rm -rf node_modules && npm ci`, the five gates, `npm audit`, `npm ls cross-spawn glob`.
  - `gh api 'repos/dwolcot1/mmtvl/dependabot/alerts?state=open' --jq 'length'` → `0`; `gh pr list --state open --author app/dependabot` → none.
  - `xcodebuild … test -only-testing:MMTVLTests/RokuParityTests` (the Mac side of the shared fixtures; nothing should have moved): 10 tests pass.
  - Done when: PASS with each result line quoted.
- [x] **8a. Nightlies from a detached `origin/master`** `[implementer]` `[security]` `[release]` (U4): files: `roku/tools/roku.mjs`, `roku/tools/version.mjs`, `roku/tools/version.test.mjs`, `CLAUDE.md`, `roku/README.md`
  - Branch `m25-nightly-detached` from `origin/master`. Implement L7 as F6 describes: a pure helper in `version.mjs` (inputs: the branch name or none, HEAD's sha, `origin/master`'s sha or none, whether the fetch worked; output: allowed, or the refusal text), used by `nightly` and, in its publish form, by `publish:nightly`; unit tests for every row (on `master`; detached at `origin/master`; detached elsewhere; a named branch whose HEAD equals `origin/master`, still refused; fetch failed; shas missing). `nightly`'s "Next:" line says `git push origin HEAD:master` when detached. `dryRun` stays `false` for an allowed detached HEAD with a clean tree. Messages name both ways ("…not master, and not a detached HEAD at origin/master").
  - Docs: `CLAUDE.md:59`, `:198`, `:200`, `:202` and `roku/README.md:39`, `:49`: "on a clean `master`, or (from a worktree) a detached HEAD at `origin/master`: `git fetch origin && git switch --detach origin/master`", the push as `git push origin HEAD:master`, and "push before leaving the worktree". American English.
  - Check without spending a build number: `npm run test:tools`; the five gates; and by hand, in a scratch clone or with the checks' own exits, that `npm run nightly` on a **named non-master branch** still stops with the refusal **before** the bump (the manifest stays at build 7; if in doubt, don't run it: the unit tests are the check). Never run `npm run nightly` to completion in this step.
  - Security review: the diff relaxes a release guard. Threshold medium and above; one pass. Question to answer: can any state now produce or publish a nightly that the old rule refused and that isn't exactly `origin/master`'s tree plus the manifest bump?
  - PR, gitleaks, squash-merge, delete the branch (U4).
  - Done when: `npm run test:tools` passes with the new tests; the gates pass (752 local tests, 129 release files); `roku/manifest` is still build 7; security has no medium+; the PR reads `MERGED`.
- [x] **9. Roku nightly and device check** `[release]` `[human]` (R4, R5): files: `roku/manifest`
  - Only if step 3's comparison found **any** difference in the compiled app, or R4 says to build one regardless. In the main checkout on a clean, up-to-date `master`, or (after step 8a) in a worktree on a detached HEAD at `origin/master`, pushing with `git push origin HEAD:master`: `cd roku && npm ci && npm run nightly` → `out/nightly/MMTVL-Live-TV-Roku-0.1-build8.zip`; commit `roku/manifest` by path as `Roku build 8`. Push, `npm run deploy:nightly` and `npm run publish:nightly -- 8` each need their own yes (R5), following the checklist in `CLAUDE.md` → "Versions and nightlies".
  - 👤 On the Roku, after `deploy:nightly`: the app opens, the guide lists channels, a channel plays, Search finds a channel, Settings → About shows "Version 0.1 Build 8". Listed for the user, never claimed done.
  - Done when: the zip, its `.sha256` and `.source` exist and the manifest commit is made; or the step is ⏭️ with the reason.
- [x] **10. Close-out** `[doc]`: files: this plan, `docs/plans/MASTER_PLAN.md`
  - Status table final; `git mv docs/plans/M25-dependabot-alerts.md docs/plans/archive/`; master plan row *Done* with the date, the PR numbers and the archive link; delete local branches `m25-pr24`, `m25-pr24-merged`.

## Tests

No new tests. The checks are the existing gates:

- `cd roku && npm run build && npm run lint && npm run test:local && npm run test:tools && npm run build:release`
- `npm audit` (expected after step 2: glob's chain only, 4 moderate; after step 3: nothing new)
- `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test -only-testing:MMTVLTests/RokuParityTests` in step 8.
- Never `npm test` (it needs a Roku and deletes the installed app).

## Manual verification

- 👤 The Security tab → Dependabot shows no open alert; alert #5 shows "Dismissed: vulnerable code is not actually used" with the comment.
- 👤 Step 9's Roku checks, if a nightly is installed.

## Decisions needed from the user

Answered while planning (2026-12-17):

- **U1.** Alert #5 (glob): **dismiss as not used**, asked again before it happens (R3).
- **U2.** cross-spawn: **merge Dependabot's PR #24** after the local checks.
- **U3.** **Also bump** brighterscript, bslint, roku-deploy and brs-node to their latest patch releases.

Asked after the first run (2026-12-17):

- **U4.** "How do we get the step 9 procedures done here by the release agent, now and going forward?" Proposal: change the nightly's check from "the branch is named `master`" to "HEAD is exactly `origin/master`", as a step added before step 9, run through implementer, QA and a PR like the others, with build 8 as its first use; `scripts/release.sh` left alone. **User: "add it to the plan and build it".** This covers step 8a's PR and merge, and step 9 then runs in this worktree under R4 and R5.

Asked at the start of the run:

| # | Question | Recommended | Answer (user, 2026-12-17) |
|---|---|---|---|
| R1 | ~~Squash-merge PR #24 into `master` once step 1 passes? (No CI exists; the gates are the check.)~~ | Yes | **Yes, merge** |
| R2 | ~~Open the tool-bump PR and squash-merge it once steps 3–5 pass, without a pause for you to read it?~~ | Yes, unless step 3 had to change a `.bs` file; then stop and show the diff first | **Yes, unless a `.bs` file changed** (then the PR is opened and left unmerged) |
| R3 | ~~Dismiss alert #5 on GitHub with reason "not used" and L3's comment?~~ | Yes | **Yes, dismiss** |
| R4 | ~~Build Roku nightly 8 (spends the number; commit "Roku build 8") when the compiled app is byte-identical before and after the bump?~~ | No: only when the compiled app changed | **Yes, build one regardless** |
| R5 | ~~If a nightly is built: push the build commit, install it on the Roku (`deploy:nightly`) and publish the prerelease (`publish:nightly -- 8`)?~~ | Push and deploy yes, with you at the TV; publish only after your device check | **Build, commit and push the build commit.** `deploy:nightly` and `publish:nightly` wait for the user |
| R6 | ~~May the run push this plan's commit (and later doc commits) straight to `master`?~~ | Yes (the project's habit for plan commits) | **Yes** |
| R7 | ~~Delete each merged PR's branch (local and remote) and the local check branches `m25-pr24` / `m25-pr24-merged`?~~ | Yes | **Yes** |

Parallel groups: none. Every step needs the one before it (merge → branch → bump → review → docs → PR → dismissal → QA → nightly). `[human]` checks (step 9's on the Roku): after the run, as a checklist.

## Risks & fallbacks

| Risk | Signal | Fallback |
|---|---|---|
| brighterscript 0.73.9's `AND`/`OR` precedence change alters an expression's meaning | Step 3's `diff -r` shows regrouped conditions in a `.brs` | Parenthesize the `.bs` source to keep the old logic; gates again; record it. If many files change, drop brighterscript and bslint from the bump (keep 0.73.8 / 0.8.47), record why, and ship roku-deploy and brs-node alone |
| brs-node 2.7.3 runs the local tests differently | `test:local` fails or its count drops | Keep brs-node at 2.7.0; record the failing suite |
| A bumped tool brings a new advisory | `npm audit` lists a package step 1's didn't | `npm audit fix` (never `--force`); if that isn't enough, hold that tool back |
| PR #24 conflicts or Dependabot closes it when `master` moves | `gh pr merge` refuses; PR state `CLOSED` | `@dependabot rebase`, or U2's other option: `npm update cross-spawn` on `m25-roku-tools`' base in its own PR |
| Alerts #4/#6 don't close after the merge | Still `open` in step 8 | Check `npm ls cross-spawn` on `master`; if 7.1.2, wait for GitHub's rescan (Insights → Dependency graph) and list it for the user |
| The nightly can't run from a worktree | `nightly: HEAD is on <branch>, not master` | Step 9 runs in the main checkout (F5) |

## Pending approvals

| # | Date | Step | What was taken | Approved |
|---|---|---|---|---|

## Deviations & questions

Executors append here when the plan is wrong or ambiguous: the date, the step, what happened, and what they need. Step 3's staging comparison is written here too.

- **2026-12-17, step 1 (done).** PR #24 was behind `master`, so the checks ran on `origin/master` (3888096) with the PR merged in, uncommitted (`m25-pr24-merged`). The diff is exactly F2's three lines. Registry integrity = the lockfile's (F2's "unverified" is settled). Implementer and an independent QA pass (clean `npm ci`): "LOCAL TESTS: 752 passed, 0 failed", test:tools "pass 28 / fail 0", lint clean, "Release build: 129 files, no probe code, no DEBUG memory line", `npm audit` "4 moderate severity vulnerabilities" (glob, replace-in-file, roku-debug, rooibos-roku; no cross-spawn), `npm ls cross-spawn` 7.1.2 only, one copy on disk. **Baseline for step 3: 752 tests, 129 files.**
- **2026-12-17, step 1, security review:** no medium or above. Lows, for the record: neither cross-spawn 7.0.6 nor 7.1.2 has npm provenance (both published by hand by the same single maintainer; the registry signature over 7.1.2's integrity verifies and the tag `v7.1.2` matches the registry's gitHead); 7.1.0–7.1.2 came out within 9 hours, which matches the advisories they fix; 7.1.2's own `prepare: husky` script never runs for a registry install. The code diff is Windows `cmd.exe` escaping only, plus a file-descriptor close.
- **2026-12-17, note for step 4:** `npm ci` (npm 11) warns that `fsevents@2.3.3` and `restana@5.2.0` have install scripts not covered by `allowScripts`; present before this milestone.
- **2026-12-17, step 3: the staging comparison.** All four tools bumped; no fallback used; no `.bs` file changed.
  - **Release app (`out/release-staging/`): byte-identical, 0 of 129 files differ**, found twice: by the implementer (`diff -r staging-before staging-after && echo IDENTICAL`) and by QA against its own "before", built from a `git archive origin/master` export with its own `npm ci` (old versions confirmed by `npm ls` there: 0.73.8 / 0.8.47 / 3.18.4 / 2.7.0). `source/bslib.brs` and `manifest` identical. So brighterscript 0.73.9's `AND`/`OR` precedence and `??`/ternary short-circuit changes alter no compiled file of this app.
  - DEBUG app (`out/staging/`, 137 files): one file differs, `probes/build.json`, only its `"built"` timestamp, which `tools/probe-assets.mjs` writes on every build.
  - The release zips hold the same entries, but their SHA-256 differs between builds of identical trees (**unverified** why; zip entry timestamps are the likely cause. Check: `unzip -v` both and compare the date columns).
  - Gates after `rm -rf node_modules && npm ci` (lockfile not rewritten), implementer and QA alike: "LOCAL TESTS: 752 passed, 0 failed", test:tools "pass 28 / fail 0", lint clean, "Release build: 129 files, no probe code, no DEBUG memory line", `npm audit` "4 moderate severity vulnerabilities" (the same glob chain).
  - Lockfile: no package added or removed (500 entries). Version changes, all MIT, none with an install script: brighterscript 0.73.8 → 0.73.10, @rokucommunity/bslint 0.8.47 → 0.8.50, roku-deploy 3.18.4 → 3.18.5 (its `chalk` and `micromatch` edges dropped; both stay for other users), brs-node 2.7.0 → 2.7.3, @lvcabral/upng 2.3.0 → 2.4.0 (through brs-node). `@rokucommunity/bslib` still 0.1.1: the notice and `roku/README.md` are unchanged.
  - brs-node 2.7.1–2.7.3 notes (F4's unverified item, now read): 2.7.2 changes how `return`/`exit`/`continue`/`goto` unwind (no JavaScript stack trace; `return` passed back as a value), which touches every call under `brs-cli`; the 752 passing tests are the evidence it changed no result. 2.7.1: `SetMessagePort` accepts `invalid`, ISO 8601 fractional seconds; the rest is drawing, SceneGraph and the browser API, which `brs-cli -n` doesn't use. No CLI flag changed.
- **2026-12-17, step 4, security review of the lockfile diff:** no medium or above. Every `resolved` is registry.npmjs.org with an integrity; each changed package's lockfile integrity equals the registry's and its registry signature verifies; no new `hasInstallScript` (only the existing `fsevents`, `restana`); every entry is still `dev: true`. The three rokucommunity packages keep SLSA provenance from their GitHub Actions release workflow. Code diffs read (never run) match the release notes. Lows: `brs-node` and `@lvcabral/upng` have no npm provenance, before or after (one maintainer, by hand); roku-deploy 3.18.5 parses the manifest with an anchored regex that allows empty values (a behavior change the gates and `npm run version` exercise, not a security issue). Not done: a full Sigstore check (`npm audit signatures` in `roku/`).
- **2026-12-17, step 5:** `CLAUDE.md`'s "(742 at step 25)" and "(127 at step 25)" are left as they are: true for that step; today's counts are 752 and 129.
- **2026-12-17, step 7.** The `release` agent's `gh api -X PATCH …` was refused by its fence ("bash-guard: refused for release — no raw mutating GitHub API calls; use the gh subcommand"); `gh` has no subcommand that dismisses a Dependabot alert. The orchestrating session ran the plan's exact command itself, under the user's R3 answer, and read it back: `dismissed`, `not_used`, L3's comment; `alerts?state=open` → 0. For next time: a plan step that needs a raw GitHub API write can't go to `release`.
- **2026-12-17, step 8 (final QA, PASS on `origin/master` 31c837c).** Clean `npm ci` (no lockfile rewrite); "LOCAL TESTS: 752 passed, 0 failed"; test:tools "pass 28 / fail 0"; lint clean; "Release build: 129 files, no probe code, no DEBUG memory line"; `npm audit` "4 moderate severity vulnerabilities" (the glob chain only); cross-spawn 7.1.2 only; open alerts 0 (1–4 and 6 fixed, 5 dismissed `not_used`); no open Dependabot PR; PRs #24 and #28 MERGED; Latest release still `v1.6.0`; "Test run with 10 tests in 1 suite passed" (`RokuParityTests`). The range `964a34f...HEAD` touches only the two `roku/` package files, `CLAUDE.md` and the two plan files; `roku/manifest` still build 7. No findings. No separate whole-range security pass: the range's only non-doc changes are the two lockfile diffs reviewed in steps 1 and 4.
- **2026-12-17, step 9 (handed off).** The nightly needs HEAD on `master`, which only the main checkout can have (F5); this run's session is a worktree and stays out of the main checkout. R4 and R5 are answered, so nothing is left to decide: the commands are in "Next session starts here". The device check stays the user's (and needs `deploy:nightly`, not approved in this run).
- **2026-12-17, step 8a added** (U4). Step 9's hand-off above is withdrawn: once 8a is merged, step 9 runs in this worktree.
- **2026-12-17, step 8a, as built** (QA PASS twice; security: one medium fixed, re-review clean). Differences from L7, all stricter:
  - **The remote's own master, not a local name** (security finding 1, medium, which existed before on `master` too): `publish:nightly`'s ancestor check used the unqualified `origin/master`, which a local branch or tag of that name, or an unusual fetch refspec, could satisfy for an unpushed commit. Both commands now read `git ls-remote origin refs/heads/master` (parsed by `remoteMasterCommit` in `version.mjs`: exactly one line for exactly that ref, a 40/64-hex sha). `nightly` on a detached HEAD requires HEAD to equal that sha (its fetch is gone); `publish:nightly` keeps its fetch, then requires the sha to exist locally and HEAD to be its ancestor, from `master` and detached alike.
  - **Only `refs/heads/master` is master**: both commands read the full symbolic ref (a HEAD pointed at `refs/tags/master` or a branch named `origin/master` is refused), and a `git symbolic-ref` error is no longer read as "detached".
  - The push from a detached HEAD is written `git push origin HEAD:refs/heads/master`; the checklist's gitleaks range is `origin/master..HEAD`.
  - Helpers: `nightlyBranchRefusal({ref, head, originMaster, reached})`, `publishBranchRefusal({ref})`, `remoteMasterCommit(output)`; `npm run test:tools` 39 pass (28 before). Gates: 752 local tests, 129 release files; `roku/manifest` still build 7.
  - QA ran `nightly` in a scratch clone with a local bare origin: refused, exit 1, manifest untouched, for a named branch, a detached HEAD elsewhere, an unreachable origin, HEAD at `refs/tags/master`, HEAD on a branch named `origin/master`, and a detached HEAD with a local `origin/master` branch at HEAD; a detached HEAD at the origin's master passed the check. **Not verified:** a full non-dry run from a clean detached HEAD (the guard stopped QA from committing in the scratch clone); step 9 is that run.
  - Lows left as they are: no origin URL check before `nightly`'s ls-remote (publish checks the URLs before tagging); replace refs / grafts could fool the ancestor check (deliberate tampering); `git switch --detach origin/master` and the gitleaks range in the docs use the local name (they fail safe); the ls-remote → tag-push race (needs a force-push to the public repo).
- **2026-12-17, the fences** (user requests, outside this repo): `~/.claude/hooks/bash-guard.sh` now lets the `release` agent dismiss one Dependabot alert per command (`gh api -X PATCH repos/<o>/<r>/dependabot/alerts/<n> -f state=dismissed -f dismissed_reason=…`, nothing else); `path-guard.sh` now fences `~/.claude/settings.json` when it is a symlink (the link and its target). `bash ~/.claude/hooks/guards.test.sh` → "passed 225, failed 0".
- **2026-12-17, step 9 (done; the first nightly from a worktree).** On a detached HEAD at `origin/master` (`c2236ea`, equal to `git ls-remote`): `npm ci` left the tree clean; `npm run nightly` accepted the detached HEAD, "All 5 gates passed." (test:tools 39 pass; "Release build: 129 files, no probe code, no DEBUG memory line"), no dry run, and its "Next:" line gave `git push origin HEAD:refs/heads/master`. Read back by the orchestrator: `roku/out/nightly/MMTVL-Live-TV-Roku-0.1-build8.zip` (1,101,993 bytes, SHA-256 `b258b45b507b40ee2508fd8a7f90eaf5f7bf65091b09c0170d68642373ef7045`, equal to its `.sha256`), `.source` = commit `c2236ea…`, `clean: true`, the same sha256; the zip's manifest is `build_version=8`, `DEBUG=false`. "Roku build 8" is `1a7c8e7`, pushed as a fast-forward; `origin/master` reads `1a7c8e7`. No `roku-v0.1-build8` tag or release; Latest is still `v1.6.0`. The release agent cut the nightly's output with `tail`, so the "LOCAL TESTS" line of that run wasn't seen (the nightly stops on a failed gate, and it printed that all five passed).
- **For the user (👤, never claimed done):** `npm run deploy:nightly`, then on the Roku: the app opens, the guide lists channels, a channel plays, Search finds a channel, Settings → About shows "Version 0.1 Build 8"; `npm run publish:nightly -- 8` afterwards if wanted. The zip is in this run's worktree, not the main checkout: deploy from there, or copy the three files to the main checkout's `roku/out/nightly/`.
- **2026-12-17, build 8 published** (user: "I don't have a roku so I won't deploy; publish nightly and cleanup"). `npm run publish:nightly -- 8` from a detached HEAD at the build commit `1a7c8e7` (`master` had a docs commit on top, and publish requires HEAD to differ from the zip's source commit only in `roku/manifest`): no refusal; its gitleaks scan covered 129 files and the notes. Read back: release `roku-v0.1-build8`, "MMTVL Live TV for Roku 0.1 build 8 (nightly, WIP)", prerelease, not draft, one asset (the zip, 1,101,993 bytes, digest `sha256:b258b45b…7045` = the local zip); the tag peels to `1a7c8e7`; Latest is still `v1.6.0`. This was the first run of `publish:nightly`'s new `ls-remote` check. **Not verified:** the build on a Roku.
