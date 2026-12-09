# M17 — Spike: MMTVL Dev, then Plex playback on the mini

## Status

**Overall: ✅ Done: go (the user, 2026-12-09)** · 24 / 24 steps done · Updated 2026-12-09

| # | Step | Role | Status | QA | Commit / note |
|---|---|---|---|---|---|
| 0.1 | `AppVariant` and variant-aware paths | implementer | ✅ Done | ✅ PASS | this commit; suite 2219 tests, 1 known failure (Pending approvals 1) |
| 0.2 | `Staging` configuration: MMTVL Dev builds | implementer | 🟡 Done, pending approval | ✅ PASS | this commit; suite 2223 tests passed; Pending approvals 2 |
| 0.3 | Dev icon | designer | ✅ Done | ✅ PASS | this commit; suite 2223 tests passed |
| 0.4 | `-syncToDev`: production copies its setup to Dev | implementer, security | 🟡 Done, pending approval | ✅ PASS (round 2) | this commit; suite 2251 tests passed; security: 1 High fixed, re-review closed it; Pending approvals 8–9 |
| 0.5 | Scripts: `release.sh --dev`, `deploy-mm.sh --dev` / `--switch` | implementer, security | 🟡 Done, pending approval | ✅ PASS (round 2) | this commit; security: 1 Medium fixed; Pending approvals 3–6 |
| 0.6 | Security review of phase 0, PR, merge | security-reviewer, release | ✅ Done | ✅ PASS | PR #23, squash `bdeb85d` on `master` (read back MERGED; suite on master: 2251 tests passed); 1 High (in 0.4) fixed, no Medium open |
| 0.7 | Docs for phase 0 | doc | ✅ Done | – | this commit |
| 0.8 | Production release 1.4.1 (carries the sync) | human, release | ✅ Done | – | build 52 (`e04105b`, tag `v1.4.1`); published 2026-12-09 after the user's check on the mini (read back: 1.4.1 / 52 installed; release Latest; live feed 52 / 1.4.1; published zip's SHA-256 matches) |
| 0.9 | Dev build D1 on the mini: install, grants, sync, switch back | human, release | ✅ Done | – | Dev build **53** (`8039f54`, label `master @ a2182f8`) deployed 2026-12-09; first sync `ok: true` (11 files, 6 accounts). The user (2026-12-09): Dev checks out on the mini; after `--switch prod` and a restart, production opened at login as expected |
| 1.1 | Build our own libmpv (time-boxed, with a ladder) | implementer, security | 🟡 Done, pending approval | ✅ PASS | **rung A**; `3040521` on `m17-probe` (recipe, pins, patches, checksums; `verify-checksums.sh` OK, 29 xcframeworks); security: 1 Medium (recipe) fixed, lows fixed; Pending approvals 7 |
| 1.2 | Probe branch uses the local package | implementer | 🟡 Done, playback unverified | ✅ PASS | `7c0846d` on `m17-probe`; suite 2251 tests passed, Staging builds; **Live TV playback not checked: this Mac's screen was locked** (Deviations) |
| 2.1 | Probe API, models and the test matrix | implementer | 🟡 Done, pending approval | ✅ PASS | `e2d5bae` on `m17-probe`; suite 2281 tests passed; QA minors fixed; Pending approvals 11 |
| 2.2 | Probe player and screen | implementer, security | 🟡 Done, on-screen checks open | ✅ PASS (code) | `1942b21` on `m17-probe`; suite 2311 tests passed; security: nothing at Medium or above, lows fixed; **not checked on screen** (locked screen, no Plex sign-in): plays with sound, the TLS check, the log grep |
| 2.3 | Probe controls, measurements and verdicts | implementer | 🟡 Done, on-screen checks open | ✅ PASS | `a92bd3c` on `m17-probe`; suite 2364 tests, 1 known failure (Pending approvals 1); speaker walk says "Not in this build" (no lavfi); 1 QA minor (timed-out seek) fixed in `381c182`; **on screen not checked: QA's shell can't send keys** |
| 2.4 | Transcode check | implementer, security | 🟡 Done, on-screen checks open | ✅ PASS | `381c182` on `m17-probe`; suite 2364 tests, 1 known failure (Pending approvals 1); security: nothing Medium or above, 4 lows fixed; QA minors fixed; request paths and profile directives **unverified against a real server**; Pending approvals 13 |
| 3.1 | Poster measurements | implementer | 🟡 Done, pending approval, no real run yet | ✅ PASS | `344c328` on `m17-probe` (review fixes in `62bc982`); suite 2402 tests, 1 known failure (Pending approvals 1); QA: 2 majors (untested live fetch; cache folder permissions) and 3 minors fixed; **no run against a real server yet**; Pending approvals 14 |
| 3.2 | Grid benchmarks | implementer | 🟡 Done, pending approval, not seen on screen | ✅ PASS | `62bc982` on `m17-probe`; suite 2402 tests, 1 known failure (Pending approvals 1); QA: 1 minor fixed; grids A/B draw a shadow and a spring that C doesn't (for the findings report); **no grid seen on screen yet**; Pending approvals 14 |
| 4.1 | Dry run on the dev Mac | qa-deep | 🟡 Run and read; one fault found (4.1a); a short re-run is open | ✅ PASS (records) | 2026-12-09, driven by the user: no crash or hang; token grep 0; no title in a session log line; 19 records complete; **every decision request answered 400** (Deviations); no file in HLG, DV 5, DV 8.4; 7 classes with files not played (ASS, sidecar, 60 fps, interlaced, MPEG-2, VC-1, AV1); grid margins 2 and 4 and the third transcode row not run |
| 4.1a | Fixes from the dry run: the decision request's 400 (variants tried by the probe), transcode request defects, record gaps | implementer, security | 🟡 Done; re-run 2026-12-09: the 400 is cleared, transcoding still refused (4.1b) | ✅ PASS (round 2) | `8e003c5` on `m17-probe` (not pushed yet); suite 2436 tests passed, Staging builds; security: 1 Medium (a body excerpt in the log) fixed and closed by QA, 2 lows fixed; **the user's Decision Check: 200 for `client-profile-generic`, `platform-chrome` and `all`**, 400 for the other five; the renderer line shows (`gpu-next`) |
| 4.1b | The decision is 200 but the server has no HLS conversion profile: the probe sends its own transcode target and counts a variant only when conversion is available | implementer, security | ✅ Done; **a transcode played on the user's server** | ✅ PASS (round 2) | `244af9a` on `m17-probe` (not pushed); suite 2447 tests passed (QA's run), Staging builds; security: nothing Medium or above, 2 lows fixed (a session id per variant, each stopped); user's run of this build: `client-profile-generic+hls-target` → 200, general 1001, transcode 1001; Pending approvals 19 |
| 4.1c | Transcode measurements: stalls, seek waits, the server's transcode speed | implementer, security | ✅ Done; the user's run (2026-12-09): SDR 1080p at 4.1× with hardware decode, no stall; 4K DV in software at 0.83–1.10×, 3 stalls in 78 s; records read by qa-deep: PASS | ✅ PASS | `54060be` on `m17-probe` (not pushed); suite 2464 tests passed (QA's run), Staging builds; security: nothing Medium or above, 3 lows accepted for the spike; QA: 3 minors (Deviations); **the server's sessions answer is unverified until the user's run**; Pending approvals 20 |
| 4.2 | Security review of the probe branch | security-reviewer | 🟡 Done, lows open | ✅ PASS | over `master...62bc982`: **nothing High or Medium**; 8 lows (7 new, 1 carried), none fixed yet; Pending approvals 15 |
| 4.2a | The four cheap lows of 4.2's review (Pending approvals 15) | implementer | 🟡 Done, pending approval | ✅ PASS | `e548d79` on `m17-probe`; suite 2409 tests passed (QA's own run); scripts: variant 143, release-checks 83, make-appcast 50; QA minors: multi-picture JPEGs are skipped, the strict path shape (Pending approvals 16); then `master` merged in (`b7d7d7f`: 1.4.1, build 53) |
| 4.3 | Dev build D2 and the TV session | human, release | 🟡 Done 2026-12-09 in two sittings (Dev builds 54 and 55); Part C and the DTS-HD MA repeat closed by the user without a run; sidecar, passthrough and the grid scripts not tested (see the findings report); the mini is back on production | – | D2 = MMTVL Dev 1.4.1 build 54 from `m17-probe` @ `54060be` (2026-12-09): notarized and stapled, `spctl` accepted, Developer ID, bundle id `dev.mmtvl.launcher.dev`, no `SUFeedURL`, probe present; zip SHA-256 `7fc889e3…313a48a`; bump `72b2bdf` on `m17-probe`, `89b8866` on `master` |
| 4.4 | Fixes or fallback pass (Dev build D3, only if needed) | implementer, human | ✅ Done: Dev build D3 and D3 = build 55 from `6620f94` built and read back (notarized, stapled, `spctl` accepted, no `SUFeedURL`; zip SHA-256 `cf1f726e…bd601f8f`); deployed to the mini 2026-12-09 (sync ok), `m17-probe` pushed at `e84b9c9`; second TV sitting done: menus and margins fit on the TV (the user) | ✅ PASS (round 2) | `6620f94` on `m17-probe`; suite 2473 tests passed (QA's run), Staging builds; security PASS, 1 low fixed (run number clamp); layout verified by measurement only (glass panels don't draw off screen) |
| 4.5 | Findings report | doc | ✅ Done 2026-12-09: [M17-findings.md](../M17-findings.md) | – (checked against the records' titles, hosts and names: none; gitleaks clean) | |
| 4.6 | Go or no-go | human | ✅ **Go**, with three conditions (the user, 2026-12-09; see *Closing*) | – | |
| – | Final QA (phase 0 range; the probe branch) | qa | ✅ Done; step 4.4's change had its own QA (round 2 PASS, suite 2473 passed) and security pass, nothing changed after it | ✅ PASS | phase 0: step 0.6. Probe branch at `b7d7d7f` (2026-12-09): suite 2409 tests passed; Staging builds MMTVL Dev 1.4.1 / 53, arm64, no `SU` key, probe present; scripts 143 / 83 / 50; `verify-checksums.sh` OK (29); counter equals `origin/master`'s; no findings. Security pass on `e548d79`: nothing Medium or above, 4 lows (Pending approvals 17) |
| – | Close-out & archive | orchestrator | ✅ Done 2026-12-09; branch `m17-probe` and its worktree are kept (never merged; M18 reads the probe's code) | – | |

Legend: ⬜ Not started · 🔵 In progress · ✅ Done · 🟡 Done, pending approval · 🔴 Blocked ·
👤 Waiting on a person (hardware, device, visual check) · ⏭️ Skipped (reason in note).
QA column: ✅ PASS · ❌ FAIL (round n) · – not run.

This table is the source of truth for progress; the step checkboxes below mirror it.

> **Next session starts here:** nothing: M17 is done. The user's decision is **go** (2026-12-09).
> Next is `/plan-milestone M18`, which starts from [M17-findings.md](../M17-findings.md) ("What M18
> must decide") and the master plan's Q47 and Q48. The branch `m17-probe` (worktree
> `.claude/worktrees/m17-probe`, pushed) is kept, never merged; Dev build 55 is installed on the
> mini beside production 1.4.1 build 52, which runs.
> Verify with: `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test`.

| | |
|---|---|
| Sub plan of | `docs/plans/MASTER_PLAN.md` |
| Depends on | M7n (frame timing), M15 (release and deploy scripts, Sparkle), M7 (Plex sign-in) |
| Master plan decisions used | D8, D9, D20, D22, D28, D33, D58, D61, D62, D65; Q29, Q41, Q42, Q45, Q46 |
| Planned | 2026-12-05 |

## Goal

Two things exist when this is done.

**MMTVL Dev** (phase 0, D65): a second app, `/Applications/MMTVL Dev.app` (bundle id
`dev.mmtvl.launcher.dev`), built from the same sources, notarized and deployed to the mini by the same
scripts. It has its own settings folder, Keychain items, caches and permissions, never updates itself,
and starts with production's whole setup copied over by one command, so nothing is entered twice. One
of the two runs at a time; one command switches between them. The user's words (2026-12-05): "a
separate test build … installed along side the current production MMTVL build so we can test a dev
build separately"; "an option to sync settings from production MMTVL to MMTVL Dev so that settings
dont need to be reconfigured"; "Dev can be notarized and has the same automated deployment".

**An answer on Plex playback** (phases 1–4, D61): in MMTVL Dev, a **Plex Probe** screen plays the
user's own files straight from the Plex Media Server through MMTVL's libmpv path, on the mini, the
receiver and the plasma, and measures what D62 needs (poster fetch and decode times, three grid
implementations). The user watches a fixed matrix of files (HDR10, Dolby Vision, lossless audio, 24 fps
film, subtitles), rates each with the remote, and compares with Plex HTPC. It ends with a findings
report, the numbers for D62, answers to Q41, Q42 and Q45, and the user's **go or no-go** for M18.

## Out of scope

- **Any Plex screen a user would keep.** No libraries, hubs, detail pages, watch state, Home users or
  themes: M18. The probe never reports progress to the server (nothing is marked watched).
- **`PlexKit`** (the package, D61): M18. The probe's API code is throwaway, on a branch.
- **Changing production's mpv.** Production stays on MPVKit 1.0.0 (D22). Our own libmpv build lives
  only on the probe branch and in MMTVL Dev (L12). Which mpv the Plex client ships with is Q47.
- **Merging the probe.** The branch `m17-probe` is pushed and kept, never merged (L13). Phase 0 merges.
- **Syncing YouTube's sign-in to Dev.** WebKit's data is per bundle id; Dev signs in to YouTube itself
  if a test needs it.
- **Dev → production sync, or a two-way sync.** One way only (D65).
- **Running both apps at once.** Not supported (D65); the newcomer quits (L6).
- **Bitstreaming TrueHD or DTS-HD MA.** No shipping macOS player does it (findings, D); the probe only
  lists what the HDMI device offers. LPCM is the baseline.

## Research & findings

Researched 2026-12-05. **[V]** = read in a primary source or measured; **unverified** = not, with how
to check. Line numbers are the repo's at `5420394`.

### A. The current code: one fixed folder, service and name

- **Build configurations:** only Debug and Release, no xcconfig. App target settings are identical in
  both: `PRODUCT_BUNDLE_IDENTIFIER = dev.mmtvl.launcher` (`MMTVL.xcodeproj/project.pbxproj:290`,
  `:326`), `PRODUCT_NAME = "$(TARGET_NAME)"` (`:291`, `:327`), `INFOPLIST_FILE =
  Config/Updater-Info.plist` (`:278`, `:314`) merged with `GENERATE_INFOPLIST_FILE = YES`,
  `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` (`:266`, `:302`), `CODE_SIGN_IDENTITY = "Apple
  Development"`, `DEVELOPMENT_TEAM = H846CY8RB4`, hardened runtime on. `CURRENT_PROJECT_VERSION = 51`
  appears 4 times (`:272`, `:308`, `:341`, `:360`); `MARKETING_VERSION = 1.4.0` (`:289`, `:325`, tests
  `:344`, `:363`). The test target's `TEST_HOST` names `MMTVL.app/Contents/MacOS/MMTVL` (`:350`,
  `:369`). One shared scheme, `MMTVL` (Archive: Release; Test and Launch: Debug).
- **Settings folder:** one literal, `LaunchItemStore.defaultDirectory` =
  `~/Library/Application Support/MMTVL` (`MMTVL/Launcher/LaunchItemStore.swift:7-9`). Everything hangs
  off it: `AppDelegate.swift:98` (the root for `settings.json`, `key-bindings.json`, `plex.json`, the
  IPTV files), `:126`, `:1523`, the update marker (`:425`, `:450`, `:817`), `TileArt.swift:33-34`,
  `EPGStore.swift:35-37` (`guide.sqlite`).
- **Keychain:** `Keychain.service = "dev.mmtvl.launcher"` (`MMTVL/App/Keychain.swift:7`); queries hold
  only class, service and account (`:57-63`), no `kSecAttrAccess`. The seven accounts, all of them:
  `launcher-pin` (`PIN/PINStore.swift:5`), `plex-token`, `plex-server-token`
  (`Plex/PlexConfig.swift:39-40`), `iptv-playlist-url`, `iptv-guide-urls`, legacy `iptv-guide-url`
  (`IPTV/Sources/IPTVSourceStore.swift:7-11`), `phone-remote-phones` (`RemoteServer/Pairing.swift:146`).
  `IPTVSourceStore` (`:23`) and `PairedPhoneStore` (`Pairing.swift:153-155`) default to
  `Keychain.service`; `PINStore` and `PlexTokenStore` always use it.
- **Caches:** the logo cache path is a literal with the bundle id,
  `dev.mmtvl.launcher/ChannelLogos` (`IPTV/ChannelLogoCache.swift:25-28`). The gunzip folder
  `~/Library/Caches/MMTVL` (`IPTV/EPG/GuideImporter.swift:35`) holds unique temporary files: sharing it
  is harmless, leave it.
- **Updater:** `AppDelegate.setUpUpdater(kiosk:)` (`AppDelegate.swift:388-417`) asks
  `SoftwareUpdater.offReason(debugBuild:windowed:)` (`Updates/SoftwareUpdater.swift:189-193`); with no
  reason it creates `SparkleEngine()` (`AppDelegate.swift:404`,
  `Updates/UpdaterEngine.swift:22-39`). Off-reason texts: `Updates/UpdateStatus.swift:41`. Sparkle's
  keys come from `Config/Updater-Info.plist` (`SUFeedURL` = production's appcast,
  `SUEnableAutomaticChecks`, `SUPublicEDKey`, …).
- **Login item:** `LoginItem.apply(enabled:)` uses `SMAppService.mainApp` (`App/LoginItem.swift:12-29`),
  called in kiosk mode with `settings.launchAtLogin` (`AppDelegate.swift:254-255`). Per bundle: a
  synced `launchAtLogin: true` would register Dev at login.
- **Names shown or sent:** version label `AppVersion.label` (`App/AppVersion.swift:22`), drawn under
  the home clock (`AppDelegate.swift:233`, `:1487`; `Launcher/HomeView.swift:23`, `:116`) and in
  Settings → About (`Settings/SettingsModel+Pages.swift:443-453`; the folder footer is `:451`); window
  title (`App/KioskWindowController.swift:41`); DIAL `friendlyName: "MMTVL"` (`AppDelegate.swift:957`);
  `X-Plex-Product` (`Plex/PlexAPI.swift:179`).
- **Launch:** `AppDelegate.applicationDidFinishLaunching` (`AppDelegate.swift:95-280`) returns early
  when hosting tests (`:96`); nothing creates a file, Keychain item or listener before `:98`. Launch
  arguments are read from `UserDefaults.standard` (`App/AppEnvironment.swift:5`).
- **What two copies would fight over if both ran:** the Siri Remote (seized,
  `Input/SiriRemote/SiriRemoteHID.swift:212`), the event tap (`Input/GlobalEventTap.swift:150`), the
  CEC tunnel and the serial port, the phone remote's ports 8765/8766 (`App/AppSettings.swift:16`), DIAL
  8770 (falls back to a free port) and SSDP 1900 (shared). Kept apart by macOS per bundle id:
  UserDefaults (Sparkle's `SU*` keys too), WebKit data, the login item, TCC grants, Sparkle's launchd
  jobs (`<bundle id>-sparkle-updater`).
- **Scripts:** `scripts/release.sh` hard-codes `MMTVL.xcarchive` (`:35`), `export/MMTVL.app` (`:36`),
  the Autoupdate path (`:120`), the zip name (`:184`), `-configuration Release` (`:89-90`, `:104-105`);
  it bumps every `CURRENT_PROJECT_VERSION` with one global `sed` (`:76-79`), so a new configuration
  shares the counter (Q46) for free. `scripts/release-checks.zsh` is name-agnostic except `feed_url`
  (`:8`) and `check_updater_keys` (`:119-144`). `scripts/deploy-mm.sh`: `app=/Applications/MMTVL.app`
  (`:53`), `pgrep -x MMTVL` (`:64-72`, `:168-185`), Sparkle's job names (`:81`, `:86`), the relaunch
  marker's path (`:151-156`), and the zip glob `MMTVL-*-build*.zip` (`:36`, `:210`, `:221`, `:244`),
  **which would also match `MMTVL-Dev-…` zips**. Tests exist for `make-appcast.sh` and
  `release-checks.zsh`; none for `deploy-mm.sh`. `scripts/ExportOptions.plist` has nothing per bundle.

### B. The Keychain copy (measured on this Mac, macOS 27.2.1, throwaway items only)

Two probe apps with different bundle ids, both signed Developer ID with the hardened runtime:

| Test | Result |
|---|---|
| B reads A's item (default access) | **Blocks on a password prompt.** Same team isn't enough: the trusted-app list and the partition list are separate checks and both must pass ([Quinn, thread 845980](https://developer.apple.com/forums/thread/845980)) |
| A adds an item with `SecAccessCreate` trusting A and B; B reads | **OSStatus 0, no prompt** |
| B rebuilt (new hash, same designated requirement), or moved; reads the shared item | 0 |
| `SecTrustedApplicationCreateFromPath` on a missing path | 100002; the item silently ends up A-only |
| A `SecItemUpdate`s the data of an item B owns | 0; B reads the new value; the item stays B-only |
| A `SecItemDelete`s an item B owns | −25244 `errSecInvalidOwnerEdit` |
| `/usr/bin/security add-generic-password -T B.app`; B reads | Prompts (partition `apple-tool:`) |

- So **production can write items Dev reads without a prompt**; Dev can't read production's. The
  snippet that worked:
  ```swift
  var me: SecTrustedApplication?, dev: SecTrustedApplication?
  SecTrustedApplicationCreateFromPath(nil, &me)
  SecTrustedApplicationCreateFromPath("/Applications/MMTVL Dev.app", &dev)   // 100002 if missing
  var access: SecAccess?
  SecAccessCreate("MMTVL Dev" as CFString, [me!, dev!] as CFArray, &access)
  SecItemAdd([kSecClass: kSecClassGenericPassword, kSecAttrService: "dev.mmtvl.launcher.dev",
              kSecAttrAccount: account, kSecValueData: data, kSecAttrAccess: access!] as CFDictionary, nil)
  ```
- `SecAccessCreate` and `SecTrustedApplicationCreateFromPath` are deprecated but work on 27.2.1.
  **Unverified** on a future macOS; Apple won't promise the file keychain's access rules stay
  ([TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains)). The fallback
  is in *Risks*.
- The data protection keychain with a shared access group needs a provisioning profile in both apps:
  ruled out (`App/Keychain.swift:4-5`).
- **Unverified:** the same with an **Apple Development** signed pair (Debug builds on the dev Mac).
  Step 0.4 checks it; it only matters for testing.

### C. A third build configuration

- Per-configuration settings on the one app target cover everything Dev needs: `PRODUCT_NAME`,
  `PRODUCT_BUNDLE_IDENTIFIER`, `ASSETCATALOG_COMPILER_APPICON_NAME`,
  `SWIFT_ACTIVE_COMPILATION_CONDITIONS`, `INFOPLIST_FILE`. A second target would duplicate settings,
  package links and a scheme. **Configuration, not target** (L1).
- Swift packages map a custom configuration to Debug or Release by an undocumented name rule: names
  containing "debug" or "development" build as Debug, everything else as Release
  ([Swift Forums 36259](https://forums.swift.org/t/how-to-use-a-custom-build-configuration-in-a-swift-package/36259?page=2)).
  "Dev" is too close; the configuration is named **`Staging`**. **Unverified** for this project: step
  0.2 greps the build log for GRDB's optimisation flag and checks `build/Build/Products/Staging/`.
- A product name with a space changes the default module name to `MMTVL_Dev`: pin
  `PRODUCT_MODULE_NAME = MMTVL`.
- Notarization takes no bundle id; the Keychain profile `mmtvl-notary` and `ExportOptions.plist` work
  unchanged (`xcodebuild -help`: `provisioningProfiles` is for manual signing only).

### D. mpv, as shipped and upstream

- **MPVKit:** 1.0.0 (pinned) = mpv 0.41.0, FFmpeg n8.1.2, libplacebo 7.360.1. The only later release is
  the prerelease [`1.1.0-n9.0.2`](https://github.com/mpvkit/MPVKit/releases/tag/1.1.0-n9.0.2)
  (2026-10-07), still mpv 0.41.0. Open, unmerged: MPVKit PR #89 "mpv v0.42.0 && FFmpeg n9.1". mpv 0.42
  needs libplacebo ≥ 7.387.0. The LGPL `MPVKit` product still exists. MPVKit patches mpv three times
  (`Sources/BuildScripts/patch/libmpv/`), none in coreaudio. [V]
- **CoreAudio on macOS 27** ([mpv #18384](https://github.com/mpv-player/mpv/issues/18384)): mpv 0.40
  and 0.41 pass the wrong type to the audio unit's channel map; macOS 27 rejects it (`unable to set the
  input channel layout on the audio unit (-50)`) for planar formats, and mpv falls back to
  `ao=avfoundation`. Fixed in **0.42.0** (released 2026-11-05, PR #18679). The mini is on 27.2.1
  (`ssh mm sw_vers`, 2026-12-05), so **0.41 can't answer Q42**. Still open in 0.42: `coreaudio_exclusive`
  reload loop on macOS 27 (#18772), Audio MIDI Setup's L/R swap ignored (#18802). [V]
- **HDR to SDR in the render API (mpv ≤ 0.42):** `vo=libmpv` always uses the old `gpu` renderer.
  Defaults: `tone-mapping=auto` (→ bt.2390), `target-trc=auto`, `target-peak=auto` (203 nits),
  `gamut-mapping-mode=auto`. Only the curves auto, clip, mobius, reinhard, hable, gamma, linear and
  bt.2390 exist there (`video/out/gpu/video.c:2733-2747` at v0.41.0). `hdr-compute-peak` needs compute
  shaders (GL 4.3); macOS stops at 4.1, so tone mapping uses static metadata only (**unverified** on
  the M4: look for "Disabling HDR peak computation" in a verbose log). VideoToolbox frames reach GL
  zero-copy, 10-bit as P010 (`video/out/hwdec/hwdec_mac_gl.c:92-138`). [V]
- **Dolby Vision:** the `gpu` renderer ignores the RPU (`video.c:1004`). Profile 5 (no HDR10 fallback)
  shows green and purple; profiles 7, 8.1 and 8.4 play as their HDR10/HLG base layer (inferred from the
  code, **unverified** on a file). Correct DV needs `gpu-next`. [V]
- **`gpu-next` in the render API:** merged to mpv **master** on 2026-11-22
  ([PR #18845](https://github.com/mpv-player/mpv/pull/18845), merge `37d7b139`), for 0.43: client API
  2.7, `MPV_RENDER_PARAM_RENDERER` = `gpu` | `gpu-next`, default `gpu-next`, over the same OpenGL
  context (no Vulkan). Known macOS fault: shader errors with VideoToolbox frames
  ([#18903](https://github.com/mpv-player/mpv/issues/18903)), fixed by
  [libplacebo MR 962](https://code.videolan.org/videolan/libplacebo/-/merge_requests/962). **Unverified:**
  whether MR 962 is merged, and whether libplacebo's peak detection works on GL 4.1. A contributor
  reports DV profiles 5 and 8 rendering correctly through a render-API `gpu-next` on macOS 26 (closed
  PR #18607; secondary). [V]
- **Lossless audio:** FFmpeg decodes DTS-HD MA losslessly (`libavcodec/dcadec.c:217-275`) and TrueHD
  to 7.1 PCM (Atmos objects dropped; **unverified**, `ffprobe` shows 7.1). `ao=coreaudio` picks its
  layouts from the device's preferred layout, so **Audio MIDI Setup → Configure Speakers must say 5.1
  or 7.1** or mpv downmixes (`audio/out/ao_coreaudio_chmap.c:487-503`). mpv's manual recommends an
  explicit `--audio-channels=7.1,5.1,stereo` for HDMI. [V]
- **Passthrough:** mpv 0.41/0.42 can pass only AC-3 and DTS core on macOS
  (`audio/out/ao_coreaudio_utils.c:151-153`, `:185-193`; `ao_coreaudio_exclusive.c:305`: "HD formats
  not supported"). Kodi's macOS sink advertises no TrueHD or DTS-HD MA either. A Plex developer said
  Plex HTPC decodes HD audio to PCM on a Mac
  ([forum](https://forums.plex.tv/t/mac-mini-m2-htpc-limitations-issues-and-tips/850823); secondary).
  An open mpv PR (#18801) uses undocumented HDMI format ids for E-AC-3 and TrueHD; not merged, one
  failed third-party test. So Plex HTPC's "lossless audio" is almost certainly **multichannel PCM**. [V]
- **24 fps on 60 Hz:** `video-sync=display-resample` keeps 3:2 cadence; `interpolation=yes` smooths it
  by blending and is wired into the render API (`libmpv_gpu.c:145`). Kodi and Plex Media Player switch
  the display mode with public APIs (`CGDisplayCopyAllDisplayModes`, `CGDisplayModeGetRefreshRate`,
  `CGDisplaySetDisplayMode`); Plex HTPC has "Enable Refresh Rate Switching". **Unverified:** whether
  macOS lists 23.976/24 Hz modes for the plasma through the receiver; the probe lists them (step 2.3).
  Expect an HDMI re-sync (hot-plug events, an audio device drop) on each switch. [V]
- **Subtitles:** text (libass) and image (PGS) both render in the render API (`libmpv_gpu.c:143`),
  drawn after tone mapping at normal SDR brightness; keep `blend-subtitles=no`. With `gpu-next`, PGS
  can take the video's colour space ([#18286](https://github.com/mpv-player/mpv/issues/18286), open). [V]

### E. The player and Plex code the probe builds on

- **Options:** `MPVOptions.all` (`MMTVL/IPTV/Player/MPVOptions.swift:31-48`): `vo=libmpv`,
  `hwdec=videotoolbox`, scripts off (`:24-28`), `video-sync=display-resample` (`:45`),
  `video-timing-offset=0` last (`:47`; `MPVOptionsTests.swift:11-14` asserts it). Nothing sets `ao`,
  `audio-channels`, `audio-spdif`, `aid`, `sid`, any `sub-*`, or any colour or tone-mapping option.
- **Core:** `MPVHandle.init(options:logLevel:onEvent:)` (`IPTV/Player/MPVHandle.swift:27`) takes any
  option list; API `command`, `string`, `double`, `int64`, `setString` (`:54-89`); no observe API
  (properties are polled). Events: `fileLoaded`, `playbackRestart`, `endFile`, `log` (`:5`). Every log
  line passes `MPVLogText.redacted` (`IPTV/Player/MPVLogText.swift:7-9`), which replaces
  `scheme://…` up to whitespace. **It doesn't cover a token in `http-header-fields`.**
- **Layer:** `MPVVideoLayer: CAOpenGLLayer` (`IPTV/Player/MPVVideoView.swift:7`), GL 3.2 core, default
  8-bit format, no colour space (`:40-47`); `createRenderContext` (`:134`) passes API type and init
  params only; `draw` (`:91`) passes FBO and FLIP_Y (`:108-111`), on the main thread. The view reports
  the screen's rate (`:195`, `:213-230`; `IPTV/Player/DisplayRefresh.swift:20-25`).
- **`MPVPlayerController`** (`IPTV/Player/LivePlayer.swift:49`) is Live TV's: its core is private
  (`:74`), loads go through `StreamResolver` and `HLSRelay` (`:257-311`, `loadRoute` `:442`), seeking is
  timeshift-only (`:184`), retries are live-stream rules (`:424`). **The probe doesn't use it.** Reuse:
  `PlaybackStats` (`IPTV/Player/PlaybackStats.swift:143`, the properties read), `RenderRecorder`
  (`:50`), `SleepAssertion` (`IPTV/Player/SleepAssertion.swift:7`).
- **Screens:** `AppRouter.Screen` (`Launcher/AppRouter.swift:15-22`). A new case touches
  `stillScreenName` (`:694`), `route` (`:913`), `screenBody` (`:1665`), `screenBackground` (`:1696`),
  `content` (`:1740`), `updateLivePreview` (`:361`, returns early only for `.liveTV`) and
  `ScreenVideoLayout.placements` (`Launcher/ScreenVideoLayout.swift:29`; `[]` for screens without Live
  TV video, `:40`). `goHome()` is `:1318`. Debug demos to copy: `-powerMenuDemo`
  (`AppDelegate.swift:335`). Debug-only Settings row pattern: `SettingsModel+Pages.swift:1401-1408`,
  action in `SettingsModel.perform` (`Settings/SettingsModel.swift:403`, `:619`), side effects through
  `SettingsEnvironment` closures.
- **Plex:** `PlexAPI` (`Plex/PlexAPI.swift:5`) builds requests; the token goes in the `X-Plex-Token`
  header (`:191-202`), never a URL (`:248`). `Metadata` (`:103`) has no Media, Part or Stream.
  `imageURL(server:path:width:height:)` is `:249`. `PlexAccount` (`Plex/PlexAccount.swift:9`) keeps the
  server URL, `serverToken` and `config` **private**; `connect()` (`:238`) picks the first https,
  non-relay connection whose `/identity` matches. Network: `PlexNetwork` (`Plex/PlexNetwork.swift:4-10`),
  URLSession, system trust.
- **Lists and images today:** nothing uses `LazyVGrid`, `LazyVStack` or `NSCollectionView`. The home
  grid is eager stacks with an offset (`Launcher/HomeView.swift:88-100`); the guide draws a window of
  buffered rows (`IPTV/Guide/GuideView.swift:255-283`). Plex art: `ShelfImageLoader`
  (`Launcher/ShelfImageLoader.swift:9`), memory only, 60 entries. Disk cache pattern:
  `ChannelLogoCache` (`IPTV/ChannelLogoCache.swift:12`, off-main decode `:115`, `:130`).
- **License test:** `ThirdPartyLicensesTests.everyEmbeddedFrameworkBelongsToExactlyOneComponent`
  (`MMTVLTests/ThirdPartyLicensesTests.swift:33-47`) fails when the embedded frameworks differ from
  `Settings/ThirdPartyLicenses.swift`'s list (`:55-227`).

### F. The Plex Media Server API (from the spec at [developer.plex.tv/pms](https://developer.plex.tv/pms/), v1.2.5)

- The token is expected in the `X-Plex-Token` header; `X-Plex-Client-Identifier` is required;
  `Accept: application/json`. [V]
- `GET /library/sections` lists libraries. `GET /library/sections/{id}/all?type=1` (movies; 4 =
  episodes) lists items, paged with `X-Plex-Container-Start` / `-Size`. `GET /library/metadata/{id}`
  returns the Media → Part → Stream tree. Stream fields: `streamType` (1 video, 2 audio, 3 subtitle),
  `codec`, `profile`, `bitDepth`, `colorPrimaries`, `colorTrc`, `colorSpace`, `audioChannelLayout`,
  `key`; the `DOVI*` fields (`DOVIPresent`, `DOVIProfile`, `DOVIBLCompatID`, …) aren't in the spec but
  python-plexapi parses them (`plexapi/media.py:297-344`). [V] **Unverified:** server-side filters
  such as `hdr=1` or `audioCodec=truehd`; the probe classifies in the client.
- Direct play is the Part's `key` (`/library/parts/{id}/{stamp}/file.ext`). The spec warns that a part
  asked for **without a decision** may get 503 and that "ad-hoc decisions … may be removed": call
  `GET /video/:/transcode/universal/decision` first. Its parameters: `path`, `mediaIndex`, `partIndex`,
  `directPlay`, `directStream`, `protocol`, `subtitles`, …; client abilities go in the
  `X-Plex-Client-Profile-Extra` header (`add-direct-play-profile(type=videoProfile&container=…)`,
  `add-limitation(…)`, joined with `+`). **Unverified:** byte ranges on parts (the spec doesn't say);
  check with one `Range: bytes=0-1` request (step 2.1). [V]
- Sidecar subtitles: `GET /library/streams/{id}.{ext}`. Images: `GET /photo/:/transcode` with `width`,
  `height`, `minSize`, `upscale`, `format` (`jpg` or `png`), `quality`; no WebP or HEIC output. [V]
- Sign-in: classic tokens still work; Plex recommends JWT (7-day tokens) since 2025-10, with no end
  date found for the classic flow. A matter for M18, noted in the findings report. [V]

## Design

### Phase 0: MMTVL Dev

**L1. A `Staging` build configuration, not a target** (findings C). Project, app and test target each
get `Staging`, copied from Release. On the app target it differs in:

| Setting | Staging |
|---|---|
| `PRODUCT_NAME` | `"MMTVL Dev"` |
| `PRODUCT_MODULE_NAME` | `MMTVL` |
| `PRODUCT_BUNDLE_IDENTIFIER` | `dev.mmtvl.launcher.dev` |
| `INFOPLIST_FILE` | `Config/Dev-Info.plist` (no Sparkle keys) |
| `INFOPLIST_KEY_CFBundleDisplayName` | `"MMTVL Dev"` |
| `ASSETCATALOG_COMPILER_APPICON_NAME` | `AppIconDev` |
| `SWIFT_ACTIVE_COMPILATION_CONDITIONS` | `"MMTVL_DEV $(inherited)"` |

No new scheme: `xcodebuild -scheme MMTVL -configuration Staging …`. Debug builds stay production's
variant (they share production's data on the dev Mac, as now). `Config/Dev-Info.plist` holds two keys
filled from build settings the script passes: `MMTVLBuildBranch = $(MMTVL_BUILD_BRANCH)`,
`MMTVLBuildCommit = $(MMTVL_BUILD_COMMIT)`.

**L2. `AppVariant`** (`MMTVL/App/AppVariant.swift`, `nonisolated enum`): the only place that knows
which app this is. Production's values are today's, byte for byte.

```swift
nonisolated enum AppVariant {
    static let isDev: Bool                 // #if MMTVL_DEV
    static let displayName: String         // "MMTVL" | "MMTVL Dev"
    static let supportFolderName: String   // "MMTVL" | "MMTVL Dev"
    static let keychainService: String     // "dev.mmtvl.launcher" | "dev.mmtvl.launcher.dev"
    static let cacheFolderName: String     // "dev.mmtvl.launcher" | "dev.mmtvl.launcher.dev"
    static let otherBundleID: String       // the other variant's bundle id
    // The two variants' values, as functions of `isDev`, so tests can check both:
    static func supportFolderName(isDev: Bool) -> String   // and the same for the others
}
```

Used by `LaunchItemStore.defaultDirectory`, `Keychain.service`, `ChannelLogoCache`'s path, the
Settings footer (`SettingsModel+Pages.swift:451`), the window title and DIAL's `friendlyName` (phones
list "MMTVL Dev"). Unchanged: the log subsystem (D65), `X-Plex-Product`, the gunzip folder, power
assertion names.

**L3. Dev never updates itself.** `SoftwareUpdater.offReason` gains `devVariant:` and a case
`.devVariant` ("MMTVL Dev doesn't update itself"), checked first; `Config/Dev-Info.plist` has no `SU*`
key, and `release.sh --dev` fails if the exported app has one. Sparkle stays linked (one target).

**L4. Dev is never a login item:** `LoginItem.apply(enabled: settings.launchAtLogin && !AppVariant.isDev)`.

**L5. Version label.** Dev shows `Version 1.4.1 Build 53 · Dev · <branch> @ <7-char commit>` under the
home clock and adds Branch and Commit rows to Settings → About. `AppVersion` reads the two Info.plist
keys; empty ones (a build made by hand) show "Dev" alone.

**L6. One at a time.** At launch (after the tests guard, before anything else), if an app with
`AppVariant.otherBundleID` is running, log "The other MMTVL is running; quitting" (category
`AppVariant`, notice) and `exit(0)`. The newcomer always yields. Not in `-windowed` mode (the dev Mac).

**L7. The sync is done by production** (user, 2026-12-05; findings B), in a launch mode:
`open -W -g -n "/Applications/MMTVL.app" --args -syncToDev YES`. In
`applicationDidFinishLaunching`, right after the tests guard (`AppDelegate.swift:96`) and before L6's
check, production runs `DevSync.run()` and calls `exit`. No window, no listener, no Keychain item of
its own is touched. In Dev the argument does nothing.

`MMTVL/App/DevSync.swift` (`nonisolated enum DevSync`), in this order:
1. **Refuse** unless production isn't otherwise running and Dev isn't running (the script stops both).
2. **Find Dev:** `MMTVL Dev.app` beside `Bundle.main.bundleURL`. **Check its signature** with
   `SecStaticCodeCheckValidity` against the requirement `identifier "dev.mmtvl.launcher.dev" and
   anchor apple generic and certificate leaf[subject.OU] = "H846CY8RB4"`. No Dev app, or a failed
   check: stop, nothing copied.
3. **Files**, from production's folder to `~/Library/Application Support/MMTVL Dev/` (created 0700):
   `settings.json`, `launch-items.json`, `key-bindings.json`, `plex.json`, `iptv-state.json`,
   `iptv-channels.json`, `epg-overrides.json`, `guide.sqlite` (with `-wal`, `-shm`), `tile-art/`. Each
   is copied to a temporary name and renamed. A file production doesn't have is removed from Dev.
   **Never copied:** `update-relaunch.json`, `*.bak`. **Changed on the way** (`settings.json`):
   `launchAtLogin` → `false`; `castDeviceID` → Dev's existing value if it has one, else removed (Dev
   makes its own at launch, so phones see two devices, not one that changes name). Everything else is
   the same on purpose: `plex.json`'s `clientIdentifier` (the tokens belong to that device), the
   paired phones and `phoneRemotePort` (a paired phone works with whichever runs).
4. **Keychain**, for each of the seven accounts (findings A): read production's value. Present:
   `SecItemUpdate` Dev's item (service `dev.mmtvl.launcher.dev`); on `errSecItemNotFound`, `SecItemAdd`
   with an access that trusts production and the checked Dev app (findings B; every status checked, a
   failed `SecTrustedApplicationCreateFromPath` stops that item). Absent in production: delete Dev's
   item; `errSecInvalidOwnerEdit` (an item Dev made itself) is reported, not an error.
5. **Result:** `~/Library/Application Support/MMTVL Dev/sync-result.json`: `date`, production's
   `version` and `build`, `files` (names and copied/removed), `keychain` (account name → `copied` |
   `removed` | `absent` | `kept` | `failed <OSStatus>`), `ok`. **Account names and status codes only:
   never a value.** The same as log lines, category `DevSync`, notice level. Exit status 0 or 1.

Debug builds only: `-syncToDevApp <path>` names the Dev app (the Staging build in `build/`), for the
dev-Mac check.

**L8. Scripts get a Dev mode; production's behaviour is unchanged.**
- `scripts/variant.zsh` (new, sourced): given `prod` or `dev`, sets `app_name` ("MMTVL" | "MMTVL Dev"),
  `bundle_id`, `configuration` (Release | Staging), `zip_prefix` ("MMTVL-" | "MMTVL-Dev-"),
  `zip_glob` (**`MMTVL-[0-9]*-build*.zip`** | `MMTVL-Dev-*-build*.zip`, so production's glob no longer
  matches Dev zips), `support_folder`.
- `scripts/release.sh --dev`: any branch, clean tree; **refuses unless the branch's build number
  equals `origin/master`'s** after a fetch (Q46: merge `master` first); bumps as now; passes
  `-configuration Staging MMTVL_BUILD_BRANCH=… MMTVL_BUILD_COMMIT=…`; skips the tag check, the updater
  key checks and the appcast; adds `check_no_updater_keys` (no `SU*` key in the exported plist) and a
  bundle id check; everything else (Autoupdate re-sign, every code item's signature, hardened runtime
  and entitlements, notarize, staple, `spctl`) as production. Output:
  `build/release/MMTVL-Dev-<version>-build<N>.zip` and its SHA-256. It prints the two follow-ups: commit
  the bump on the branch as "Build N (Dev)", and bring the same commit to `master`.
- `scripts/deploy-mm.sh --dev [zip]` (newest `build/release/MMTVL-Dev-*.zip`, or the one given):
  checks the zip's bundle id is Dev's, then on the mini: boots out production's Sparkle jobs (as a
  production deploy does: a staged update would otherwise install and relaunch production the moment
  it quits), stops **both** apps (SIGTERM, then SIGKILL after 10 s, as now), installs
  `/Applications/MMTVL Dev.app`, runs the sync unless `--no-sync` (60 s limit; prints
  `sync-result.json`; a production build without the sync prints "Production has no sync yet:
  skipped" and goes on), opens Dev, and checks it stays up 5 s. `--dev --rollback` picks among Dev
  zips only. Dev zips kept: 3, on the mini (`~/Downloads`) and in `build/release/`.
- A production deploy now also stops Dev first.
- `scripts/deploy-mm.sh --switch prod|dev`: stops the one running (Sparkle jobs booted out first when
  that's production) and opens the other. No install, no sync. Used to give the TV back.
- `scripts/deploy-mm.sh --dev --sync-only`: stops both, syncs, opens Dev.
- Tests: `scripts/test_variant.sh` (names, globs: a Dev zip never matches production's glob and the
  reverse) and new cases in `scripts/test_release_checks.sh` (`check_no_updater_keys`).
  `scripts/test-build.sh` is left alone (the mini gets notarized builds only).

**L9. Dev's icon:** `Assets.xcassets/AppIconDev.appiconset`, the app icon with a "DEV" band across the
lower third, made by a committed generator (`scripts/gen-dev-icon.swift`, CoreGraphics, from the
`AppIcon` PNGs), so it can be redone when the icon changes.

**L10. Production release.** The sync ships in production, so phase 0 ends with a patch release,
**1.4.1** (D58's checklist, the user's yes). The mini gets it through Sparkle or `deploy-mm.sh`.

### Phases 1–4: the probe

**L11. The probe is Dev-only code:** every probe file is wrapped in `#if MMTVL_DEV || DEBUG` and lives
in `MMTVL/Plex/Probe/`. Opened from **Settings → System → Plex Probe** (the row exists only under that
condition) or `-plexProbe YES`.

**L12. Our own libmpv, first** (user, 2026-12-05: "3 the fall back to 1", read as: test on our own
build of newer mpv; if it can't be built in the time box, do the two-pass plan, the baseline on
MPVKit 1.0.0 now and the newer mpv when it builds or MPVKit ships it). Built from MPVKit's own build
scripts, **LGPL configuration only**, in a clone outside the repo. The ladder, best first:

| Rung | mpv | Answers |
|---|---|---|
| A | master at a pinned commit ≥ `37d7b139`, libplacebo with MR 962 | everything, DV through `gpu-next` |
| B | 0.42.0 (MPVKit PR #89's changes) | audio (Q42), HDR10 on the old renderer; DV profile 5 not |
| C | MPVKit 1.0.0 as pinned | HDR10 on the old renderer, subtitles, seeking, grids; audio only through the fallback output |

The branch consumes the result as a **local Swift package**, `Vendor/MPVKit-local/` (a `Package.swift`
with `binaryTarget(path:)` entries; the xcframeworks are gitignored, their build recipe and SHA-256s
committed). `MPVVideoLayer.createRenderContext` passes `MPV_RENDER_PARAM_RENDERER` when the header has
it.

**L13. The probe branch is never merged.** `m17-probe`, in the worktree `.claude/worktrees/m17-probe`,
cut from `master` after phase 0 merges; pushed. Plan and master-plan edits are committed on `master`
in the main worktree. M18 rebuilds what it needs properly.

**L14. The probe has its own player,** not `MPVPlayerController` (findings E):
`PlexProbePlayer` owns an `MPVHandle` and an `MPVVideoView` that never changes host, with its own
options (`PlexProbeOptions.base`): `MPVOptions`' `vo`, `hwdec`, scripts-off, input, `idle`,
`video-sync=display-resample`, `msg-level`, `video-timing-offset=0` (last), plus
`demuxer-max-bytes=512MiB`, `demuxer-max-back-bytes=256MiB`, `audio-channels=7.1,5.1,stereo`,
`tls-verify=yes`, `tls-ca-file=/etc/ssl/cert.pem`, `sub-auto=no`, `blend-subtitles=no`. A sixth core
beside Live TV's pool; Live TV's preview is stopped while the probe is open.

**L15. The token never enters a URL or a log.** mpv gets it as
`http-header-fields=X-Plex-Token: <token>` (a property, set before each load); the URL is the bare
part URL. Probe log lines pass `PlexProbeLog.redacted(_:secrets:)`, which first replaces every
occurrence of the token (and its percent-encoded form) with `<token>`, then applies
`MPVLogText.redacted`. `msg-level` stays at `all=warn`. Logs carry rating keys, codecs and numbers:
**never titles, file names, hosts beyond the server's host, or tokens.** Titles show on screen and in
the local results file only.

**L16. TLS is verified.** mpv's default is `tls-verify=no`; the probe turns it on with macOS's
`/etc/ssl/cert.pem` (plex.direct certificates are Let's Encrypt's). **Unverified** that MPVKit's FFmpeg
honours it for this server: step 2.2 checks, and that a wrong CA file makes the load fail. If it can't
be made to verify, the fallback is a loopback pass-through that fetches with URLSession (system
trust), like `HLSRelay`, with its throughput measured.

**L17. Read-only against the server.** GETs only: no timeline, no scrobble, no rating. The one
exception is step 2.4's transcode sessions, each stopped by the probe when its check ends.

**L18. The test matrix is found, not typed.** `PlexProbeCatalog` scans the movie and show libraries
and files each item into classes by its Media and Stream fields, up to 3 per class, preferring the
highest bitrate:

| Class | Rule (Stream fields unless noted) |
|---|---|
| SDR film | H.264 or HEVC 8-bit, `videoFrameRate` 24p (Media) |
| HDR10 | `colorTrc` smpte2084, no `DOVIPresent` |
| HLG | `colorTrc` arib-std-b67 |
| DV profile 5 / 7 / 8 | `DOVIProfile` 5 / 7 / 8 (8 split by `DOVIBLCompatID` 1 and 4) |
| TrueHD (Atmos if the title says so) | audio `codec` truehd |
| DTS-HD MA / DTS:X | audio `codec` dca, `profile` ma (and the display title for X) |
| Lossy surround | ac3, eac3, aac with ≥ 6 channels |
| 7.1 | any audio with 8 channels |
| PGS subtitles / ASS / SRT / sidecar | subtitle `codec` pgs / ass / srt; a subtitle stream with a `key` |
| 60 fps, interlaced, MPEG-2, VC-1, AV1 | by codec and frame rate |
| Heavy remux | Media `bitrate` > 60,000 kb/s |

A class with no file is listed as "none in the library", so the report says what couldn't be tested.

**L19. Every playback leaves a record.** `~/Library/Application Support/MMTVL Dev/probe/results.jsonl`,
one line per playback: rating key, title, classes, the file's stream facts, the options in force, what
mpv reports (`hwdec-current`, `video-params/*`, `video-out-params/*`, `audio-params/*`,
`audio-out-params/*`, `current-ao`, the renderer), time to first frame, seek times, frame counters
(`PlaybackStats`' set and `RenderRecorder`'s), and **the user's verdict**, entered with the remote:
Good, or Problem with tags (wrong colours, too dark, too bright, banding, stutter, no sound, wrong
speakers, lip sync, subtitles). The file stays on the Mac; the findings report takes classes, codecs
and numbers from it, never titles.

**L20. Options under test are menu toggles,** each change logged ("Probe: tone-mapping=hable") and
recorded: renderer (`gpu` / `gpu-next`, rungs A only; recreates the render context), tone-mapping
curve (the renderer's list), `hdr-compute-peak`, `target-peak` (auto / 100 / 203), `hwdec` on/off,
`deband`, `interpolation`, audio mode (PCM with `audio-channels` auto-safe or `7.1,5.1,stereo`;
passthrough `audio-spdif=ac3,dts`), audio and subtitle track, and the **display mode** (60 Hz, and any
24 or 23.976 Hz mode macOS lists for the screen; `CGDisplaySetDisplayMode`, put back when the probe
closes or MMTVL quits).

**L21. Grids: three contenders on the same data** (Q45): (A) SwiftUI `LazyVGrid` in a `ScrollView`,
scrolled with `scrollTo`; (B) MMTVL's own pattern, a window of buffered rows with an offset
(`GuideView`'s); (C) `NSCollectionView` in an `NSViewRepresentable`, layer-backed items, a decoded
window around the visible rows. All use the real posters from step 3.1's disk cache, 7 columns on the
1920 × 1080 canvas, 5,000 items (the library repeated if smaller), and the same decoded-bitmap window
(margins of 1, 2 and 4 rows). A script holds Down at the remote's repeat rate for 30 s, then pages;
`PlexProbeFrameMeter` (a display link) records frame intervals, and memory is read from
`task_info`'s `phys_footprint`.

### New and changed files

Phase 0 (merged to `master`):
- `MMTVL/App/AppVariant.swift` (new), `MMTVL/App/DevSync.swift` (new)
- `MMTVL/Launcher/LaunchItemStore.swift`, `MMTVL/App/Keychain.swift`, `MMTVL/IPTV/ChannelLogoCache.swift`,
  `MMTVL/App/AppVersion.swift`, `MMTVL/App/AppDelegate.swift`, `MMTVL/App/LoginItem.swift` (call site),
  `MMTVL/App/KioskWindowController.swift`, `MMTVL/Updates/SoftwareUpdater.swift`,
  `MMTVL/Updates/UpdateStatus.swift`, `MMTVL/Settings/SettingsModel+Pages.swift`
- `MMTVL.xcodeproj/project.pbxproj` (the `Staging` configurations), `Config/Dev-Info.plist` (new),
  `MMTVL/Assets.xcassets/AppIconDev.appiconset/` (new), `scripts/gen-dev-icon.swift` (new)
- `scripts/variant.zsh` (new), `scripts/release.sh`, `scripts/release-checks.zsh`,
  `scripts/deploy-mm.sh`, `scripts/test_variant.sh` (new), `scripts/test_release_checks.sh`
- Tests: `MMTVLTests/AppVariantTests.swift`, `MMTVLTests/DevSyncTests.swift`, additions to the
  updater's and Settings' suites
- `CLAUDE.md`, `README.md` (one line: MMTVL Dev exists for testing)

Probe branch only (`m17-probe`):
- `Vendor/MPVKit-local/` (`Package.swift`, `BUILD.md`, `checksums.txt`; xcframeworks gitignored)
- `MMTVL/Plex/Probe/`: `PlexProbeAPI.swift`, `PlexProbeModels.swift`, `PlexProbeCatalog.swift`,
  `PlexProbePlayer.swift`, `PlexProbeOptions.swift`, `PlexProbeLog.swift`, `PlexProbeModel.swift`,
  `PlexProbeView.swift`, `PlexProbeResults.swift`, `PlexProbeDisplayModes.swift`,
  `PlexProbeTranscode.swift`, `PlexProbeImages.swift`, `PlexProbeFrameMeter.swift`,
  `PlexProbeGridLazy.swift`, `PlexProbeGridWindowed.swift`, `PlexProbeGridCollection.swift`
- `MMTVL/Plex/PlexAccount.swift` (one accessor), `MMTVL/Launcher/AppRouter.swift`,
  `MMTVL/Launcher/ScreenVideoLayout.swift`, `MMTVL/IPTV/Player/MPVVideoView.swift`,
  `MMTVL/Settings/…` (the row), `MMTVL/Settings/ThirdPartyLicenses.swift` (versions)
- Tests: `MMTVLTests/PlexProbeAPITests.swift`, `PlexProbeCatalogTests.swift`, `PlexProbeLogTests.swift`,
  `PlexProbeResultsTests.swift`, fixtures with made-up values and `.example` hosts

New on `master` for the docs step: log categories `AppVariant` and `DevSync`; launch arguments
`-syncToDev YES`, Debug `-syncToDevApp <path>`; the folder `~/Library/Application Support/MMTVL Dev/`
with `sync-result.json`; Keychain service `dev.mmtvl.launcher.dev` (same seven accounts); no new
`settings.json` keys.

## Implementation steps

Every step builds and passes the full suite:
`xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test` (quote the result line).

### Phase 0: MMTVL Dev (branch `m17-dev-variant`, one PR)

- [x] **0.1 `AppVariant` and variant-aware paths** `[implementer]`: files: `MMTVL/App/AppVariant.swift`,
  `Launcher/LaunchItemStore.swift`, `App/Keychain.swift`, `IPTV/ChannelLogoCache.swift`,
  `App/KioskWindowController.swift`, `App/AppDelegate.swift` (`:957` only),
  `Settings/SettingsModel+Pages.swift` (`:451`), `MMTVLTests/AppVariantTests.swift`
  - Add `AppVariant` (L2). Replace the five literals with it. No behaviour change in Debug or Release.
  - Tests, `AppVariantTests`: `productionValuesAreUnchanged` (the Debug build's folder name is
    "MMTVL", service and cache folder `dev.mmtvl.launcher`, `LaunchItemStore.defaultDirectory` ends in
    `Application Support/MMTVL`); `devValuesDifferEverywhere` (each `…(isDev: true)` differs from
    `…(isDev: false)`; Dev's are "MMTVL Dev", `dev.mmtvl.launcher.dev`); `otherBundleIDIsTheOtherOne`.
  - Done when: the suite passes, and `grep -rn '"dev.mmtvl.launcher/ChannelLogos"\|appending(path: "MMTVL"' MMTVL/`
    finds only `GuideImporter.swift:35`.

- [x] **0.2 `Staging` configuration: MMTVL Dev builds** `[implementer]`: files:
  `MMTVL.xcodeproj/project.pbxproj`, `Config/Dev-Info.plist`, `App/AppVersion.swift`,
  `App/AppDelegate.swift`, `Updates/SoftwareUpdater.swift`, `Updates/UpdateStatus.swift`,
  `Settings/SettingsModel+Pages.swift`, tests
  - Add the three `Staging` configurations (L1), copied from Release, by editing the pbxproj (new ids
    in the file's existing id style; add each to its `XCConfigurationList`). Leave
    `defaultConfigurationName`. Until step 0.3, `ASSETCATALOG_COMPILER_APPICON_NAME` stays `AppIcon`.
  - L3 (`offReason(debugBuild:windowed:devVariant:)`, `.devVariant` first), L4, L5, L6.
  - Tests: `SoftwareUpdaterTests`: `aDevVariantNeverUpdates` (off reason `.devVariant` whatever the
    other two say); `AppVersionTests`: `devLabelNamesBranchAndCommit`, `devLabelWithoutBuildInfoSaysDev`,
    `productionLabelIsUnchanged`.
  - Done when, all on this Mac:
    1. `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -configuration Staging -derivedDataPath build build`
       succeeds and `build/Build/Products/Staging/MMTVL Dev.app` exists.
    2. `/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "…/MMTVL Dev.app/Contents/Info.plist"`
       prints `dev.mmtvl.launcher.dev`, and `plutil -p` shows no key starting `SU`.
    3. The build log compiles GRDB optimised (`grep -c -- '-Onone' ` on GRDB's compile lines is 0);
       record what was seen here (findings C).
    4. Debug and Release still build; the suite passes.
    5. `open "build/Build/Products/Staging/MMTVL Dev.app" --args -windowed YES`: the window title is
       "MMTVL Dev"; `~/Library/Application Support/MMTVL Dev/settings.json` appears; production's
       folder's files keep their modification times; Settings → About shows the Dev label and
       Software Update says Dev doesn't update itself. Quit it afterwards.

- [x] **0.3 Dev icon** `[designer]`: files: `scripts/gen-dev-icon.swift`,
  `MMTVL/Assets.xcassets/AppIconDev.appiconset/`, `project.pbxproj` (Staging's icon name)
  - L9. The band must read at 32 points in the Dock and in Finder's list.
  - Done when: `swift scripts/gen-dev-icon.swift` rewrites the set with no diff on a second run; the
    Staging build's icon shows the band (a screenshot in the hand-back); Debug and Release icons are
    unchanged.

- [x] **0.4 `-syncToDev`** `[implementer]` `[security]`: files: `MMTVL/App/DevSync.swift`,
  `App/AppDelegate.swift`, `MMTVLTests/DevSyncTests.swift`
  - L7, steps 1–5, in that order. Split the file work and the settings changes into pure functions
    that take folders, so tests run on temporary directories; the Keychain work takes a `service`
    pair, so tests use throwaway services (as `IPTVSourceStoreTests` does).
  - Tests, `DevSyncTests`: `copiesEveryListedFileAndTileArt`; `removesFilesProductionNoLongerHas`;
    `neverCopiesTheRelaunchMarkerOrBackups`; `turnsOffLaunchAtLogin`;
    `keepsDevsOwnCastDeviceID` and `dropsCastDeviceIDWhenDevHasNone`;
    `leavesEverythingElseInSettingsAlone`; `resultNamesAccountsAndStatusesOnly` (encode a result built
    from made-up secrets and assert none of them appears in the JSON);
    `aMissingDevAppCopiesNothing`.
  - Done when:
    1. The suite passes.
    2. On this Mac, with a Debug build and the Staging build from step 0.2:
       `build/Build/Products/Debug/MMTVL.app/Contents/MacOS/MMTVL -syncToDev YES -syncToDevApp "$PWD/build/Build/Products/Staging/MMTVL Dev.app"`
       exits 0 with no window; `sync-result.json` says `"ok": true` and lists accounts with statuses
       only; `/usr/bin/log show --last 5m --predicate 'subsystem == "dev.mmtvl.launcher" AND category == "DevSync"' --info`
       shows the same and no value.
    3. The Staging build then opens `-windowed YES` **with no Keychain prompt**, and shows the Debug
       build's tiles and Live TV source. (This also settles findings B's unverified Apple Development
       case. **A prompt on this Mac's screen is a FAIL: click Deny and report.**)
    4. Pointing `-syncToDevApp` at any other app (e.g. `/System/Applications/Calculator.app`) copies
       nothing and exits 1.

- [x] **0.5 Scripts** `[implementer]` `[security]`: files: `scripts/variant.zsh`, `scripts/release.sh`,
  `scripts/release-checks.zsh`, `scripts/deploy-mm.sh`, `scripts/test_variant.sh`,
  `scripts/test_release_checks.sh`
  - L8, all of it. Quote every path (the app name has a space). Production's code paths change only
    in the zip glob and in stopping Dev before a production deploy.
  - Done when:
    1. `zsh scripts/test_variant.sh`, `zsh scripts/test_release_checks.sh` and
       `zsh scripts/test_make_appcast.sh` pass.
    2. A dry run on the branch without notarizing is **not** possible (the script notarizes), so
       check by reading: `zsh -n` on each script, and
       `MMTVL_RELEASE_ALLOW_BRANCH=1 MMTVL_RELEASE_ALLOW_DIRTY=1` isn't needed by `--dev`.
    3. `scripts/deploy-mm.sh --help` (or its header comment) documents `--dev`, `--no-sync`,
       `--sync-only`, `--switch`, and the remote script's Dev branch never names
       `/Applications/MMTVL.app` except to stop production, boot out its Sparkle jobs and run the sync
       (shown by `grep -n`).
    4. Nothing was run against the mini.

- [x] **0.6 Security review of phase 0, PR, merge** `[security]` (security-reviewer, then `release`)
  - Scope: the sync (who can trigger it, what a planted "MMTVL Dev.app" gets, the access list, the
    result file and logs), the variant paths (production's data unreachable from Dev by accident),
    the scripts (quoting, the remote script, stopping the right process), Dev's Info.plist (no feed).
    Threshold: fix every High and Medium before the merge; Lows are listed for the user.
  - Then, with the user's yes: gitleaks (`CLAUDE.md`'s two commands), push, a PR, QA over the whole
    range, squash-merge. No CI: "green" is QA PASS.
  - Done when: `gh pr view` shows it merged, and `master` builds and passes the suite.

- [x] **0.7 Docs for phase 0** `[doc]`: files: `CLAUDE.md`, `README.md`,
  `docs/plans/MASTER_PLAN.md` (D65 "as built")
  - `CLAUDE.md`: a "MMTVL Dev (M17, D65)" bullet under *Project setup notes* (the configuration,
    `AppVariant`, what differs, one at a time, the sync and what it changes, the result file, the
    Dev's own TCC grants), the new commands (`release.sh --dev`, `deploy-mm.sh --dev` / `--no-sync` /
    `--sync-only` / `--switch`, the `DevSync` log line), and the build-number rule (Q46).
  - Done when: every command in the new text was copied from a script's real options.

- [x] **0.8 Production release 1.4.1** `[human]` (`release` after the user's yes)
  - `CLAUDE.md`'s release checklist, unchanged: `MARKETING_VERSION` 1.4.1 on a clean `master`; the
    user runs `scripts/release.sh` in Terminal (the notary profile); read back the zip and appcast;
    draft `v1.4.1`; the mini installs it (Settings → System → Software Update, or
    `scripts/deploy-mm.sh`); publish after the check.
  - Done when: `ssh mm "defaults read /Applications/MMTVL.app/Contents/Info CFBundleShortVersionString"`
    prints 1.4.1, and the appcast read-back shows it.

- [x] **0.9 Dev build D1 on the mini** `[human]` (`release` after the user's yes)
  - Build: on a branch cut from `master` (or `master` itself), the user runs
    `scripts/release.sh --dev` in Terminal; the orchestrator commits "Build N (Dev)" and brings it to
    `master` (push: ask). Deploy: `scripts/deploy-mm.sh --dev`.
  - The user, at the mini (a mouse or Screen Sharing for the first two):
    1. Allow **Accessibility** for MMTVL Dev (the onboarding screen) and **Local Network** when asked.
    2. No Keychain password prompt appears. *(If one does: Deny, and stop here.)*
    3. Dev shows production's tiles, Live TV plays, Plex's shelf loads, the PIN works, a paired phone
       connects. Under the clock: "… · Dev · <branch> @ <commit>".
    4. `scripts/deploy-mm.sh --switch prod`: production is back, with its settings as they were.
       Restart the mini once: **production** opens at login, Dev doesn't.
  - The orchestrator reads: `sync-result.json` (`"ok": true`),
    `ssh mm "/usr/bin/log show --last 15m --predicate 'subsystem == \"dev.mmtvl.launcher\" AND (category == \"DevSync\" OR category == \"AppVariant\")' --info"`,
    and `ssh mm "ls -la ~/Library/Application\ Support/MMTVL/"` (production's files untouched by Dev).
  - Done when: all four hold and the user says so.

### Phase 1: our own libmpv (worktree `.claude/worktrees/m17-probe`, branch `m17-probe`)

- [x] **1.1 Build libmpv** `[implementer]` `[security]`: files: `Vendor/MPVKit-local/BUILD.md`,
  `checksums.txt`, `Package.swift`, `.gitignore`
  - In a clone of `github.com/mpvkit/MPVKit` **outside the repo** (`~/Developer/mpvkit-build`), follow
    its README's build steps for macOS arm64 only, the LGPL configuration (no `--enable-gpl`; read
    the scripts to confirm what the `MPVKit` product enables, and keep exactly that). Rung A first
    (L12): mpv master at one named commit ≥ `37d7b139`, FFmpeg as PR #89 has it, libplacebo ≥ 7.387.0
    with MR 962 (as a patch if it isn't merged). **Time box: one working session (about 4 hours of
    agent time).** If A doesn't build, rung B (mpv 0.42.0); if B doesn't either, record why and take
    rung C (no local package: skip step 1.2's package swap).
  - Every source is pinned by commit or tag and listed in `BUILD.md` with the exact commands,
    configure flags and patches; `checksums.txt` has each xcframework's SHA-256. Nothing is
    downloaded at app build time.
  - Done when: the xcframeworks exist in `Vendor/MPVKit-local/` (ignored by git);
    `otool -L` on the mpv binary names no GPL-only library; `BUILD.md` says which rung was reached
    and what it bundles (mpv, FFmpeg, libplacebo, libass versions); or rung C is recorded with the
    errors that stopped A and B.

- [x] **1.2 Probe branch uses the local package** `[implementer]`: files: `project.pbxproj`,
  `Package.resolved`, `IPTV/Player/MPVVideoView.swift`, `Settings/ThirdPartyLicenses.swift`,
  `Licenses/THIRD_PARTY_NOTICES.md`
  - Replace the remote MPVKit reference with the local package on this branch only. Pass
    `MPV_RENDER_PARAM_RENDERER` in `createRenderContext` when the header defines it, from a new
    `MPVVideoLayer.renderer` property (default: the library's default). Update the component
    versions so `ThirdPartyLicensesTests` passes.
  - Done when: the suite passes (it includes `MPVScriptsOffTests`, which runs a real core and catches
    renamed options); `open build/Build/Products/Debug/MMTVL.app --args -windowed YES -liveTVMuted YES`
    plays a Live TV channel, and the MPV log shows "Playing after" and no
    "unable to set the input channel layout"; the Staging configuration builds.

### Phase 2: the playback probe (same branch)

- [x] **2.1 Probe API, models and the test matrix** `[implementer]`: files: `Plex/Probe/PlexProbeAPI.swift`,
  `PlexProbeModels.swift`, `PlexProbeCatalog.swift`, `Plex/PlexAccount.swift`, tests and fixtures
  - `PlexAccount.probeServer() async -> (url: URL, token: String)?` (under L11's condition): `connect()`
    and the server token. `PlexProbeAPI` (`nonisolated enum`, pure, like `PlexAPI`): requests for
    sections, a section's items (paged, 200 at a time), an item's metadata, the decision (findings F),
    a `Range: bytes=0-1` check on a part; lenient decoders for Media, Part and Stream with the fields
    in findings F. `PlexProbeCatalog` (L18): classify from Media first, then fetch metadata for at
    most 60 candidates per class to read Stream fields; 8 requests at a time.
  - Tests: `PlexProbeAPITests` (each request's path, headers, no token in any URL; decoding with
    missing and odd fields); `PlexProbeCatalogTests` (one fixture item per class lands in its class;
    DV profile 8 splits by compatibility id; an empty class is reported as none; the pick prefers the
    higher bitrate).
  - Done when: the suite passes.

- [x] **2.2 Probe player and screen** `[implementer]` `[security]`: files: `PlexProbePlayer.swift`,
  `PlexProbeOptions.swift`, `PlexProbeLog.swift`, `PlexProbeModel.swift`, `PlexProbeView.swift`,
  `Launcher/AppRouter.swift`, `Launcher/ScreenVideoLayout.swift`, the Settings row, `AppDelegate.swift`
  (`-plexProbe`)
  - L11, L14, L15, L16, L17. `Screen.plexProbe`: every switch in findings E; `updateLivePreview`
    stops the preview; `ScreenVideoLayout` returns `[]`; the probe view hosts its own video view,
    drawn at window size like Live TV; Home leaves (stop playback, restore the display mode); Back
    goes from playback to the list, then leaves. The list: classes on the left, their files on the
    right (title, resolution, codecs), Select plays from the start (Play/Pause on a file: from 40 %).
    Use `Theme` tokens and `.glassPanel(role: .banner)` over video.
  - Playback: the decision request, then `loadfile` of the part URL with the token header; the sleep
    assertion while playing.
  - Tests: `PlexProbeLogTests`: `theTokenNeverSurvives` (plain, percent-encoded, inside a header echo,
    inside a URL), `urlsAreStillRedacted`.
  - Done when: the suite passes; on this Mac (`-windowed YES -plexProbe YES`, signed in to Plex) a
    file plays with sound; `tls-ca-file` pointed at an empty file makes the load fail with a
    certificate error (then put it back), or L16's fallback is built and the reason recorded;
    `/usr/bin/log show --last 10m --predicate 'subsystem == "dev.mmtvl.launcher" AND (category == "PlexProbe" OR category == "MPV")' --info | grep -ci 'x-plex-token\|plex\.direct/'`
    prints 0.

- [ ] **2.3 Probe controls, measurements and verdicts** `[implementer]`: files: `PlexProbeModel.swift`,
  `PlexProbeView.swift`, `PlexProbeResults.swift`, `PlexProbeDisplayModes.swift`, tests
  - During playback: Select shows the stats panel (the facts in L19, refreshed each second);
    Left/Right seek ∓10 s, Rewind/Fast Forward ∓5 min; Menu opens the options (L20); Channel Up/Down
    step audio tracks; Play/Pause pauses. **Seek test** (in the menu): 20 seeks to fixed fractions of
    the file, each timed from the command to `playbackRestart`. **Speaker walk** (in the menu): a
    tone on one channel at a time with its name on screen, through mpv's `lavfi` source
    (**unverified** that the build has it; if not, say so on screen and skip). When playback ends or
    Back is pressed, the verdict sheet (L19) shows; Back skips it.
  - `PlexProbeDisplayModes`: list the screen's modes (`CGDisplayCopyAllDisplayModes` with duplicate
    low-resolution modes), keep the current size's rates, switch, restore. Log the list once
    (category `PlexProbe`): sizes and rates only.
  - Tests: `PlexProbeResultsTests` (a record round-trips; the file is appended, never rewritten; a
    verdict with tags encodes); display-mode picking as a pure function over made-up modes.
  - Done when: the suite passes; on this Mac one playback with two option changes, a seek test and a
    verdict leaves one complete line in `results.jsonl`.

- [ ] **2.4 Transcode check** `[implementer]`: files: `PlexProbeTranscode.swift`, the menu
  - Three canned requests on the selected file, each showing the server's decision (direct play,
    direct stream or transcode, per stream, and its reason text) and then playing the result:
    (1) video capped at 1080p 8 Mb/s (does the server tone-map HDR?); (2) audio limited to 6 channels
    AC-3; (3) a profile that can't take the container. HLS (`start.m3u8`) through the probe player;
    the session is stopped when playback ends, the probe closes or MMTVL quits (L17).
  - Done when: on this Mac each request shows a decision and either plays or shows the server's
    error; `curl`-free: the server's dashboard shows no session left a minute after closing the probe
    (the user looks, step 4.3).

### Phase 3: what D62 needs (same branch)

- [ ] **3.1 Poster measurements** `[implementer]`: files: `PlexProbeImages.swift`, the probe's menu
  - For the largest movie library (at most 5,000 items): fetch every poster through
    `PlexAPI.imageURL` at the grid's exact pixel size (the cell's points × the screen's backing
    scale), `format=jpg`, token in the header, into
    `~/Library/Caches/dev.mmtvl.launcher.dev/ProbePosters/` (named by the URL's SHA-256). Run it at
    4, 8 and 16 requests at a time on fresh sizes (a second size, 1.5×, forces the server to
    transcode again), and once more over the same size for the server's warm time. Then decode every
    file off the main actor with `CGImageSourceCreateThumbnailAtIndex` and with a full decode.
  - Record to `probe/images.json` and one log line each: counts, failures by status, response time
    p50/p95/p99 cold and warm per concurrency, bytes p50/p95 and total, decode time p50/p95/p99 both
    ways, decoded bytes per poster, and the wall time for the whole library.
  - Done when: a run on this Mac completes and the file holds every number; a progress line shows on
    the probe screen and Back cancels.

- [ ] **3.2 Grid benchmarks** `[implementer]`: files: `PlexProbeFrameMeter.swift`,
  `PlexProbeGridLazy.swift`, `PlexProbeGridWindowed.swift`, `PlexProbeGridCollection.swift`, the menu
  - L21. Each grid: focus moves with the arrows (the focused poster scales with `Theme`'s focus
    animation), Channel Up/Down page, Menu cycles the margin (1, 2, 4 rows), Play/Pause starts the
    script. Each run records to `probe/grids.jsonl`: the grid, the margin, frames, the display's
    interval, frame-interval p50/p95/p99, frames over 1.5× and over 2× the interval, the longest,
    peak `phys_footprint`, decoded posters held, and blank cells seen (a cell drawn without its
    poster: counted by the grid).
  - Done when: all three scroll on this Mac with real posters and each scripted run leaves a record.

### Phase 4: the TV, the report, the decision

- [ ] **4.1 Dry run on the dev Mac** `[qa-deep]`
  - With the Staging build (`-windowed YES`, synced by step 0.4's command): scan the library, play
    one file per class that exists, run the seek test, one transcode check, step 3.1 on a 200-item
    cap, each grid's script. Read `results.jsonl`, `images.json`, `grids.jsonl` and the log.
  - Done when: nothing crashes or hangs, every record is complete, the token and titles appear in no
    log line, and the list of classes with no file is reported to the user (they may want to add a
    sample before the TV session).

- [ ] **4.2 Security review of the probe branch** `[security]`
  - Scope: the token's path (header, logs, the results file's permissions), TLS verification, the
    read-only rule and transcode cleanup, the display-mode switch being put back, the local package
    (pinned sources, what was patched, checksums), the notarized build's code items. Threshold: no
    High or Medium open before build D2.

- [x] **4.3 Dev build D2 and the TV session** `[human]` (`release` after the user's yes)
  - Build (`scripts/release.sh --dev` on `m17-probe`, after merging `master`) and deploy
    (`scripts/deploy-mm.sh --dev`) as in step 0.9. Before the session, on the mini: **Audio MIDI
    Setup → the HDMI output → Configure Speakers → 7.1 (or 5.1)** (findings D), and note what it said
    before.
  - **Part A, picture** (the receiver low; about an hour). Settings → System → Plex Probe. For each
    class with files: play, watch a minute, open the stats (Select), rate it. Then by class:
    - HDR10 and each DV profile: try the renderer and tone-mapping toggles; pick the best and rate
      that one. **DV profile 5 on the old renderer is expected to be green and purple.**
    - SDR film (24 fps): pans at 60 Hz, with interpolation, and at a 24 Hz mode if one is listed.
      Watch for the screen blanking, sound dropping, and MMTVL's "switch the receiver's input" toast.
    - Subtitles: PGS, ASS, SRT, a sidecar: position, size, brightness over HDR.
    - Heavy remux: the seek test; then resume from 40 %.
    - One file: the three transcode checks. Afterwards the server's dashboard shows no session.
    - Menu → Posters (step 3.1, the whole library), then each grid's script, then hold Down by hand
      on each grid and say which feels right.
  - **Part B, sound** (the user sets the level). TrueHD, DTS-HD MA, a 7.1 file, lossy surround: does
    the receiver show multichannel PCM with the right channel count; the speaker walk; passthrough
    for AC-3 and DTS (the receiver should name the codec); lip sync on dialogue. The stats panel's
    `current-ao` must say `coreaudio` on rungs A and B.
  - **Part C, Plex HTPC** on the same six files (one per: HDR10, a DV profile, 24 fps film, TrueHD,
    DTS-HD MA, PGS): which looks and sounds better, and anything HTPC does that the probe doesn't.
  - Afterwards: `scripts/deploy-mm.sh --switch prod`; the TV and receiver off; Audio MIDI Setup left
    as the user wants it.
  - The orchestrator collects: `scp` of the three result files into the scratchpad (never the repo),
    and `ssh mm "/usr/bin/log show --last 3h --predicate 'subsystem == \"dev.mmtvl.launcher\" AND (category == \"PlexProbe\" OR category == \"MPV\" OR category == \"Display\")' --info"`.
  - Done when: every class with files has a verdict, and parts B and C have the user's notes.

- [x] **4.4 Fixes or fallback pass (Dev build D3)** `[implementer]` `[human]`: only if needed
  - Needed when: a probe fault blocked verdicts; or rung C was taken in step 1.1 and a newer mpv has
    since been built (L12's second pass: audio and Dolby Vision only); or the user wants one more
    variable tried. Otherwise mark ⏭️.

- [x] **4.5 Findings report** `[doc]`: files: `docs/plans/M17-findings.md`
  - From the result files and the user's notes: the rung and versions tested; a table per class
    (what played, hardware decode, the best options, the verdict, against Plex HTPC); the audio
    table (codec → what the receiver got); 24 fps (modes listed, what switching did); subtitles;
    seek and start times; the transcode decisions; **D62's numbers** (poster bytes and the whole
    library's size, fetch times and the concurrency to use, decode times, the margin and memory
    limit that kept blank cells at 0, the grid recommendation: Q45); answers to Q41 and Q42; what
    couldn't be tested and why; what M18 must decide (which mpv ships, Q47; refresh-rate switching;
    JWT sign-in). **No titles, file names, hosts, addresses or tokens.**
  - Done when: every question in the master plan's M17 row has an answer or an explicit "not
    answered, because".

- [x] **4.6 Go or no-go** `[human]`
  - The user reads the report and decides: go (M18 is planned next), go with conditions, or no-go.
  - Done when: the decision and its date are in this plan's *Closing* and the master plan.

## Tests

- New on `master`: `AppVariantTests`, `DevSyncTests`, additions to `SoftwareUpdaterTests` and
  `AppVersionTests`; `scripts/test_variant.sh`; new cases in `scripts/test_release_checks.sh`.
- New on `m17-probe`: `PlexProbeAPITests`, `PlexProbeCatalogTests`, `PlexProbeLogTests`,
  `PlexProbeResultsTests`.
- Commands: the full suite (above); `zsh scripts/test_variant.sh && zsh scripts/test_release_checks.sh && zsh scripts/test_make_appcast.sh`;
  the Staging build (step 0.2).

## Manual verification

One production release and **two Dev builds** (a third only if step 4.4 is needed); every build is
notarized (each waits for Apple; the first ever took 2 h 45 min).

| Build | When | What the user checks |
|---|---|---|
| Production 1.4.1 | step 0.8 | The update installs; everything as before |
| Dev D1 | step 0.9 | Grants, no Keychain prompt, production's setup in Dev, switch back, login opens production |
| Dev D2 | step 4.3 | Parts A (picture, grids), B (sound), C (Plex HTPC): one sitting, or two |

On this Mac: steps 0.2, 0.4, 2.2–3.2 and 4.1 (`-windowed YES`).

## Risks & fallbacks

| Risk | Signal | Fallback |
|---|---|---|
| A future macOS drops the deprecated access APIs, or prompts | Step 0.4 or 0.9 shows a prompt; `sync-result.json` has `failed` | Dev makes its own empty items at first launch and production overwrites their data with `SecItemUpdate` (measured: works, no deprecated API); costs one Dev launch before the first sync |
| `Staging` builds packages unoptimised or can't find a module | Step 0.2, check 3 or the build | Rename the configuration (the rule is by name); last resort a second target |
| Production's behaviour changes by accident | `AppVariantTests`; step 0.9's untouched-files check | Fix before the 1.4.1 release; the release is the gate |
| Sparkle installs a staged update when production is stopped for Dev | Production reappears while Dev runs | Already handled (L8: jobs booted out first); L6 makes the newcomer quit |
| mpv master doesn't build with MPVKit's scripts in the time box | Step 1.1 | The ladder (L12): 0.42.0, then the pinned 1.0.0 with a second pass later |
| `gpu-next` on macOS OpenGL is broken or slow at 4K | Shader errors in the MPV log; frame counters | Toggle to the old renderer (L20); record it: it is the answer to Q41 |
| mpv's TLS won't verify plex.direct | Step 2.2 | L16's loopback pass-through |
| Parts need a decision first, or refuse ranges | 503 on load; slow or failed seeks | The decision call is already made first; seeks fall back to mpv's cache; record it |
| The library has no file for a class | Step 4.1's list | The user adds a sample, or the class is reported untested |
| Switching to 24 Hz upsets HDMI (audio device gone, Plex's hot-plug rule, the kiosk window) | Category `Display` lines; no sound after a switch | Leave the mode alone (it is a toggle); record it. `killall coreaudiod` if sound stays off |
| A probe crash leaves the display at 24 Hz | The home screen looks choppy | The probe restores the mode at launch too; System Settings → Displays |
| Titles or the token reach a log | Step 2.2's grep, step 4.1 | Fix before build D2 (step 4.2 gates it) |

## Decisions needed from the user

Asked once, before the run starts. **All answered by the user on 2026-12-05** (start of the
`/build-plan` run); the answers are this run's approval for the actions they cover.

1. ~~**Reading of "3 the fall back to 1"**~~ **Answered: yes, as L12 has it** (own build first, rung
   A then B; else the baseline on MPVKit 1.0.0 now and a second pass later).
2. ~~**Time box for step 1.1.**~~ **Answered: one working session, about 4 hours of agent time,**
   then down the ladder.
3. ~~**Phase 0's PR**~~ **Answered: yes.** After QA and the security review pass (no High or Medium
   open) and gitleaks is clean: push the branch, open the PR, squash-merge, delete the merged branch,
   without asking again. ~~Pushing "Build N (Dev)" bump commits to `master`~~ **Answered: yes, each
   time, without asking again** (after the gitleaks scan).
4. **Production release 1.4.1** (step 0.8): the user's yes is asked at that step, as always; it
   isn't covered by this list.
5. ~~**Dev builds and deploys**~~ **Answered: ask each time** before a Dev deploy or a `--switch` on
   the mini. Each `release.sh --dev` is started by the user in Terminal.
6. **The probe branch stays unmerged** (L13): as planned.
7. ~~**Which libraries the probe scans.**~~ **Answered: every movie and show library** the signed-in
   account can see.
8. **Sound checks** (part B) need a normal listening level, unlike the usual −75 dB for TV tests:
   the user sets it by hand for that part.

Run questions (2026-12-05):

- **Push `master`** (1 ahead, `995d96e`): yes, now, after the gitleaks scan; plan-status commits on
  `master` during the run are pushed the same way.
- **Parallel groups:** steps 0.1 → 0.2 → 0.3 → 0.4 in order in the main tree (they share
  `AppDelegate.swift` and the Xcode project, and one `build/`). Alongside them: **step 0.5** in its
  own worktree (scripts only, no Xcode build) and **step 1.1's libmpv build** in
  `~/Developer/mpvkit-build` (outside the repo; its `Vendor/MPVKit-local/` recipe files are written
  to `m17-probe` once that branch exists). Merge order: 0.5 after 0.4.
- **Human steps:** the run keeps going. After phase 0 merges and step 0.7, steps 1.1–4.2 run on the
  probe branch; 0.8, 0.9 and 4.3 are listed for the user and done when they are ready.

Run questions (2026-12-09, the resumed run):

- **Pending approvals 1–15:** approved as taken. Row 15's four cheap fixes (poster path pattern,
  poster name pattern, JPEG-only decode, `verify-checksums.sh` in `release.sh --dev`) are done in
  this run as step 4.2a; its other four lows stay open, accepted for a Dev-only spike.
- **Step 4.1:** the user drives the dry run after this run, from a checklist; a later session has
  `qa-deep` read the result files and the log.
- **Step 0.8:** yes, prepare it now: `MARKETING_VERSION` 1.4.1 on a clean `master`, gitleaks, push
  `master`. The user then runs `scripts/release.sh`. The draft release, the mini's install and
  publishing are each asked again.
- **`m17-probe`:** after step 4.2a and its QA, merge `master` in, run both gitleaks scans, push the
  branch (no PR; L13).
- **The old worktree** `.claude/worktrees/agent-a74e9ad4c77b73a17` (step 0.5's, its work is in
  PR #23): removed, with its branch. `m16-calls` is left alone.
- **Parallel:** step 4.2a (the `m17-probe` worktree) alongside step 0.8's bump (`master`, main
  tree): no shared files, the bump builds nothing.

## Deviations & questions

*(Executors append here: date, step, what happened, what they need.)*

- **2026-12-05, step 0.1 (found, not caused by it):** `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()`
  fails on this Mac on the clean base `cefa47b` too (`TileArtTests.swift:160`: the glyph icon isn't
  `Theme.glyphArtIconPixels` square). The implementer's reading, **unverified**: `TileArt.glyph(of:)`
  (`TileArt.swift:116-122`) calls `NSImage.cgImage(forProposedRect:context:nil…)`, which scales by the
  main screen's backing scale, and this Mac's main display is Retina now. Check: run the test with a
  1x display as the main one. Not fixed in M17 (outside every step's files; a fix could change the
  glyph art's pixel size on the mini). Every step's "the suite passes" is read as "passes except this
  one test" until the user decides (Pending approvals 1).
- **2026-12-05, step 0.1, QA PASS, minors (not fixed):** doc comments at `ChannelLogoCache.swift:8` and
  `TileArt.swift:30` still show production's literal paths (correct for production). Not checked on
  screen (no Screen Recording for QA): the window title, the About footer, DIAL's `friendlyName`
  (casting didn't start in the windowed run); read in code only. Other "MMTVL" display strings stay
  as L2 says (`X-Plex-Product`, the licenses page, the phone remote's page title).
- **2026-12-05, step 0.2, QA PASS.** Findings C settled: `Staging` builds packages as Release (GRDB
  compiled `-O -whole-module-optimization`, no `-Onone` in the clean Staging log). The Dev app's
  executable and process name are "MMTVL Dev". Beyond the plan (Pending approvals 2): in Dev, About's
  Version row reads "<version> Dev" and empty Branch/Commit rows say "Not Recorded"; the label is
  "… · Dev" alone when either the branch or the commit is missing. Minors, not fixed: L6 looks only
  at the bundle id (anything claiming the other id makes the newcomer quit in kiosk mode; as planned,
  for step 0.6's review); Dev still shows the launch-at-login toggle, which does nothing there.
  **Not seen on screen** (no Screen Recording for the agents; human check): the window title, the
  About rows, the Software Update row. L6's quit is kiosk-only: first tried in step 0.9.
- **2026-12-05, the TileArt test:** it **passed** in step 0.2's QA run of the full suite, after failing
  in three runs earlier the same day. So it depends on something that changes on this Mac (the main
  display, **unverified**), not on the code.
- **2026-12-05, step 0.5, QA PASS (round 2), security review: 1 Medium, fixed.** Tests: `variant: 143
  checks passed`, `release-checks: 72 checks passed`, `make-appcast: 50 checks passed` (run again in
  the main tree after the merge-back). Built in a worktree; the first implementer couldn't be
  resumed (the session had been moved into its worktree), so a fresh one did the fix round there.
  - **Security M-1 (fixed):** the build-number rule looked only at `origin/master`, so a number could
    be spent twice. Now `check_build_counter` (`scripts/release-checks.zsh`) refuses in **both**
    variants, before the bump, when `origin/master` (fetched), local `master` or any local branch is
    ahead. **So a production `release.sh` now fetches `origin/master` and refuses offline** (no number
    spent), and refuses while any local branch is at a higher build.
  - **Security lows fixed:** the Dev install requires `spctl` "Notarized Developer ID" on the mini
    before anything is stopped; production's Sparkle jobs are checked again after the sync;
    `sync-result.json` is printed through a filter (`print_sync_result`, needs `python3` on the mini:
    present, Command Line Tools, checked read-only 2026-12-05) that prints only names and status
    words; `release.sh --dev` works in `build/release/dev/` and never deletes a production release's
    zip, checksum or `appcast.xml`.
  - **Beyond L8, taken (Pending approvals 3–5):** "production has the sync" = its version ≥ 1.4.1;
    a failed or timed-out sync **reopens production** and exits 1 (Dev installed, not opened);
    `--dev` always needs a clean tree; `--dev --rollback` syncs too unless `--no-sync`;
    `MMTVL_BUILD_COMMIT` is the commit before the bump; Dev paths delete production's
    `update-relaunch.json` like a production deploy; `prune_zips` also deletes a pruned zip's
    `.sha256`. Production's deploy also changed in: zip-name restriction (`[A-Za-z0-9._-]`), unknown
    options refused, the zip chosen before the SSH check.
  - **Open minors (Pending approvals 6):** `run_sync`'s failure returns have no behavioural test; a
    failed sync **and** a reappeared Sparkle job together exit before production is reopened (the
    message names `--switch prod`). Security lows not taken: no notarization or bundle-id check on
    the **production** deploy path; `MM_HOST` isn't validated (existing).
  - **For step 0.4:** `sync-result.json`'s `date` must be ISO-8601 (`2026-12-05T10:15:30Z`), statuses
    exactly `copied` | `removed` | `absent` | `kept` | `failed <OSStatus>`, or the script prints
    `<unexpected value>`.
  - **Unverified until step 0.9 (the mini):** `open -W -g -n … -syncToDev YES` from SSH, `spctl`'s
    text for a stapled Dev app, the failure paths.
- **2026-12-05, step 0.3, QA PASS.** An amber band with black "DEV" across the lower third, clipped
  to the icon's shape (no pixel painted on the shadow or corners); the generator's output is
  byte-identical on a second run; production's `Assets.car` doesn't contain the Dev icon. "DEV" reads
  at 32 px; at 16 px the band is clear, the letters aren't. **Human check:** the icon in the Dock and
  a Finder list.
- **2026-12-05, step 1.1: rung A reached** (about 21 min of the 4-hour box). mpv master
  `fada47d1580c5a3dce64c19ddeb5393b1757cd24` (client API 2.7, `MPV_RENDER_PARAM_RENDERER`), FFmpeg
  n9.1 (LGPL v3+, no GPL), libplacebo 7.401.0 = master `bfdb8dec` + MR 962 (head `172aff82`; the MR
  is **not merged** upstream and doesn't apply to 7.387.0), libass 0.17.5; 29 static arm64
  xcframeworks, the same set as MPVKit 1.0.0's LGPL product; nothing installed system-wide. QA PASS
  (all 29 hashes recomputed; a test program links and initializes). **Taken (Pending approvals 7):**
  libcurl **off** in mpv and FFmpeg (mpv master would otherwise send all http(s) through libcurl,
  past FFmpeg options such as the antenna's `max_redirects=0`); libplacebo from unreleased master
  plus the MR, built from the contributor's fork branch. Findings D corrected: MPVKit's mpv patch
  0003 does touch coreaudio files (iOS/tvOS guards only; skipped, it no longer applies); MPVKit
  PR #89 as it stands doesn't build (a removed FFmpeg header). **Security review: no High; 1 Medium**
  (the rebuild recipe fetched libplacebo by branch name and checked the commit after its build
  scripts ran) and lows (symlinks not in the tree hash, no verify script, tools pinned by version
  only): fix round running, recipe and checks only, no rebuild. **For steps 1.2–2.2:** never set
  `load-unsafe-playlists=yes`; the binaries embed this Mac's build paths (the user name), so a Dev
  build made from them must not be attached to a public release. **Unverified until playback (step
  1.2 on):** `gpu-next` through the render API on GL 4.1 with VideoToolbox frames, and that MR 962
  removes mpv #18903's shader errors.
- **2026-12-05, step 0.1 (small):** `AppVariant` also has `productionBundleID`, `devBundleID` and
  `bundleID(isDev:)`; the logo cache path is built from two path parts (same path).
- **2026-12-05, step 0.4 and step 0.6's review:** built as L7, with these additions. QA PASS twice
  (the real sync on this Mac: exit 0, `ok: true`, 11 files and 3 accounts copied, 4 absent; MMTVL
  Dev then loaded the copied Live TV source with no Keychain prompt logged, which settles findings
  B's Apple Development case; Calculator refused, exit 1). **Security review of the phase 0 range:
  1 High, confirmed by experiment, no Medium.** H-1: the Keychain calls named no keychain, so a
  same-user process could add its own keychain to the search list (or make it the default), plant
  Dev-service items there and trigger a sync, receiving every secret. **Fixed:** the login keychain
  is opened by its fixed path and every read, update, add and delete is confined to it; the sync
  refuses when the user search list or default keychain isn't the login keychain alone; an existing
  Dev item is updated only if it is in the login keychain and trusts exactly production and Dev (or
  Dev alone), else `failed -25243` / `-25295`; the Dev app is verified again after the trusted
  applications are made; **non-DEBUG builds pin Developer ID** in the requirement (Pending approvals
  8); `yieldToTheOtherVariant` ignores terminated processes; the Dev folder must be a real directory
  and is set to 0700, copies and `sync-result.json` are 0600, temporaries are created exclusively
  without following links, symlinked or non-regular sources give `failed 62` / `79`, links inside
  `tile-art` aren't copied. Re-review (by reading Apple's Security source): **H-1 closed**, lows
  only. Other deviations: the arguments are read from the launch arguments, never `UserDefaults`; a
  refused sync writes `ok: false` only into an existing Dev folder (it replaces the last good
  result); `kept` doesn't make `ok` false; the test keychain is removed by deleting its folder.
  **Open lows (Pending approvals 9):** trusted apps in an existing item are compared by path, not
  code requirement (needs private SPI; the item's partition list still limits readers to the team);
  writes aren't relative to the Dev folder's descriptor; the tripwire refuses a user with an extra
  keychain; L6 doesn't check the other process's signature; no test for the `isTerminated` change.
  **Outside M17, for the user:** production's own `Keychain.set` (`App/Keychain.swift`) names no
  keychain either, so a value typed later could land in a planted keychain; not changed here.
  **Side effects on the dev Mac:** `~/Library/Application Support/MMTVL Dev/` holds copies of the
  Debug build's files; three items under `dev.mmtvl.launcher.dev`; the first reviewer's experiment
  changed the keychain search list for about a second (restored, checked) and may have left a
  Keychain dialog on screen (Deny). **Unverified until step 0.9:** the strict requirement against a
  Developer ID-signed Dev, a first sync into an empty Dev Keychain on the mini, `open -W -g -n`.
- **2026-12-05, step 0.6:** the commit scan before the push flagged one made-up fixture (`iptv.example`
  with a made-up password, `scripts/test_variant.sh` in the branch's step 0.5 commit); reworded so the
  allow-list judges it, and that one finding accepted for the branch push (the squash keeps it out of
  `master`). `gh pr merge --delete-branch` didn't delete the local branch; done by hand.
- **2026-12-05, step 1.1 (fix round):** all nine review findings fixed in the recipe, nothing rebuilt:
  libplacebo and mpv are fetched by exact commit and verified (HEAD, the six submodules, a clean tree)
  before any build code runs; `verify-checksums.sh` (tree hashes that include symlinks; fails on a
  link leaving its xcframework); build tools pinned by hash; patch files carry no author lines. On
  this first build the fork's code ran before its commit was checked (it matched). **Unverified until
  the next rebuild:** that the recipe's pkg-config stand-in is used and that no clone line appears in
  the libplacebo log. The 19 GitHub-hosted dependency zips matched GitHub's digests (2026-12-05).
  The plan's `.gitignore` lines are in on `m17-probe`; a scan of the ignored `Frameworks/` flags
  gnutls headers only (generic rule, not committed).
- **2026-12-05, step 1.2:** done except the playback check. The app links the local package (the
  LGPL product only; `Package.resolved` loses the mpvkit pin), `MPVVideoLayer.renderer` passes
  `MPV_RENDER_PARAM_RENDERER` only when set, the licenses list and notices name the new versions and
  say which sources are modified. No mpv option MMTVL sets was renamed. **Deviations:** `ARCHS =
  arm64` on the project-level Staging configuration of this branch (the xcframeworks are arm64 only;
  a Release build on this branch wouldn't link, left so: Pending approvals 10); the parameter is
  used directly, since Swift can't test a C `#define` (this branch wouldn't compile against MPVKit
  1.0.0's header). **Not verified: "plays a Live TV channel".** This Mac's screen was locked
  (`CGSSessionScreenIsLocked`), so MMTVL couldn't come to the front and the home preview never
  started; QA didn't launch it. Evidence so far, from a throwaway test on a real core: `ao=coreaudio`
  opened planar stereo with no error (the mpv #18384 case), and render contexts were created for the
  default renderer, `gpu` and `gpu-next`; no video frame was drawn. **To check with the Mac
  unlocked:** `open build/Build/Products/Debug/MMTVL.app --args -windowed YES -liveTVMuted YES` in
  the worktree, then the MPV `log show` line for "Playing after", "Stats" and no "unable to set the
  input channel layout". Steps 2.2–4.1 need the Mac unlocked for the same reason.
- **2026-12-05, step 2.1:** built as L18. The token travels only in `PlexAPI.headers`, never in a URL;
  `partURL` builds a URL only on the server's own scheme, host and port; a Part's `file` path is
  never decoded; library and item keys must be plain digits; a scan stops a library whose pages
  repeat, reads at most 100,000 items in all, and throws on cancellation. `probeServer()` falls back
  to the user token when there is no server token (as `loadContinueWatching` does). **Taken (Pending
  approvals 11):** stream details are read for at most 60 candidates per class, highest bitrate
  first, and the Media list has no subtitle or HDR fields, so the subtitle classes all see the same
  60 items and a class found only on low-bitrate files is reported as none: the findings report must
  say so for each empty class. **Unverified until a real server answers (steps 2.2, 2.3):** the
  decision request's parameters and `X-Plex-Client-Profile-Extra` syntax, and `Range` on parts.
  **For step 2.2:** URLSession's default redirect handling would carry the token header to another
  host; the probe's requests must refuse redirects. **This Mac's Debug build isn't signed in to
  Plex** (no `plex-token` item), so steps 2.2–3.2's on-screen checks here also need a Plex sign-in
  (Settings → Plex → Sign In), besides the unlocked screen.
- **2026-12-05, step 2.2:** built; QA PASS on the code; security review: nothing at Medium or above.
  The probe opens from Settings → System → Testing → Plex Probe (Dev and Debug builds) or
  `-plexProbe YES`. **Deviations:** the token is a per-file `http-header-fields` option on
  `loadfile` (not a global property as L15 words it), with `stream-lavf-o=max_redirects=0` and
  `access-references=no`, so no redirect, playlist or nested reference carries it on (tested with
  two loopback listeners); `PlexProbeNetwork` refuses every redirect; `probeServer()` and
  `loadCommand` refuse anything but https; `-plexProbe` and `-plexProbeCAFile` are read from the
  launch arguments only, the CA override in Debug builds only; `close()` drops the token and late
  mpv lines; `PlexAccount.probeClient` added; display-mode restore is left to step 2.3. **Not
  verified on screen (this Mac locked, its Debug build not signed in to Plex):** a file plays with
  sound; an empty CA file fails the load with a certificate error (by reading: FFmpeg here is
  GnuTLS, verifies chain and host name and fails closed; L16's fallback isn't built); the log grep
  prints 0. Commands, from the worktree, Mac unlocked, after Settings → Plex → Sign In in the Debug
  build: `open build/Build/Products/Debug/MMTVL.app --args -windowed YES -plexProbe YES`; the same
  with `-plexProbeCAFile <an empty file>` for the TLS check; then the step's `log show … | grep -ci`
  line. **Decided for step 2.4:** `access-references` only for its transcode loads, each segment
  URL's origin checked. **Open lows (Pending approvals 12):** the probe falls back to the plex.tv
  account token when there is no server token (as Continue Watching does); no response size cap on
  the probe's requests; the 512 + 256 MiB demuxer cache; a token split across two log lines isn't
  redacted. Noted, not changed: `PlexAccount.connect()` logs the server's host (existing code).
- **2026-12-09, step 0.8:** 1.4.1 build 52 released (`v1.4.1` on `e04105b`), installed on the mini by
  `deploy-mm.sh`, published after the user's check. Read back: release Latest, live feed 52 / 1.4.1,
  the published zip's SHA-256 equal to the built one.
- **2026-12-09, step 0.9 (so far):** Dev build 53 made from `master` (`a2182f8`), "Build 53 (Dev)"
  `8039f54` pushed. `deploy-mm.sh --dev`: the first sync on the mini `ok: true` (11 files, 6 accounts
  copied; `iptv-guide-url` absent), Dev running, production stopped, production's folder untouched.
  **Settled on the mini:** `open -W -g -n … -syncToDev YES` from SSH, the Developer ID requirement
  against a notarized Dev, a first sync into an empty Dev Keychain, `spctl`'s text for a stapled Dev.
  **Still for the user:** the grants, no Keychain prompt on screen, tiles / Live TV / Plex / PIN / a
  phone, `--switch prod`, a restart (production at login). No `AppVariant` line yet (L6 not exercised).
- **2026-12-09, step 4.2a:** the four fixes, each checked on every route (the library page and each
  fetch pass; the manifest, the grids' poster window and the decode pass; both decoders). Counts go
  to `images.json` (`unusablePosterPaths`, `skippedNotJPEG`, `skippedBadName`) and `grids.jsonl`
  (`postersSkipped`) and to count-only log lines. `release.sh --dev` runs
  `check_vendored_frameworks Vendor/MPVKit-local` after the counter check, before the bump.
  **Taken (Pending approvals 16):** poster paths only as `/library/metadata/<digits>/(thumb|art)/<digits>`;
  a JPEG must be single-picture. **Unverified until a real server answers:** that every movie's
  thumb has that shape (a non-zero `unusablePosterPaths` in the dry run says otherwise).
  `m17-probe` then merged `master` (`b7d7d7f`); the untracked `.vscode/settings.json` in the
  worktree was identical to `master`'s and was removed for the merge.
- **2026-12-09, step 4.1 (the dry run, read by `qa-deep`):** the Debug build writes to
  `~/Library/Application Support/MMTVL/probe/` (folder 0700, files 0600). No crash, hang or
  diagnostic report; step 2.2's grep prints 0 over the whole subsystem log; no title in any session
  log line. `results.jsonl`: 15 direct playbacks over 13 classes (9 Good, 0 Problem, 1 skipped), all
  with `hwdec-current` videotoolbox, **`current-ao` coreaudio**, no dropped, mistimed or delayed
  frames, first frame 173–884 ms; seek test 20 seeks, median 323 ms, slowest 814 ms, none timed out;
  output was 2 channels (this Mac's device). `images.json`: 864 posters, no failure in 6 passes;
  cold p50 116 / 138 / 471 ms at 4 / 8 / 16 at a time (sizes 216×324, 324×486, 486×729), warm 1.6–9.6
  ms; 16.7 / 32.1 / 63.0 KB per poster (14.2 / 27.8 / 55.1 MB the library); 81 s in all;
  `unusablePosterPaths` 0 (Pending approvals 16 holds on this server). `grids.jsonl`, margin 1 only:
  all three hold 16.67 ms at p99 (frames over 1.5×: lazy 1, windowed 0, collection 10; none over
  2×), 59–64 MiB, blank cells 619 / 726 / 503. mpv lines worth knowing: one
  `INVALID_FRAMEBUFFER_OPERATION` on the switch to renderer `gpu`; "Multiple Dolby Vision RPUs"
  warnings on DV files; no channel-layout, shader, "stuck" or TLS error.
  **The fault:** every `…/transcode/universal/decision` request got **400** (15 of 15 direct, 4 of 4
  transcode; same 384-byte answer in 2–14 ms), so direct play ran without a decision (no 503) and
  no transcode check could start (no session was made). Cause not known; it is in what both
  requests share. Candidates, from open clients and the community API spec: no client profile
  matches (`X-Plex-Client-Profile-Name: Generic`, or platform `Chrome`), the non-ASCII
  `X-Plex-Device-Name`, `subtitles=none`, a missing `hasMDE=1`, the raw `/` in `path`. Findings F's
  "unverified until a real server answers" stands. **M18's `PlexKit` will meet the same rejection.**
  Also found: `videoQuality=100` (the spec's maximum is 99); the AC-3 directive names no video
  codec; a non-2xx decision and a skipped verdict leave no trace in the record; the record doesn't
  say which renderer drew; the full-decode times (0.0 ms) aren't real decodes. All go to step 4.1a.
  **Taken (Pending approvals 18).** Not run in the dry run: 7 classes with files, grid margins 2
  and 4, the third transcode row, a 200-item poster cap (the probe has none; the whole library ran).
- **2026-12-09, step 4.1a:** built as Pending approvals 18. `PlexProbeDecisionVariant`: baseline
  (the request as before, pinned by a test), then `client-profile-generic`
  (`X-Plex-Client-Profile-Name: Generic`), `platform-chrome`, `ascii-device-name` ("Mac"),
  `subtitles-auto` (`auto` direct, `burn` transcode), `has-mde` (`hasMDE=1` **and**
  `mediaBufferSize=50000`, as plex-for-kodi sends), `encoded-path`, then all. The app run's first
  direct decision is the check (stops at the first 2xx, or at a 401); the winner is kept for the
  app run only and used by direct and transcode requests (decision, `start.m3u8`, playlists, stop);
  a check nobody answered, a 401 or a cancel isn't "done" and runs again; a transcode row runs it
  first if it hasn't completed. Tools menu → **Decision Check** asks all 8 and shows variant →
  status. `probe/decision-check.json`: names and codes, 0600. Records are version 2:
  `decisionVariant`, `decisionStatus` (only when not 2xx; 0 = no answer), `renderer` (what drew),
  verdict `skipped`. `videoQuality` 99; the AC-3 directive names `videoCodec=h264`. The full poster
  decode draws into a bitmap from fresh bytes, capped at 4096 × 4096 pixels.
  **L15 amended in the code:** the probe's core asks for `all=warn,libmpv_render=v` (log level
  `terminal-default`, as Live TV's cores do), because mpv says which renderer it picked only in the
  verbose line `[libmpv_render] Using the … renderer.` (module name confirmed in the vendored
  binary and in mpv `fada47d1`, `video/out/vo_libmpv.c:180`, `:220`); every other verbose line is
  still dropped, and only the constant word is logged. `MPVLogText.forwards` passes that one line
  in Dev and Debug builds; Release is unchanged.
  **Security review: 1 Medium, fixed.** The first build logged a cleaned excerpt of a non-2xx body;
  a compiled copy let a file name, an email, another host and title variants through. Now no body
  text reaches a log or a file: only "N bytes, <empty|json|html|xml|other>, root
  <Response|html|MediaContainer|other>", read from the first 512 bytes (not from Content-Type:
  `PlexNetwork` is shared with production and returns no headers). Lows fixed: the renderer line
  counts only from `libmpv_render` at verbose level; the pixel cap; the new save-failure line logs
  domain and code. **Open minors:** a Back that lands while the check's last request returns still
  keeps the winner and writes the file; `PlexProbeGrid.swift:487` and four other older probe lines
  log `String(describing: error)` (could carry the home folder's path). **Unverified until the
  user's run:** which variant, if any, gets a 2xx; that a real render context prints the renderer
  line; real full-decode times and memory over the whole library.
- **2026-12-09, step 4.1 re-run (the user, Debug build of `8e003c5`):** Decision Check: 200 for
  `client-profile-generic`, `platform-chrome` and `all`; 400 for baseline, `ascii-device-name`,
  `subtitles-auto`, `has-mde`, `encoded-path`. So the 400 was the client identity: the server has no
  profile for platform "macOS" with MMTVL's product name. Both transcode rows tried (1080p 8 Mb/s,
  AC-3) then failed differently: the decision is 200 but says there is no conversion profile for
  protocol hls, direct play is disabled (as asked), and neither is available; `start.m3u8` answers
  400. A 200 is therefore not a success. The stats panel's renderer line reads "default → gpu-next".
  **Taken (Pending approvals 19):** step 4.1b: the probe sends its own HLS transcode target with the
  request (`X-Plex-Client-Profile-Extra`), on the decision and on `start.m3u8`, and a variant counts
  only when the decision's codes say conversion is available.
- **2026-12-09, step 4.1b:** built as taken (`244af9a`). The check asks the **transcode** decision
  per variant (a direct decision can't say "can convert"), each with its own session id, each
  stopped afterwards (security lows, fixed); order: `client-profile-generic+hls-target`,
  `platform-chrome+hls-target`, 4.1a's rows, `all` (10 rows). The extra goes in the **query**
  (`X-Plex-Client-Profile-Extra`, directives joined with `+`, percent-encoded), identical on the
  decision and `start.m3u8`; `add-transcode-target(type=videoProfile&context=streaming&protocol=hls&container=mpegts&videoCodec=h264&audioCodec=aac,ac3,eac3&replace=true)`
  (the AC-3 row: `ac3` only), and on direct decisions an `add-direct-play-profile`. `canTranscode`:
  general < 2000 and a 1xxx transcode code (only 1001 seen; **unverified** for other codes). No
  `start.m3u8` without a decision that can convert. `decision-check.json` version 2 (codes).
  `results.jsonl` still keeps the server's decision texts (since step 2.4; L19 file).
  **The user's run of this build (13:21):** first variant, 200, general 1001, transcode 1001, direct
  play 3000; the direct decision with the direct-play profile: 1000 / 1000. So the syntax and the
  query placement are confirmed on the user's server. Sources: the plex-api crate's
  `server/transcode/mod.rs`, Plex forum threads (the grammar is proprietary).
- **2026-12-09, transcode buffering (read by qa-deep):** row 1080p 8 Mb/s on a 4K HEVC Main 10
  DV P7 (HDR10 base), ~69 Mb/s, TrueHD 7.1 file: first frame 3.7 s; HTTP read errors from ~10 s
  after it; a ±10 s seek waited 16.6 s (the record's 15.9 s "longest gap" is mostly that); stop 200.
  The same file direct-plays with a first frame in 325 ms; the network is wired. **Likely cause
  (not proven):** the server converts this class below real time (~0.7×, inferred). The probe can't
  prove it: it keeps only the longest draw gap, counts no stalls, and never reads the server's
  transcode session. Also seen: a renderer change during a transcode reloads from 0 and two of three
  quick reloads failed; FFmpeg opens a new TLS connection per segment under mpv's io_open.
  **For M18 (findings report), not built in the spike:** seek in a transcode by restarting the
  session at an offset; report timeline and ping (they write to the server, L17 forbids them here;
  what real clients send is **unverified**, no primary source read); 4K DV should direct-play.
  **Taken (Pending approvals 20):** step 4.1c, measurements only.
- **2026-12-09, step 4.1c:** built (`54060be`). New `PlexProbeMeasures.swift`: stalls
  (`paused-for-cache`, after the first frame, outside seeks), seek waits (kept out of the longest
  draw gap), cache lead every 5 s, the playlist's shape, and for transcode rows a GET of
  `/transcode/sessions` every 5 s keeping only numbers, booleans and closed-list words of the
  probe's own session (speed, throttled, progress, `maxOffsetAvailable`, complete, hardware
  engines, decisions); 6 failed polls in a row end the polling for that playback. Records are
  version 3 (`measures`, `playlist`, `server`, `diagnosis`); the fixed sentence "Server below real
  time…" when a transcode stalled and the mean speed is under 1.0. mpv's properties are **polled
  every 200 ms** off the main thread (no property observation in `MPVHandle`; adding it would
  touch production code), so stall times are exact to ~200 ms. A renderer reload keeps the last
  known position. **Unverified until the user's run** (field names from python-plexapi's
  `TranscodeSession` and Tautulli, both XML readers): the JSON names and types; that the session's
  `key` ends with the probe's session id (else: all polls "not listed"); that `maxOffsetAvailable`
  is seconds (else: an absurd "ahead"); that the server token may read the endpoint (else: all
  polls failed, the log has the status). **Security lows, accepted for the spike:** the 256 KB cap
  applies after the download; the sessions body may stay in the ephemeral session's memory cache
  (`urlCache = nil` would close it); the playlist fetch is unbounded. **QA minors:** a seek that
  never restarts leaves its window open, so stalls and gaps stop counting for that playback (shown
  only as `unfinished`); a stall open at a seek is counted up to the seek; polling never resumes
  after 6 failures.
- **2026-12-09, step 4.1c's run (the user; read by qa-deep, PASS, privacy PASS):** row 1080p
  8 Mb/s, variant `client-profile-generic+hls-target`, both decisions 1001 / 1001 / 3000.
  **1080p H.264 SDR, ~50 Mb/s, DTS-HD MA 7.1:** first frame 908 ms, 0 stalls, 4 seeks of 19–27 ms
  (from mpv's cache), server speed min 3.0 / mean 4.05, ahead up to 234 s, hardware decode `dxva2`,
  encode none. **2160p HEVC Main 10 DV P7 (HDR10 base), ~69 Mb/s, TrueHD 7.1:** first frame
  2555 ms, **8 stalls, 10.5 s in 143 s**, longest 1.7 s, 1 seek of 5.3 s (the server's progress
  restarted near the target: a transcoder restart, inferred), server speed mean 0.83 with real 0.0
  readings, never throttled, ahead 0.6–4 s, **no hardware engine named**, output tone-mapped to
  bt.709; frame counters all 0. **Proven:** the server's conversion is the limit for this class,
  not the client or the network. **Likely:** because it decodes and tone-maps in software (a
  missing engine field read as software). Every assumption about `/transcode/sessions` held (JSON
  names, key match, `maxOffsetAvailable` in seconds: 371 s of 5331 s = the server's 7.00 %, token
  allowed). All stops 200 (the check's: 404, no session to stop). Playlist: no type, target 1 s,
  one segment per second, end list. **Gaps for the findings report, not built:** zero-speed
  readings aren't counted apart and the mean mixes transcoder runs across a seek; no per-poll log
  line; no audio-underrun counter. mpv prints `h264: sps_id 1 out of range` about once a second on
  one H.264 file's direct play, with no drops.
- **2026-12-09, step 4.3, Dev build D2:** `scripts/release.sh --dev` on `m17-probe` @ `54060be`
  (run by the user): build 54. Read back: stapled, `spctl` "Notarized Developer ID", bundle id
  `dev.mmtvl.launcher.dev`, 1.4.1 / 54, branch and commit in the plist, no `SUFeedURL`. The bump is
  `72b2bdf` on `m17-probe`, cherry-picked to `master` as `89b8866` (the branch is never merged).
  Deployed with `deploy-mm.sh --dev` after the user's yes: Dev build 54 running, sync `ok: true`
  from production build 52, nothing failed; `m17-probe` pushed at `72b2bdf`.
- **2026-12-09, step 4.3, first TV sitting (14:30–15:11; read by qa-deep, records and privacy
  PASS; step not done).** The user's notes: grid B feels best; subtitles fine; auto is best for
  HDR10 and DV, and asks that renderer and tone mapping become settings or an advanced menu during
  playback (for M18, in the findings report); 24 fps fine; **some options can't be reached: the
  menu runs past the screen**; no speaker walk in the build; audio seems fine.
  The records: 12 direct playbacks of 7 files, all `gpu-next`, `videotoolbox`, 60 Hz; first frames
  172–555 ms; 0 dropped on 11 of 12; 8 good, 4 skipped. Classes covered: SDR film, HDR10, DV 7,
  DV 8.1, TrueHD (Atmos, 7.1), DTS-HD MA, lossy surround, PGS, SRT, heavy remux. **No verdict:**
  DTS:X, ASS, sidecar, 60 fps, interlaced, MPEG-2, VC-1, AV1. Never run: renderer `gpu`, target
  peak, deband, interpolation, audio mode (passthrough), seek test, the transcode rows, any grid
  script (no `grids.jsonl`; "grid B" is by hand). The display lists 60 and 50 Hz only: no 24 Hz
  mode, so no switch. Tone mapping: all 12 curves stepped on one DV 7 file, ending on auto.
  **Faults.** (1) Layout: each column's window is 12 rows of 80 pt under a 104 pt band; the last
  rows of the list, the playback menu and the verdict sheet ("Save as Problem") are below 1080.
  (2) **Audio device:** the display's wake at 14:28 moved macOS's default output to the built-in
  speakers; mpv follows the default, so the first two playbacks were 2-channel on the mini's
  speakers until the user chose the HDMI output at 14:34; from then every playback went out as
  8-channel PCM over HDMI (5.1 sources in a 7.1 layout). The record doesn't name the device.
  (3) The poster run's "cold" passes reused the dry run's sizes, so the server had them cached
  (cold p50 ~4–6 ms). Poster numbers otherwise: 864 items, 0 failures; 14.2 / 27.9 / 55.1 MB at
  the three sizes; full decode p50 0.4 ms; 244.5 MB decoded for the whole library. (4) The speaker
  walk is hard-wired off (`PlexProbeSpeakerWalk.isAvailable = false`: no lavfi input in the
  vendored FFmpeg). (5) One DV 7 file's direct decision refused (2000 / 3000 / 4005: the selected
  audio stream isn't the first); the probe played mpv's first track anyway: for M18, tell the
  server the selected stream. (6) Fast tone-mapping changes stalled rendering (416 ms) with two
  audio underruns: matters only if M18 offers curve changes during playback. Decision Check on the
  mini: both `+hls-target` rows, `platform-chrome` and `all` can transcode (1001 / 1001);
  `client-profile-generic` alone can't (2000 / 4005). **Taken:** step 4.4 is needed (its "a probe
  fault blocked verdicts" condition): fix the layout, record the audio device, make the cold pass
  cold; then Dev build D3 and the rest of the session.
- **2026-12-09, step 4.4, built (`6620f94`):** new `PlexProbeRowWindow.swift`: a list longer than
  its window shows a window that follows the focus, with "N more" lines above and below that
  together take one row's height. Windows: list 8 rows, verdict sheet 9, playback menu 9; the
  Decision Check table scrolls with Up/Down; every screen's last line ends at or above 1040 pt
  (measured in `NSHostingView` at 1920 wide: list 956, playback menu with the seek panel 1012,
  verdict sheet 1036, stats 781). **Not seen on a screen:** the glass panels don't draw off screen,
  so the look and the TV's overscan are the user's check. Records are version 4: `audioOutput`
  (mpv's `audio-device`, macOS's default output name and transport, channels, layout; the log gets
  only `hdmi` / `built-in` / `other` and a channel count). Posters: each run's cold sizes are
  2 × 3 px larger per run (`run` and `coldSizes` in `images.json`, the run number wraps at 1000),
  and the previous run's poster files are removed after the new `posters.json` is written.
  **No speaker walk (the user, 2026-12-09):** the row stays with its reason ("Not in this build:
  mpv has no lavfi input"); Part B rests on the receiver's display. Security: PASS; lows left: a
  same-user race on the poster folder between the run's start and the clean-up. QA minors left:
  the layout test estimates a two-line status and a wrapped seek summary (1–2 pt of slack at the
  worst case). The mini was switched back to production after the first sitting (the user's yes).
- **2026-12-09, step 4.3/4.4, the second TV sitting (Dev build 55), the user's notes so far.**
  *Layout:* every list and margin fits on the TV. *Posters:* only grid B works well. Holding a
  direction looks like a stutter, not a skipped frame; the scroll is too fast to see what passes;
  the animation "could be smoother". Not measured: no frame times were recorded for the grids, so
  the cause is a hypothesis (**unverified**): held keys arrive as repeats, each starting a new
  eased scroll, which gives start-stop motion at the repeat rate whatever the display rate. Check
  in M18 by logging frame intervals during a held scroll; design for a constant-speed scroll with a
  speed cap while a key is held. *Renderer:* no visible difference between the choices.
  *Target peak:* Auto and 203 look the same, 100 is brighter; no preference. *Interpolation:* no
  clear difference (a better look on 60 fps material is not its doing: at 60 fps on a 60 Hz
  display it has nothing to blend). *Seek test:* very slow on the heavy remux; the numbers are in
  the mini's records, not read yet. For the report: on this TV (SDR plasma, 60 Hz) the three
  picture options give the user nothing to choose by, so M18 ships "auto" and keeps them in an
  advanced menu at most.
- **2026-12-09, step 4.3, the second sitting ended (the user).** All three transcode rows worked
  on a 1080p SDR file. Every class that lacked a verdict was played (DTS:X, ASS, sidecar, 60 fps,
  interlaced, MPEG-2, VC-1, AV1); verdicts are in the mini's records. Lip sync is good. **Closed by
  the user without a further run:** the DTS-HD MA repeat and Part C (the Plex HTPC comparison on
  six files): "I haven't seen anything that makes me regret". Not reported: what the receiver's
  display showed for AC-3/DTS passthrough (the records' `audioOutput` is the evidence left).
  Records collected from the mini (read-only) into the scratchpad folder `tv-session-2/`; the mini
  was switched back to production (the user's yes; read back, and the TV checked by the user).
- **2026-12-09, step 4.3, the second sitting's records (read by qa-deep, PASS):** 19 version-4
  records, 14 files: 16 direct, 3 transcode rows; 10 good, 6 skipped. All on HDMI as PCM (17 at
  8 channels, 2 stereo); no passthrough selected anywhere. Verdicts now for DTS:X, ASS, 60 fps,
  interlaced, MPEG-2, VC-1, AV1. **Sidecar has none:** the probe never loads a sidecar file.
  The "60 fps" file delivered 29.97 fps; it and the interlaced file decoded in software
  (VideoToolbox refused them) with no deinterlacer. **The heavy remux's seek test:** all four
  seeks timed out at 15 s; mpv reports the file's MKV index missing at load (cause inferred).
  Transcode rows on a 1080p SDR file: speeds 5.3× / 10.9× / 4.5×, 0 stalls, stops answered 200.
  Posters: the cold pass was cold this time (p50 115 / 134 / 425 ms). **No grid script ran**, so
  the grids have no frame times from the mini. The numbers are in the findings report.
- **2026-12-09, step 4.5:** the findings report is written. Not answered there, each with its
  reason: D62's margin and memory limit, grid frame times on the mini, sidecar subtitles,
  passthrough, channel order by speaker, HLG / DV 5 / DV 8.4, the Plex HTPC side-by-side.

## Pending approvals

| # | Date | Step | Question | Taken (recommended) | Alternatives | Effect if overridden | Approved? |
|---|---|---|---|---|---|---|---|
| 1 | 2026-12-05 | 0.1 | A test that already fails on this Mac (`TileArtTests/plainIconsGetGlyphArtOnTheirBackground()`, Retina main display): fix it in M17? | Leave it; count it as known in every step's suite run | (a) give `cgImage` an explicit 1x context in `TileArt.glyph(of:)`; (b) loosen the test to 512 × the screen's scale | A small fix step with its own QA; (a) changes the glyph art's pixel size on HiDPI screens | Approved 2026-12-09 |
| 2 | 2026-12-05 | 0.2 | Dev's About page and label wording the plan doesn't give | Version row "<version> Dev"; empty Branch/Commit rows "Not Recorded"; label "… · Dev" alone when either is missing | Leave the Version row as production's; other wording | Text-only change in `SettingsModel+Pages.swift` / `AppVersion.swift` and their tests | Approved 2026-12-09 |
| 3 | 2026-12-05 | 0.5 | How the deploy script knows production has the sync | Production's version ≥ 1.4.1 | An Info.plist marker key read by the script | A key in `Config/Updater-Info.plist` and a script change | Approved 2026-12-09 |
| 4 | 2026-12-05 | 0.5 | What a failed or timed-out sync does | Reopen production, exit 1; Dev installed, not opened | Open Dev anyway with a warning; leave both stopped | A few lines in `deploy-mm.sh`'s remote script | Approved 2026-12-09 |
| 5 | 2026-12-05 | 0.5 | Production script changes beyond L8 (the fetch and counter check in production `release.sh`; zip-name restriction, option checks in `deploy-mm.sh`; `.sha256` pruning) | Keep them | Limit the counter check to `--dev`; revert the deploy checks | The counter rule could again be bypassed from the production side | Approved 2026-12-09 |
| 6 | 2026-12-05 | 0.5 | Open minors and untaken lows: a test for `run_sync`'s failure returns; reopen production when Sparkle reappears during a failed sync; `spctl` and bundle-id checks on the **production** deploy path | Not done now (step 0.6's review may raise them again) | Fix in a small follow-up before the merge | One more implementer + QA round on `scripts/` | Approved 2026-12-09 |
| 7 | 2026-12-05 | 1.1 | The local libmpv: libcurl on or off; which libplacebo | libcurl off; libplacebo master `bfdb8dec` + MR 962 from the contributor's fork, pinned by commit | libcurl on with `curl-enabled=no` set by the app; hand-port MR 962 onto 7.387.0 | A rebuild (about 8 min) and new checksums | Approved 2026-12-09 |
| 8 | 2026-12-05 | 0.4 | Should release builds accept only a Developer ID-signed MMTVL Dev for the sync (the plan's requirement accepted any certificate of the team) | Yes: non-DEBUG builds pin Developer ID; Debug keeps the team-only check | Team-only everywhere, as the plan wrote | One line in `DevSync.devRequirement` and its test | Approved 2026-12-09 |
| 9 | 2026-12-05 | 0.4 | Open lows on the sync (path-compared trusted apps, descriptor-relative writes, the extra-keychain tripwire, L6 signature check, `isTerminated` test) and production's `Keychain.set` naming no keychain | Not done now; `Keychain.set` left for a later milestone | Fix `Keychain.set` (confine to the login keychain) before 1.4.1; use the private requirement SPI | An implementer + QA + security round on `App/Keychain.swift` / `DevSync.swift` | Approved 2026-12-09 |
| 10 | 2026-12-05 | 1.2 | A Release build on `m17-probe` doesn't link (arm64-only libmpv) | Leave it: the branch is never merged and Dev builds use Staging, which is set to arm64 | `ARCHS = arm64` on Release too | One build setting | Approved 2026-12-09 |
| 11 | 2026-12-05 | 2.1 | Which items the scan reads stream details for | At most 60 per class, highest bitrate first (L18's wording) | Separate sampling for the stream-only classes (subtitles, HDR kinds), e.g. lowest bitrate too | More metadata requests per scan; a change in `PlexProbeCatalog.candidateKeys` | Approved 2026-12-09 |
| 12 | 2026-12-05 | 2.2 | Open lows on the probe player (account-token fallback, no response size cap, cache sizes, split-line redaction) | Not done now: Dev-only spike code | Require the server token; cap responses | A small implementer + QA round | Approved 2026-12-09 |
| 13 | 2026-12-05 | 2.4 | mpv fetches the transcode's media playlist itself, and reloads it, without the app's origin check (the app checks the copy it fetched). Only the server could abuse it, and it already holds the token | Left as is for the probe (security review: acceptable) | A loopback relay for transcode loads that re-checks every reload | A larger implementer + QA round | Approved 2026-12-09 |
| 14 | 2026-12-05 | 3.1, 3.2 | How to read four loose points of the plan | Cold passes at 1×, 1.5× and 2.25× the grid's size (4, 8, 16 at a time), each followed by a warm pass; only grid-size posters kept on disk; "then pages" = 10 s of Channel Down at the repeat rate; blank cells sampled per frame over the visible rows, the same rule for all three grids | Fresh sizes a few pixels apart so cold times compare across concurrencies; keep every size (2.5–3 GB); a fixed page count; per-grid draw hooks | A small implementer + QA round | Approved 2026-12-09 |
| 15 | 2026-12-05 | 4.2 | Eight lows from the security review of the probe branch: a poster path may name any path on the server (L17's read-only rule rests on the server's own metadata); `posters.json` names aren't checked before they are read; the poster folder's parent may be a link; posters are decoded whatever their real format; the poster cache is never cleaned; a SIGTERM (`--switch prod`) during a transcode check leaves the session to time out; `release.sh --dev` doesn't run `verify-checksums.sh`; the account-token fallback now also covers poster requests | Left open while the on-screen run is in progress; the cheap ones (poster path pattern, name pattern, JPEG-only decode, checksums in `release.sh --dev`) are to be fixed before the Dev build of this branch | Fix all eight; or accept all for a Dev-only spike | One implementer + QA round | Approved 2026-12-09 |
| 16 | 2026-12-09 | 4.2a | How strict the poster path and JPEG checks are | Paths only `/library/metadata/<digits>/(thumb|art)/<digits>`; multi-picture JPEGs (MPO) skipped; both counted in `images.json` | Widen to other `/library/…` shapes; accept multi-picture JPEGs | A few lines in `PlexProbeImages.swift` and its tests; needed only if the dry run shows a count above 0 | Approved 2026-12-09 |
| 17 | 2026-12-09 | 4.2a | Four lows from the security pass on step 4.2a (none new in it; all need the same user or a local account): cached posters and `posters.json` are read through links with no size cap; `check_vendored_frameworks` passes when `verify-checksums.sh` is missing even if the project still links the local package; the archive reuses `build/`, so Xcode may link an older copy of an xcframework than the one hashed (**unverified**: change a byte in the copy under `build/`, archive, see which is linked); `Vendor/MPVKit-local/.swiftpm` is mode 0777 | Left as they are for a Dev-only spike | `chmod 755` the folder; lstat and cap the reads; fail the check when the project links the package and the script is missing | One small implementer + QA round | Approved 2026-12-09 |
| 18 | 2026-12-09 | 4.1a | How to settle the decision request's 400 when nobody but the user's server can answer | The probe tries the candidate request variants itself (baseline, then each single change, then all), uses the first that gets a 2xx for the session, logs and records names and status codes, and has a "Decision Check" tool that shows the whole table | A diagnostic-only tool and a second fix round; the user sends the server's own log | Less throwaway code, one more round trip with the user | Approved 2026-12-09 |
| 19 | 2026-12-09 | 4.1b | The decision now answers 200 but the server has no HLS conversion profile for the Generic or Chrome identity | The probe sends an HLS transcode target of its own (`X-Plex-Client-Profile-Extra`: MPEG-TS, H.264, AAC/AC-3) with the identities that got 200, and counts a variant as working only when the decision's codes say conversion is available | Ask for DASH instead (needs a DASH demuxer in the libmpv build, unverified); drop transcoding from the spike and report it as not working | One more code round and one more short re-run by the user before the TV session | Approved 2026-12-09 |
| 20 | 2026-12-09 | 4.1c | A transcode buffers and the probe's records can't say why | Add measurements only: stall count and time (`paused-for-cache`), seek waits kept apart from draw gaps, cache lead, and a read-only GET of the server's own transcode session (speed, throttled) every 5 s during a transcode row | Build seek-by-restart and timeline/ping in the probe (timeline writes to the server: against L17); leave it and report "buffers" without a cause | One more code round before the TV session; the findings report can say whether the server or the client is the limit | Approved 2026-12-09 |

## Closing

**Decision (step 4.6): go** (the user, 2026-12-09), on the recommendation in the findings report
([M17-findings.md](../M17-findings.md)), with its three conditions:

1. 4K Dolby Vision always direct-plays: the user's server converts it below real time.
2. The Plex client ships our own LGPL build of newer mpv (`gpu-next` in the render API, the
   CoreAudio fix); Q47 settles how, in M18 planning.
3. M18 measures the held-key poster grid scroll on the mini before the grid's design is fixed.

Left behind on purpose: branch `m17-probe` and its worktree (never merged; the probe is the
reference for M18's player and API work); MMTVL Dev build 55 on the mini; the sittings' records
in this Mac's scratchpad (private, not kept). Not tested in the spike, carried to M18 by the
findings report: sidecar subtitles, passthrough, deinterlacing, grid frame times on the mini,
D62's margin and memory limit, HLG and Dolby Vision 5 / 8.4.
