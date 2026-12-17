# M24 — What's New: the update popup and after-update notes

## Status

**Overall: ✅ Done 2026-12-17** · 13 / 14 steps (12 skipped) · released as 1.6.0 build 62 · P1–P6 approved by the user 2026-12-17 · the TV checks are listed for the user

| # | Step | Role | Status | QA | Commit / note |
|---|---|---|---|---|---|
| 1 | The notes file and its catalog: `whats-new.json`, `ReleaseNotes`, `WhatsNewCatalog` | implementer | ✅ | ✅ | e8f4e53 · P1 |
| 2 | Notes from the feed: `AvailableUpdate.notes`, `SparkleBridge` | implementer, security | ✅ | ✅ | 0ae4db1 · P2 · security: no medium+ |
| 3 | State and policy: `whats-new-state.json`, `WhatsNewPolicy` | implementer | ✅ | ✅ | 8cae470 |
| 4 | The panel's model: `UpdatePrompt` | implementer | ✅ | ✅ | 505c103 |
| 5 | The panel's view: `UpdatePromptView`, Theme tokens, `-whatsNewPreview` | designer | ✅ | ✅ | c5231fd · P4 · Clear glass not captured: 👤 |
| 6 | The router: presenting, routing, the PIN for Update Now | implementer, security | ✅ | ✅ | da88871 · P5 · security: no medium+ |
| 7 | `WhatsNewController` and AppDelegate wiring | implementer | ✅ | ✅ | 3545aac · P6 |
| 8 | Settings → System → Software Update → What's New | implementer | ✅ | ✅ | e38442f |
| 9 | The scripts: notes in the appcast, the release check | implementer, security | ✅ | ✅ | 177602e · P3 · security: no medium+ |
| 10 | Docs: `CLAUDE.md`, README, master plan | doc | ✅ | – | with this commit; the master plan row turns Done at close-out |
| 11 | Final QA and security review | qa, security | ✅ | ✅ | f1e9063 · QA PASS · security: no medium+ |
| 12 | Dev build on the mini; checks on the TV | human, release | ⏭️ | – | No Dev build (R2, 2026-12-17); the TV checks are done by the user after the run, on the 1.6.0 release |
| 13 | Close-out: PR, merge on green, archive the plan | release, doc | ✅ | – | [PR #27](https://github.com/dwolcot1/mmtvl/pull/27) squash-merged as 9157b54 (the repo has no CI); branches deleted; archived 2026-12-17 |
| 14 | Release 1.6.0 (R3, added 2026-12-17): Version commit with the notes entry, `scripts/release.sh`, push, tag, publish | release | ✅ | – | Version 6fc2b7e, Build 62 3c7d478, tag `v1.6.0`, [published](https://github.com/dwolcot1/mmtvl/releases/tag/v1.6.0) 2026-12-17 (read back: Latest, zip + `appcast.xml`, live feed 1.6.0 / 62 with the two notes) |

Legend: ⬜ not started · 🔵 in progress · ✅ done · 🟡 done, pending approval · 🔴 blocked · 👤 waits for the user · ⏭️ skipped

| | |
|---|---|
| Depends on | M15 (the updater, D58; the home notice, M15 L11), M7m (menus over the home screen, still screens, D50, D51), M17 (MMTVL Dev, D65) |
| Master plan decisions used | D20, D29, D51, D58, D65; new **D70** (replaces M15 L10) |
| Planned | 2026-12-17 |
| User request | 2026-12-17: "a popup notification on the Home Screen only with a button to show what's new; and after an update, on the first run, if the user didn't view What's New in the notification, a popup showing a clean, simple, high-level review of changes. Details aren't necessary, e.g. 'Added support for TV remote control via HDMI-CEC'; 'Security fix to address a PIN bypass flaw'." |

## Next session starts here

- **Done.** Nothing is left to build. Open for the user: the TV checks (step 12's list, on the released 1.6.0; the update popup itself first shows for the release after 1.6.0, which also settles U1).
- **Read:** this plan; `MMTVL/Updates/UpdateStatus.swift`, `MMTVL/Updates/SparkleBridge.swift`, `MMTVL/Launcher/PowerMenu.swift` (the pattern every new pure type follows).
- **Verify with:** `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test` (the last line must read "Test run with N tests … passed").
- **Branch:** `m24-whats-new`, cut 2026-12-17 from `docs-1.5.0` (`origin/master` + this plan's commit, which travels in the PR).
- **Run order (confirmed 2026-12-17):** step 1, then steps 2–8 in order in the main tree (each uses the previous step's types or the same files) with step 9 in its own worktree at the same time (scripts only; needs only step 1's `whats-new.json`), merged back between steps; then 10, 11, 13, 14.

## Goal

MMTVL tells the user about updates in plain words. When an update is found, a small popup appears on the Home Screen (never over Live TV, YouTube, Settings or another app) with **What's New**, **Update Now** and **Later**. What's New shows a short, high-level list of what the update changes ("Added TV remote control over HDMI-CEC"). After an update, the first time the Home Screen shows, the same list appears once, unless the user already read it in the popup. The list can be opened again from Settings → System → Software Update → What's New.

## Out of scope

- Detailed release notes, links, pictures or formatting on the TV: the notes are a few plain sentences. The full notes stay on the GitHub release page.
- Notes for versions other than the installed one and the offered one (no history screen).
- The Roku app (it has no updater).
- Cutting the release that ships this (the user decides when; *Decisions needed*, R3).
- Changing when or how updates install (M15's Automatic Updates rules are unchanged).

## Research & findings

Checked in the source on 2026-12-17 (`origin/master` at `398cda5`).

### The updater today

- **F1. No notes anywhere (M15 L10).** `scripts/make-appcast.sh:10-12` writes no `description` and no `releaseNotesLink`; `scripts/test_make_appcast.sh:55-56` asserts both are absent. `SparkleBridge.showUpdateReleaseNotes` is empty (`MMTVL/Updates/SparkleBridge.swift:48-51`). M15 L10's reason was that the GitHub notes are Markdown with install lines and checksums, and that linked notes would need their own signature. This milestone replaces L10 with embedded plain-text lines (D70), which need no extra signature (F3).
- **F2. What the app knows about an update.** `AvailableUpdate` (`MMTVL/Updates/UpdateStatus.swift:4-7`) holds `version` and `build` only, built in `SparkleBridge.update(_:)` (`SparkleBridge.swift:17-19`) from `SUAppcastItem.displayVersionString` and `versionString`. `UpdateStatus` (`UpdateStatus.swift:32-76`) carries it in `.available`, `.downloading`, `.installing`, `.ready`. `FakeUpdaterEngine` (`MMTVL/Updates/UpdatePreview.swift`, Debug only) replays states for `-updatePreview`; its update is `UpdatePreview.update` (`:15`).
- **F3. Sparkle 2.10.1 parses embedded notes** (the pinned version, `Package.resolved`; read in `build/SourcePackages/checkouts/Sparkle/Sparkle/`). `SUAppcast.m:133-145` reads `<description>` with `node.stringValue` (line breaks are kept) and its `sparkle:format` attribute (`SUConstants.m:69`). `SUAppcastItem.h:158,173` exposes `itemDescription` and `itemDescriptionFormat`; `SUAppcastItem.m:521-540` lowercases the format and accepts `plain-text`, `markdown` and `html`, defaulting to `html` when the attribute is missing or unknown. The feed is signed and the signature is required (`Config/Updater-Info.plist:15` `SURequireSignedFeed`), and the signature covers the whole file, so the description comes from the holder of the EdDSA key or the feed is refused. A test feed set with `defaults write … SUFeedURL` is still checked against the same public key (M15).
- **F4. The home notice.** `UpdateStatus.homeLabel(installed:)` (`UpdateStatus.swift:71-75`) gives "Update Available: 1.5.0"; `AppDelegate.setUpUpdater` (`MMTVL/App/AppDelegate.swift:413-441`) copies it to `router.homeUpdateLabel` on every status change (`:435-440`); `HomeView.swift:116-117` draws it as a capsule under the version capsule. It stays as it is.
- **F5. Installing.** `SoftwareUpdater.install()` (`MMTVL/Updates/SoftwareUpdater.swift:264-274`) installs a held (staged) update, else starts a user-initiated check answered Install all the way; while Sparkle's own session runs (an automatic download) it does nothing. A failed install toasts "Couldn't Install the Update" (`:127`). Settings reaches it through `SettingsEnvironment.installUpdate` (`MMTVL/Settings/SettingsEnvironment.swift:28`, wired at `AppDelegate.swift:1714`). In the automatic modes a found update is `.available` only briefly, then `.downloading`, then `.ready`.
- **F6. The updater is off** in Debug builds, in `-windowed` mode and in MMTVL Dev (`SoftwareUpdater.offReason`, `SoftwareUpdater.swift:190`), so the update popup can only be seen there with a fake engine (`-updatePreview`, Debug) or the new preview flag (step 5).

### Popups over the home screen today

- **F7. The pattern to copy.** `PowerMenu` (`MMTVL/Launcher/PowerMenu.swift:22-73`) and `TileMenu` (`MMTVL/Launcher/TileMenu.swift`) are pure `nonisolated` structs with `handle(_ command:) -> Outcome`, `choose(index:)` and `focus(index:)`; `PowerMenuView` / `TileMenuView` (`MMTVL/Launcher/TileMenuView.swift`) draw a centered `.glassPanel()` of rows on the 1920 × 1080 canvas with `Theme.liveMenuWidth` (720), `liveMenuTitleFont`, `settingsRowFont`, `focusedRowFill`, a lock symbol on rows that need the PIN, and a hint line.
- **F8. Where the router holds and routes them.** `AppRouter.powerMenu` / `tileMenu` (`MMTVL/Launcher/AppRouter.swift:171-185`); `handle(_:isRepeat:)` (`:873-930`) routes Power first, then the power menu, then the tile menu (Home closes it and continues), then the screen. `screen`'s `didSet` (`:26-36`) closes the tile menu when the screen changes. `isStillScreen` (`:592-601`) and the still-screen name (`:691-699`) list the menus. `LauncherRootView` (`:1600-1667`) draws `tileMenuOverlay` and `powerMenuOverlay` with `Theme.menuDim` and `Theme.menuFadeAnimation`. `activateTile` (`:1227-1240`) shows the checks for "nothing else is open": `isAppActive`, `screen == .home`, `isLeavingHome`, the menus, `movingTileID`.
- **F9. The PIN.** `PINPurpose` (`MMTVL/PIN/PINFlow.swift:4-15`); `AppRouter.requestPIN(_:)` (`AppRouter.swift:1343-1347`) and `finishPIN` (`:1366-1399`), where each purpose continues after `.verified`. Settings always asks for the PIN when one is set, so installing from Settings is behind the PIN today. Update Now on the popup must be too (L8).
- **F10. No "last command" time exists.** The router keeps `pointerLocationAtLastCommand` (`:210`) but no timestamp; step 6 adds one.
- **F11. Toasts:** `OverlayToast.shared.show(_:symbol:)` (`MMTVL/DesignSystem/OverlayToast.swift:28`).

### Files and state

- **F12. Bundled JSON.** A file under `MMTVL/` is a target resource automatically (file-system-synchronized groups) and ships flat in `Contents/Resources`, so its name must be unique (`college-teams.json` is the precedent).
- **F13. Config files.** `JSONConfigFile<Value>` (`MMTVL/App/JSONConfigFile.swift`): a missing file is written with defaults, a corrupt one is moved to `.bak`. The folder is `LaunchItemStore.defaultDirectory` (`MMTVL/Launcher/LaunchItemStore.swift:7-9`; Dev has its own). `AppDelegate.applicationDidFinishLaunching` loads `settings.json` at `AppDelegate.swift:119-121`: whether that file existed **before** this line tells a fresh install from an existing one.
- **F14. Dev sync.** `DevSync.fileNames` (`MMTVL/App/DevSync.swift:35-39`) is an explicit list; a file not in it is neither copied to Dev nor removed from Dev. `whats-new-state.json` stays out of it, so Dev keeps its own state.
- **F15. Versions.** `AppVersion.current` (`MMTVL/App/AppVersion.swift`); `MARKETING_VERSION` is 1.5.0 (build 61 released 2026-12-17).

### Scripts

- **F16. `make-appcast.sh`** takes `<zip> <tag> <version> <build> <out.xml>`, checks every value against a plain pattern "so nothing needs escaping" (`:29-40`), and already reads the zip's own `Info.plist` with `unzip -p` and PlistBuddy (`:45-53`). Its test builds a dummy zip (`scripts/test_make_appcast.sh`).
- **F17. `release.sh`** checks the tag, `MARKETING_VERSION` and the updater keys **before** the bump (`scripts/release.sh:72-84`), so a mistake can't spend a build number; shared checks live in `scripts/release-checks.zsh` with tests in `scripts/test_release_checks.sh`. Dev builds have no appcast.

### Unverified

- **U1.** That the feed's line breaks reach `itemDescription` intact on a real update check is read from Sparkle's source (F3), not seen running. Check: step 12's optional test-feed run, or the first release after the one that ships M24. If lines were joined, the parser would show one long line cut at 140 characters; nothing else breaks.

## Design

### The user's decisions (2026-12-17)

- **U-A.** The update popup has **What's New, Update Now, Later**. Update Now asks for the PIN when one is set.
- **U-B.** The update popup shows **once per update**. After Later (or Back, or Home) it doesn't return for that update; the capsule under the clock stays.
- **U-C.** The update popup shows in **every** Automatic Updates mode (Off, When Idle, At Night).
- **U-D.** Settings → System → Software Update gets a **What's New** row for the installed version.

### Local decisions

- **L1. One source for the notes:** `MMTVL/Updates/whats-new.json`, bundled in the app. The after-update popup reads it from the bundle; `make-appcast.sh` reads it **out of the release zip** and writes the version's lines into the signed feed. What the feed says is therefore exactly what the shipped app says.
- **L2. Plain text only.** Each note is one sentence of at most 140 characters, at most 6 per version, from the characters `A–Z a–z 0–9`, space and `. , ; : ' " ( ) / + % ! ? # -`. No `<`, `>` or `&` (the feed needs no escaping), no arrows or other symbols. A unit test and the scripts enforce the same rule.
- **L3. Feed notes are untrusted text even though the feed is signed.** Only a `plain-text` description is read; at most the first 2000 UTF-16 units; split on line breaks; each line trimmed, control and format characters (Unicode Cc and Cf, which includes bidi overrides) removed, cut to 140 characters; at most 6 lines; empty result = no notes. Drawn with `Text(verbatim:)`, never Markdown or `AttributedString`. Never logged (counts only).
- **L4. State is its own file,** `whats-new-state.json` (not `settings.json`, which Settings rewrites and the Dev sync copies): `seenVersion` (the newest version whose notes the user has seen) and `promptedUpdate` (the update the popup was answered for, `"<version>+<build>"`).
- **L5. The after-update popup shows when the installed version is newer than `seenVersion`** (compared number by number) and the bundled file has notes for it. Not newer (a rollback, or the same version with a new build): nothing, state unchanged. No notes for the installed version: `seenVersion` is set quietly. With no state yet: a fresh install (no `settings.json` before launch, F13) sets `seenVersion` quietly; an existing install (the upgrade from a build before M24) shows the notes.
- **L6. Reading What's New in the update popup sets `seenVersion` to the offered version,** so the after-update popup doesn't repeat it (the user's rule).
- **L7. Answered means answered:** What's New, Update Now, Later, Back and Home mark the update as prompted (or the notes as seen). A popup that closes because the screen changed (a cast, mirroring, the kiosk guard) isn't answered and shows again on the next visit to the Home Screen.
- **L8. Update Now is behind the PIN** (`PINPurpose.installUpdate`), with the lock symbol on its row. A cancelled PIN returns home; the update stays marked as prompted.
- **L9. It never appears under the user's thumb.** The popup is presented only on the home screen, MMTVL active, no menu open, no tile being moved, not leaving home, and after 3 s without a command (`AppRouter.updatePromptQuiet`). Presses in the first 0.5 s after it appears do nothing (`updatePromptGrace`). What's New is the focused row. Auto-repeats of Select and Back do nothing.
- **L10. After-update notes come before an update popup** when both are due (they describe what is running now).
- **L11. The update popup shows for `.available` and `.ready` only,** never while downloading or installing; if the status leaves those while the popup is open, it closes unanswered.
- **L12. Vertical rows like the power menu** (Up/Down, Select), so every remote and the phone work without new input rules. From the notes opened by What's New, Back returns to the update popup; everywhere else Back closes.
- **L13. The Settings row presents the same panel over Settings** (the one place it shows off the home screen, and only by the user's press).
- **L14. A preview flag for looking at it:** `-whatsNewPreview update|updateNoNotes|notes|afterUpdate`, compiled in Debug and MMTVL Dev builds only (`#if DEBUG || MMTVL_DEV`), in `-windowed` mode too. It shows sample or bundled notes; Update Now only logs. It writes no state.
- **L15. MMTVL Dev behaves like production for the after-update notes** (its own state file; first launch shows the installed version's notes once, which is a real test of that path on the TV). It never has an update popup, since its updater is off.
- **L16. After Update Now a toast says "Updating MMTVL. It will restart."** (the popup is gone and a download can take a while; a failure already toasts).
- **L17. Still screen.** The panel counts as a still screen like the menus (D51): it dims and the screen saver starts as usual; it is presented without waking a dimmed screen.

### `whats-new.json`

```json
{
  "releases": [
    {
      "version": "1.5.0",
      "items": [
        "Added support for the TV's own remote over HDMI-CEC.",
        "MMTVL's Live TV is now also available as a Roku app.",
        "Security: repeated wrong PINs now lock for longer each time."
      ]
    }
  ]
}
```

Newest first, one entry per marketing version, versions unique. The 1.5.0 texts above are a draft: **the user approves every entry's wording** (*Decisions needed*, R4). The release that ships M24 adds its own entry in its "Version x.y.z" commit (step 10 puts that in the release checklist).

### New and changed files

| File | Responsibility |
|---|---|
| `MMTVL/Updates/whats-new.json` (new) | The notes (above). |
| `MMTVL/Updates/WhatsNew.swift` (new) | `ReleaseNotes`, `WhatsNewCatalog`, the L2 rule, the L3 feed parser. Pure, `nonisolated`. |
| `MMTVL/Updates/WhatsNewState.swift` (new) | `WhatsNewState` (the file), `WhatsNewPolicy` (the decisions). Pure, `nonisolated`. |
| `MMTVL/Updates/WhatsNewController.swift` (new) | Main-actor glue: state file, catalog, updater status → what is due; answers from the router → state. |
| `MMTVL/Updates/WhatsNewPreview.swift` (new, `#if DEBUG \|\| MMTVL_DEV`) | L14. |
| `MMTVL/Launcher/UpdatePrompt.swift` (new) | The panel's pure model, like `PowerMenu`. |
| `MMTVL/Launcher/UpdatePromptView.swift` (new) | The panel. |
| `MMTVL/Updates/UpdateStatus.swift` | `AvailableUpdate.notes`. |
| `MMTVL/Updates/SparkleBridge.swift` | Fills `notes` from the appcast item. |
| `MMTVL/Updates/UpdatePreview.swift` | The preview update carries sample notes. |
| `MMTVL/PIN/PINFlow.swift` | `PINPurpose.installUpdate`. |
| `MMTVL/Launcher/AppRouter.swift` | `updatePrompt`, presenting, routing, the overlay. |
| `MMTVL/DesignSystem/Theme.swift` | The panel's tokens. |
| `MMTVL/App/AppDelegate.swift` | Builds the controller; wires updater, router and Settings. |
| `MMTVL/Settings/SettingsEnvironment.swift`, `SettingsTypes.swift`, `SettingsModel.swift`, `SettingsModel+Pages.swift` | The What's New row. |
| `scripts/make-appcast.sh`, `scripts/test_make_appcast.sh` | The description. |
| `scripts/release-checks.zsh`, `scripts/release.sh`, `scripts/test_release_checks.sh` | The pre-bump notes check. |

### Types

```swift
// WhatsNew.swift
nonisolated struct ReleaseNotes: Equatable, Sendable, Codable {
    var version: String
    var items: [String]

    static let maxItems = 6
    static let maxItemLength = 140
    static let maxFeedUnits = 2000
    /// L2: what a bundled item may hold (the scripts use the same class).
    static func isPlain(_ item: String) -> Bool
    /// L3. nil unless `format` is "plain-text" (any case) and at least one line survives.
    static func fromFeed(version: String, text: String?, format: String?) -> ReleaseNotes?
}

nonisolated struct WhatsNewCatalog: Equatable, Sendable, Codable {
    var releases: [ReleaseNotes]
    static let fileName = "whats-new.json"
    /// The bundled file; a missing or bad file is an empty catalog and one logged error (category Updater).
    static func bundled(_ bundle: Bundle = .main) -> WhatsNewCatalog
    func notes(for version: String) -> ReleaseNotes?
}

// WhatsNewState.swift
nonisolated struct WhatsNewState: Equatable, Sendable, Codable {
    static let fileName = "whats-new-state.json"
    var seenVersion: String?
    var promptedUpdate: String?          // "<version>+<build>"
}

nonisolated enum WhatsNewPolicy {
    /// Numeric, component by component ("1.10.0" > "1.9.2"); a missing component is 0; a non-number compares as 0.
    static func isNewer(_ version: String, than other: String) -> Bool

    enum LaunchDecision: Equatable, Sendable { case show(ReleaseNotes), markSeen, nothing }
    /// L5. `hadSettings`: settings.json existed before this launch read it.
    static func atLaunch(state: WhatsNewState, installed: String, catalog: WhatsNewCatalog,
                         hadSettings: Bool) -> LaunchDecision

    static func key(_ update: AvailableUpdate) -> String
    /// L11, U-B: the update to prompt for, or nil.
    static func updateToPrompt(status: UpdateStatus, state: WhatsNewState) -> AvailableUpdate?
}

// UpdateStatus.swift
nonisolated struct AvailableUpdate: Equatable, Sendable {
    var version: String
    var build: String
    var notes: ReleaseNotes? = nil       // new; the memberwise init keeps working for every existing call
}

// UpdatePrompt.swift
nonisolated enum UpdatePromptAction: String, Hashable, Sendable { case whatsNew, updateNow, later, ok }

nonisolated struct UpdatePrompt: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        case update(AvailableUpdate)                         // rows: What's New (only with notes), Update Now, Later
        case updateNotes(AvailableUpdate, ReleaseNotes)      // rows: Update Now, Later; Back → .update
        case afterUpdate(ReleaseNotes)                       // row: OK
        case installed(ReleaseNotes)                         // from Settings; row: OK
    }
    struct Item: Identifiable, Equatable, Sendable { var action: UpdatePromptAction; var title: String; var id: UpdatePromptAction { action } }
    enum Outcome: Equatable, Sendable { case none, close, back, choose(UpdatePromptAction) }

    let kind: Kind
    let items: [Item]
    private(set) var focusedIndex = 0
    var title: String        // "Update Available" / "What's New in MMTVL 1.6.0"
    var subtitle: String?    // "MMTVL 1.6.0" (with " (Build 62)" when the version equals the installed one) / nil
    var notes: [String]      // the bullet lines; empty for .update
    init(_ kind: Kind, installedVersion: String)
    mutating func handle(_ command: RemoteCommand) -> Outcome   // Up/Down clamp; Select chooses; Back/Menu: .back for .updateNotes, else .close
    mutating func choose(index: Int) -> Outcome
    mutating func focus(index: Int)
}
```

Row titles: "What's New", "Update Now", "Later", "OK". Hint line: "Select: choose · Back: close" (for `.updateNotes`: "Select: choose · Back: back").

### The router (`AppRouter`)

```swift
private(set) var updatePrompt: UpdatePrompt?                 // didSet → updateStillness(), like tileMenu
private(set) var updatePromptShowsPINLock = false
/// The controller: what is due right now (nil = nothing). Asked only when the router could present.
@ObservationIgnored var updatePromptProvider: (() -> UpdatePrompt.Kind?)?
/// The controller: an answer. `.closedUnanswered` is never sent (L7).
@ObservationIgnored var onUpdatePromptAnswer: ((UpdatePrompt.Kind, UpdatePromptAction) -> Void)?
/// Update Now, after the PIN when one is set.
@ObservationIgnored var onInstallUpdate: (() -> Void)?
@ObservationIgnored var updatePromptQuiet: Duration = Theme.updatePromptQuiet     // 3 s
@ObservationIgnored var updatePromptGrace: Duration = Theme.updatePromptGrace     // 0.5 s

/// The controller calls this when something became due (launch, a status change); the router also calls it when
/// the home screen shows, MMTVL becomes active, a menu closes, a move ends, and after each command on the home screen.
func updatePromptMayBeDue()
/// Settings' row (L13): presents `.installed(notes)` over Settings at once.
func showWhatsNew(_ notes: ReleaseNotes)
/// The controller: the status left `.available`/`.ready` (L11). Closes a `.update`/`.updateNotes` panel, unanswered.
func withdrawUpdatePrompt()
```

- `updatePromptMayBeDue()` cancels and restarts one task that sleeps `updatePromptQuiet`, then presents if **all** hold: `screen == .home`, `isAppActive`, `updatePrompt == nil`, `powerMenu == nil`, `tileMenu == nil`, `movingTileID == nil`, `!isLeavingHome`, at least `updatePromptQuiet` since the last command (a new `lastCommandAt: ContinuousClock.Instant?` set at the top of `handle`), and the provider returns a kind. Presenting doesn't call `feedIdleActivity` (L17). To keep key presses cheap, `handle` restarts the task only while `updatePromptPending` is true (a Bool the controller sets with the provider's state).
- `handle(_:isRepeat:)`: after the power-menu block and before the tile-menu block (`AppRouter.swift:904`):
  - panel open and command isn't Home: within the grace period, or a repeat of Select/Back/Menu → consumed, nothing; else `routeUpdatePrompt(command)`; return true.
  - Home: answer as `later` (`.update`, `.updateNotes`) or `ok` (`.afterUpdate`, `.installed`), close, and continue (Home goes home).
- Outcomes: `.close` → answer `later`/`ok` as for Home, close. `.back` → `updatePrompt = UpdatePrompt(.update(update), …)` with What's New focused. `.choose(.whatsNew)` → send the answer (`.update`, `.whatsNew`), show `.updateNotes`. `.choose(.updateNow)` → send the answer, close, then `hasPIN ? requestPIN(.installUpdate) : install`, where install = `onInstallUpdate?()` + the L16 toast. `.choose(.later)` / `.choose(.ok)` → answer, close.
- `finishPIN` `.verified` for `.installUpdate`: `screen = .home`, then install as above. Cancelled: `returnFromPIN()` (already the default path).
- `screen`'s `didSet`: any change closes the panel unanswered (L7). `isStillScreen`: true with a panel open. Still-screen name: "update popup" / "What's New".
- `LauncherRootView`: `updatePromptOverlay` between `tileMenuOverlay` and `powerMenuOverlay`, built like them (`Theme.menuDim`, the scaled canvas, `Theme.menuFadeAnimation`), with `onHover` / `onChoose` → `hoverUpdatePromptItem` / `chooseUpdatePromptItem` (the same guards as `hoverTileMenuItem`).
- Log, category `Updater`, notice level (kept by `log show`): "Update popup: 1.6.0 build 62 shown", "Update popup: What's New" / "Update Now" / "Later" / "closed (the screen changed)", "What's New: 1.6.0 shown (after the update)" / "(from Settings)" / "closed". Never a note's text.

### The controller (`WhatsNewController`)

```swift
final class WhatsNewController {
    init(catalog: WhatsNewCatalog, stateFile: JSONConfigFile<WhatsNewState>, installed: AppVersion, hadSettings: Bool)
    /// At launch, once: L5. Saves the state when it only marks.
    func start()
    /// From `SoftwareUpdater.onStatusChange` and once after `start`.
    func statusChanged(_ status: UpdateStatus)
    /// `AppRouter.updatePromptProvider`: after-update notes first (L10), then the update popup.
    func due() -> UpdatePrompt.Kind?
    var isPending: Bool { get }
    /// `AppRouter.onUpdatePromptAnswer`: L6, L7. Saves the state.
    func answered(_ kind: UpdatePrompt.Kind, _ action: UpdatePromptAction)
    /// Settings: the installed version's notes, if the catalog has them.
    var installedNotes: ReleaseNotes? { get }
    var onChange: () -> Void      // → router.updatePromptPending, router.updatePromptMayBeDue(), or withdraw
}
```

Answers → state:

| Panel | Action | State |
|---|---|---|
| `.update(u)` | `whatsNew` | `promptedUpdate = key(u)`, `seenVersion = u.version` (only if newer than the current `seenVersion`) |
| `.update(u)` / `.updateNotes(u, _)` | `updateNow`, `later` | `promptedUpdate = key(u)` |
| `.afterUpdate(n)` | `ok` | `seenVersion = n.version`; the pending notes are cleared |
| `.installed(n)` | `ok` | `seenVersion = n.version` if newer |

### AppDelegate

- Before `settingsFile.load()` (`AppDelegate.swift:121`): `let hadSettings = FileManager.default.fileExists(atPath: settingsFile.url.path)`.
- After `setUpUpdater(kiosk:)` (`:296`): build the controller (`WhatsNewCatalog.bundled()`, `JSONConfigFile(url: directory/whats-new-state.json, defaultValue: WhatsNewState())`, `AppVersion.current`, `hadSettings`), set the router's provider, answer and install hooks (`onInstallUpdate = { updater?.install() }`), call `start()`, then `statusChanged(updater.status)`.
- In `updater.onStatusChange` (`:435-438`): also `whatsNew.statusChanged(status)`.
- `SettingsEnvironment`: `whatsNewNotes: { whatsNew.installedNotes }`, `showWhatsNew: { router.showWhatsNew(notes) }`.
- With `-whatsNewPreview <state>` (L14): the provider returns the previewed kind once; answers and Update Now only log.

### Settings

`softwareUpdateSections` (`MMTVL/Settings/SettingsModel+Pages.swift:401-408`): right after the "Installed" row, when `environment.whatsNewNotes() != nil`:

```swift
SettingsRow(id: "update.whatsNew", title: "What's New", action: .showWhatsNew,
            description: "What changed in this version of MMTVL.")
```

New `SettingsAction.showWhatsNew` (`SettingsTypes.swift:357`), performed in `SettingsModel.swift` near `:440` as `environment.showWhatsNew()`.

### The feed

`make-appcast.sh` adds, after `<sparkle:minimumSystemVersion>`:

```xml
            <description sparkle:format="plain-text">First note.
Second note.</description>
```

(the continuation lines start at column 0, so no indentation enters the text). It gets the lines from the zip: `unzip -p "$zip" MMTVL.app/Contents/Resources/whats-new.json`, `plutil -convert xml1` to a temp file, then PlistBuddy `Print :releases:<i>:version` / `:items:<j>` until the entry whose version equals `<version>`. It **fails** when the file is missing, has no entry for the version, has no items or more than 6, or an item is empty, longer than 140 characters or has a character outside L2's class (zsh pattern `^[A-Za-z0-9 .,;:'\"()/+%!?#-]+$`). The usage, the argument count and the signing don't change.

`release-checks.zsh` gets `check_whats_new <json> <version>` with the same rules for the source file; `release.sh` calls it for production builds next to `check_source_updater_keys` (`:82-84`), before the bump.

## Implementation steps

Every step ends with the full suite green (`xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test`); quote its result line.

- [x] **1. The notes file and its catalog** `[implementer]`: files: `MMTVL/Updates/whats-new.json`, `MMTVL/Updates/WhatsNew.swift`, `MMTVLTests/WhatsNewCatalogTests.swift`, `MMTVLTests/ReleaseNotesFeedTests.swift`
  - Add the JSON exactly as in *Design* (the 1.5.0 draft). Add `ReleaseNotes` (with `isPlain` and `fromFeed`) and `WhatsNewCatalog`. `fromFeed` works on UTF-16 units for the 2000 cap, splits on `\n`, `\r\n` and `\r`, and removes scalars in general categories Cc and Cf before trimming.
  - Don't touch `project.pbxproj` (F12).
  - Done when: `WhatsNewCatalogTests` and `ReleaseNotesFeedTests` (see *Tests*) pass, including `bundledNotesCoverTheInstalledVersion`.

- [x] **2. Notes from the feed** `[implementer]` `[security]`: files: `MMTVL/Updates/UpdateStatus.swift`, `MMTVL/Updates/SparkleBridge.swift`, `MMTVL/Updates/UpdatePreview.swift`, `MMTVLTests/SoftwareUpdaterTests.swift`
  - `AvailableUpdate.notes` (default nil). `SparkleBridge.update(_:)` sets `notes: ReleaseNotes.fromFeed(version: item.displayVersionString, text: item.itemDescription, format: item.itemDescriptionFormat)`. Leave `showUpdateReleaseNotes` empty and update its comment (D70: embedded notes only; a `releaseNotesLink` is never fetched for display).
  - `UpdatePreview.update` gets two sample notes, so `-updatePreview available` shows the What's New row.
  - `UpdateStatus.homeLabel` and every Settings text keep using `version` and `build` only.
  - Pitfall: `SoftwareUpdater` compares and stores `AvailableUpdate` values (`knownUpdate`, `set`); a later event for the same update with the same notes must not change the status. Don't log `notes`.
  - Done when: a new test `notesTravelWithTheUpdate` (a `.found` event with notes → `status.update?.notes` equals them through `.available`, `.downloading`, `.ready`) passes and the existing updater suites still pass unchanged.

- [x] **3. State and policy** `[implementer]`: files: `MMTVL/Updates/WhatsNewState.swift`, `MMTVLTests/WhatsNewPolicyTests.swift`
  - As in *Design* (L4, L5, L11, U-B). `updateToPrompt` returns the update for `.available` and `.ready` when `key(update) != state.promptedUpdate`, in every automatic mode (U-C); nil for every other status.
  - Done when: `WhatsNewPolicyTests` pass.

- [x] **4. The panel's model** `[implementer]`: files: `MMTVL/Launcher/UpdatePrompt.swift`, `MMTVLTests/UpdatePromptTests.swift`
  - As in *Design*, modeled on `PowerMenu` (F7). `.update` without notes has no What's New row and focuses Later (never Update Now by default).
  - Done when: `UpdatePromptTests` pass.

- [x] **5. The panel's view and the preview flag** `[designer]`: files: `MMTVL/Launcher/UpdatePromptView.swift`, `MMTVL/DesignSystem/Theme.swift`, `MMTVL/Updates/WhatsNewPreview.swift`, `MMTVL/Launcher/AppRouter.swift` (only a temporary or minimal hook to show a panel for screenshots, if step 6 hasn't landed; say so in the hand-back)
  - A centered `.glassPanel()` on the canvas in the family of `PowerMenuView` (F7): title (`Theme.liveMenuTitleFont`), optional subtitle, the notes as a bulleted list (one or two lines each, `Text(verbatim:)`, `Theme.settingsRowFont` size or one step smaller, generous line spacing), then the rows (the menus' row style, the lock symbol on Update Now when `hasPIN`), then the hint. "Clean and simple" is the user's brief: no icons per note, no scrolling (6 notes of 140 characters must fit; wrap to two lines).
  - New `Theme` tokens (no literals in the view): `updatePromptWidth` (wider than `liveMenuWidth`, about 960), `updatePromptNoteFont`, `updatePromptNoteSpacing`, `updatePromptQuiet` (3 s), `updatePromptGrace` (0.5 s). Reduce Transparency gives the solid panel through `.glassPanel()` as elsewhere.
  - `WhatsNewPreview` (L14): `enum State: String { case update, updateNoNotes, notes, afterUpdate }`, `static var requested: State?` from the `whatsNewPreview` default, and `kind(for:)` returning sample kinds (bundled notes for `afterUpdate`).
  - Done when: screenshots of all four states at 1920 × 1080 (`open build/Build/Products/Debug/MMTVL.app --args -windowed YES -whatsNewPreview update`, or off-screen renders as M15 step 8 did when the screen is locked) are attached to the hand-back, each with the longest case (6 notes of 140 characters) and the shortest (1 note), with Glass styles Clear and Solid; nothing is clipped; the project builds.

- [x] **6. The router** `[implementer]` `[security]`: files: `MMTVL/Launcher/AppRouter.swift`, `MMTVL/PIN/PINFlow.swift`, `MMTVLTests/AppRouterTests.swift` (or a new `MMTVLTests/UpdatePromptRouterTests.swift` using the same test support)
  - Everything under *The router*. Add `PINPurpose.installUpdate`; check every `switch` over `PINPurpose` (the PIN screen's title text among them: "Enter PIN to update MMTVL").
  - Pitfalls: the screen's `didSet` must close the panel **without** an answer; Home must both answer and go home; Power and the power menu keep working over the panel (they're routed first); the Menu command does nothing while the panel is open; the tile menu must not open under it (`openTileMenu`'s guard gets `updatePrompt == nil`).
  - Security focus: Update Now can't run without the PIN when one is set (no path through click, hover + Select, the phone, a held key or the grace period); the PIN lockout applies as for every purpose.
  - Done when: the router tests in *Tests* pass.

- [x] **7. The controller and the wiring** `[implementer]`: files: `MMTVL/Updates/WhatsNewController.swift`, `MMTVL/App/AppDelegate.swift`, `MMTVLTests/WhatsNewControllerTests.swift`
  - As in *The controller* and *AppDelegate*. The state file is saved on every change; a failed save is logged (category `Updater`) and the in-memory state still applies for this run.
  - Done when: `WhatsNewControllerTests` pass, and by hand on this Mac: `open build/Build/Products/Debug/MMTVL.app --args -windowed YES -updatePreview available` shows the update popup about 3 s after the home screen appears; What's New shows the sample notes; Later closes it; a relaunch with the same arguments shows no popup (the fake update's key is remembered in `~/Library/Application Support/MMTVL/whats-new-state.json`); deleting that file's `promptedUpdate` shows it again. Quote the `Updater` log lines.

- [x] **8. Settings → Software Update → What's New** `[implementer]`: files: `MMTVL/Settings/SettingsEnvironment.swift`, `SettingsTypes.swift`, `SettingsModel.swift`, `SettingsModel+Pages.swift`, `MMTVL/App/AppDelegate.swift`, `MMTVLTests/SettingsModelTests.swift`, `MMTVLTests/SettingsTestSupport.swift`
  - As in *Settings*. The row shows in every updater state, also "Updates Are Off".
  - Done when: `softwareUpdateHasWhatsNewRow`, `softwareUpdateHidesWhatsNewWithoutNotes` and `whatsNewRowCallsTheEnvironment` pass; by hand, `-settingsDemo "system/softwareUpdate"` shows the row and Select opens the panel over Settings.

- [x] **9. The scripts** `[implementer]` `[security]`: files: `scripts/make-appcast.sh`, `scripts/test_make_appcast.sh`, `scripts/release-checks.zsh`, `scripts/release.sh`, `scripts/test_release_checks.sh`
  - As in *The feed*. Update `make-appcast.sh`'s header comment (it says "No release notes … L10"). In `test_make_appcast.sh`: the dummy zip gets `MMTVL.app/Contents/Resources/whats-new.json`; replace "no description" with checks that the description exists once, has `sparkle:format="plain-text"`, and its text equals the items joined by line breaks; keep "no releaseNotesLink"; add refusals (no file in the zip, no entry for the version, 7 items, an empty item, a 141-character item, an item with `<`, with `&`, with a non-ASCII character).
  - Security focus: nothing from the JSON reaches the XML or a shell word unchecked; the pattern is applied to the whole item (anchored), and the JSON is never `eval`ed or sourced.
  - Done when: `zsh scripts/test_variant.sh && zsh scripts/test_release_checks.sh && zsh scripts/test_make_appcast.sh` all print their "passed" lines with the new checks counted, and `xmllint --noout` accepts a feed made from the real `whats-new.json`.

- [x] **10. Docs** `[doc]`: files: `CLAUDE.md`, `README.md`, `docs/plans/MASTER_PLAN.md`
  - `CLAUDE.md`: under the config files, `whats-new-state.json` (keys, "safe to delete; delete it to see the after-update notes again", not copied by the Dev sync); in the M15 text and the release notes, that the appcast now carries a plain-text description taken from the zip's `whats-new.json`; in the **release checklist**: "add the version's entry to `MMTVL/Updates/whats-new.json` in the Version commit (at most 6 plain sentences, the user approves the wording)"; `-whatsNewPreview` next to `-updatePreview`; the `Updater` log lines; a short "What's New (M24, D70)" convention paragraph with the rules L2, L3, L7, L9.
  - `README.md`: one or two sentences under software updates.
  - Master plan: M24 → Done when the run reaches close-out; D70 is already there.
  - Done when: `gitleaks dir --config scripts/gitleaks.toml --redact --no-banner docs` finds nothing, and the three files read correctly.

- [x] **11. Final QA and security review** `[qa]` `[security]`
  - QA: the full suite; the script tests; every "Done when" above re-checked; the four preview states looked at in `-windowed` mode.
  - Security review of the whole diff (threshold: report medium and above; stop when the listed areas are covered): the feed text path (L3), the PIN gate on Update Now (L8), the scripts (step 9), the state file (read through `JSONConfigFile`; a hostile file can at worst hide or repeat a popup), logs (no note text).
  - gitleaks: `gitleaks git --config scripts/gitleaks.toml --log-opts="origin/master..m24-whats-new" --redact --no-banner .` and `gitleaks dir` over `scripts`, `MMTVLTests` and `docs`.
  - Done when: QA PASS with the suite's result line quoted, and no finding at medium or above left open.

- [ ] **12. Dev build on the mini; checks on the TV** `[human]` `[release]` (only with the user's yes at the start of the run, R2)
  - `release`: merge `origin/master` into the branch if needed, `scripts/release.sh --dev` (run in Terminal: the notary profile), commit the bump as "Build N (Dev)", `scripts/deploy-mm.sh --dev`. Receiver at −75 dB during TV tests; TV and receiver off when done; `scripts/deploy-mm.sh --switch prod` afterwards.
  - The user, on the TV with the Siri Remote:
    1. **After-update notes (real path):** Dev's first launch has no state file, so about 3 s after the home screen settles, "What's New in MMTVL <version>" appears with the notes. OK closes it. Press Home, wait: it doesn't return. Relaunch Dev (power menu): it doesn't return.
    2. **Update popup (preview):** `ssh mm 'pkill -TERM -x "MMTVL Dev"; sleep 2; open -a "MMTVL Dev" --args -whatsNewPreview update'`. The popup appears on the home screen only: open Live TV before it shows and it must not appear there; back home it appears after about 3 s. What's New → the notes → Back → the popup → Later.
    3. **Update Now and the PIN:** with a PIN set, Update Now shows the lock and asks for the PIN (the preview only logs the install). Cancel returns home.
    4. **Not under the thumb:** move around the tiles continuously for 10 s after a relaunch with the flag: the popup waits until about 3 s after the last press.
    5. **Look:** readable from the couch, on Glass Clear and on the plasma (no clipped text; the panel dims with the screen after 5 minutes).
    6. **Settings:** System → Software Update → What's New opens the same panel.
  - Log to read afterwards: `ssh mm "/usr/bin/log show --last 30m --predicate 'subsystem == \"dev.mmtvl.launcher\" AND category == \"Updater\"' --info"`.
  - **Optional (U1), only if the user asks:** a real feed run as in M15 step 14 (two production builds and a signed test feed, tag `v…-update-test`), to see a real `<description>` arrive. Recommended: skip; the release after the one that ships M24 shows it.
  - Done when: the user reports 1–6, or lists what to change.

- [x] **13. Close-out** `[release]` `[doc]`
  - PR from `m24-whats-new`, watch CI, squash-merge on the user's yes (R1); set the *Status* table and the master plan row; `git mv` this plan to `docs/plans/archive/` and fix its link.
  - Done when: `gh pr view` shows it merged and the master plan links the archived plan.

## Tests

Swift Testing, hosted in the app (`@testable import MMTVL`).

- **`MMTVLTests/WhatsNewCatalogTests`**: `bundledFileDecodes`; `bundledNotesCoverTheInstalledVersion` (an entry for `AppVersion.current.version`: this fails on purpose when a version bump forgets its notes); `everyBundledItemIsPlain` (1–6 items, each 1–140 characters and `isPlain`); `versionsAreUniqueNewestFirst`; `lookupByVersion`; `badFileIsEmptyCatalog`.
- **`MMTVLTests/ReleaseNotesFeedTests`**: `plainTextLinesBecomeItems`; `formatMustBePlainText` (nil, "html", "markdown" → nil; "Plain-Text" accepted); `blankLinesAndWhitespaceDropped`; `controlAndBidiCharactersRemoved` (U+202E, U+0007, U+200B); `longLineCutAt140`; `atMostSixItems`; `readsOnlyTheFirst2000Units`; `emptyOrNilIsNil`; `markdownAndHTMLStayLiteral` (a line "**x** <b>y</b>" is kept as those characters; the view test below shows it isn't styled).
- **`MMTVLTests/WhatsNewPolicyTests`**: `isNewer` cases ("1.10.0" vs "1.9.2", "1.5" vs "1.5.0", junk); `freshInstallMarksSeen`; `upgradeFromBeforeM24ShowsNotes` (no state, `hadSettings` true); `newerVersionShowsNotes`; `sameVersionNewBuildShowsNothing`; `rollbackShowsNothingAndKeepsState`; `noNotesForInstalledMarksSeen`; `promptsForAvailableAndReady`; `neverWhileDownloadingOrInstalling`; `oncePerUpdateKey` (same version, new build → prompts again); `promptsInEveryAutomaticMode`.
- **`MMTVLTests/UpdatePromptTests`**: rows per kind; no What's New row without notes and Later focused; What's New focused with notes; Up/Down clamp; Select → `choose`; Back → `.close` or `.back` for `.updateNotes`; titles and the "(Build N)" subtitle; `choose(index:)` and `focus(index:)`; other commands → `.none`.
- **`MMTVLTests/WhatsNewControllerTests`** (a temp directory for the state file): the launch decisions end to end; after-update notes before the update popup; each row of the answers table; viewing What's New for 1.6.0 on 1.5.0, then "launching" as 1.6.0 → nothing due; the state survives a new controller on the same file; a status that leaves `.available` calls `onChange`.
- **Router tests** (`AppRouterTests` or `UpdatePromptRouterTests`, with `updatePromptQuiet` and `updatePromptGrace` set to zero or driven by the test): presents on home when due; not on Settings, Live TV, YouTube or the PIN screen; not while inactive, with a menu open, a tile moving or leaving home; presents when the blocker clears; waits for the quiet time after a command; ignores presses within the grace period; Select on What's New → notes panel and an answer; Back there → the update panel; Later, Back and Home answer `later` (Home also lands on the start tile); a screen change closes with **no** answer; Update Now without a PIN calls `onInstallUpdate`; with a PIN → `.pin(.installUpdate)`, verified → `onInstallUpdate`, cancelled → home and no install; held Select repeats do nothing; Power and Power Menu still work over the panel; `isStillScreen` is true with a panel; `showWhatsNew` presents over Settings and OK returns to Settings; `withdrawUpdatePrompt` closes `.update` but not `.afterUpdate`.
- **`MMTVLTests/SettingsModelTests`**: the three tests named in step 8.
- **`MMTVLTests/SoftwareUpdaterTests`**: `notesTravelWithTheUpdate`.
- **Scripts:** `zsh scripts/test_make_appcast.sh`, `zsh scripts/test_release_checks.sh` (the new checks in step 9).

## Manual verification

On this Mac (Debug, `-windowed YES`): the four `-whatsNewPreview` states; `-updatePreview available` and `-updatePreview ready` end to end (step 7); the Settings row (step 8). On the TV: step 12's list.

## New settings, files, flags and log lines (for the docs step)

- File: `~/Library/Application Support/MMTVL/whats-new-state.json` (`seenVersion`, `promptedUpdate`); Dev's own in `MMTVL Dev/`; not in the Dev sync.
- Bundled: `whats-new.json`.
- Flag: `-whatsNewPreview update|updateNoNotes|notes|afterUpdate` (Debug and Dev builds).
- No new `settings.json` key, Keychain account or log category (lines go to `Updater`).
- Appcast: `<description sparkle:format="plain-text">`.

## Decisions needed from the user

Asked once at the start of the run.

| # | Question | Recommended |
|---|---|---|
| R1 | ~~Branch and PR: one branch `m24-whats-new` cut from `origin/master`, one commit per step, one PR at the end, squash-merged when CI is green and you say so?~~ | **Answered 2026-12-17:** cut from the current HEAD (`origin/master` + the plan commit), one PR at the end, **squash-merge as soon as CI is green** (no wait for the TV checks). After the merge, delete `m24-whats-new` (local and remote) and local `docs-1.5.0`. |
| R2 | ~~Step 12: a notarized **Dev build** on the mini for the TV checks?~~ | **Answered 2026-12-17: no Dev build.** The TV checks are done by the user after the run (a checklist in the final report). |
| R3 | ~~A production release after the merge?~~ | **Answered 2026-12-17: yes, release after the merge**, as **1.6.0**, and **publish right away** (push `master`, tag `v1.6.0`, GitHub release with the zip and `appcast.xml`; the mini updates through its own updater). If the notary profile isn't visible from a Claude Code shell, the user runs `scripts/release.sh` in Terminal. |
| R4 | ~~The wording of the 1.5.0 entry.~~ | **Answered 2026-12-17: the draft is approved.** The 1.6.0 entry, also approved: "A popup on the Home Screen now tells you when an update is available." / "What's New shows a short list of what changed, after an update and in Settings." |
| R5 | ~~Step 12's optional real test-feed run?~~ | **Answered 2026-12-17: skip.** |
| R6 | ~~Run step 9 in a worktree beside steps 2–8?~~ | **Answered 2026-12-17: yes.** |

## Risks & fallbacks

| Risk | Signal | Fallback |
|---|---|---|
| The popup interrupts a press on the home screen | Step 12 check 4; the user reports stray Selects opening What's New | Raise `updatePromptQuiet`; present only when the home screen is entered |
| Feed lines arrive joined (U1) | The first real update shows one long note | Split also on ". " as a fallback in `fromFeed`, or emit one `&#10;` per line |
| A version bump without notes | `bundledNotesCoverTheInstalledVersion` fails; `release.sh` refuses before the bump | Add the entry in the Version commit |
| An after-update popup on every Dev deploy annoys | It shows once per marketing version, not per build (L5) | Nothing needed; delete the state file to see it again |
| Six two-line notes don't fit the panel | Step 5's longest-case screenshot | Lower `maxItems` to 5 or widen the panel; keep the scripts and tests in step |
| `AvailableUpdate.notes` changes equality somewhere in the updater | An updater test fails or the status flickers in Settings | Compare updates by `version` and `build` where the updater dedupes |

## Pending approvals

| # | Date | Step | What was chosen | Needs |
|---|---|---|---|---|
| P1 | 2026-12-17 | 1 | `ReleaseNotes.fromFeed` also treats U+2028 and U+2029 as line breaks (L3 names only `\n`, `\r\n`, `\r`). They aren't Cc or Cf, so they would have stayed inside a line and broken it on screen, past the 6-line cap. Alternatives: remove them like Cf; leave L3 as written. Overriding is a one-line change and one test. | **Approved** 2026-12-17 |
| P2 | 2026-12-17 | 2 | Two hardening changes from the security review's lows, beyond the plan: (a) `SparkleBridge` answers `updater(_:shouldDownloadReleaseNotesForUpdate:)` with false, so Sparkle never downloads a `releaseNotesLink` (before, it would download one and throw it away); (b) `ReleaseNotes.maxItemScalars = 560`: a feed line is also cut to 560 Unicode scalars on a character boundary, so a flood of combining marks can't ride in one "character". Alternative: leave both as lows. Overriding removes one delegate method or one constant and its test. | **Approved** 2026-12-17 |
| P3 | 2026-12-17 | 9 | The scripts are stricter than the plan's *The feed*, from QA's and the security review's minors: `whats-new.json` must be real UTF-8 JSON (checked with `python3 -I`; a binary or XML plist passed the pre-bump check before), at most 64 KB, with no version listed twice anywhere, and no item that is blank, starts or ends with a space, or holds a NUL. Read with `plutil -extract … raw -expect …` instead of `plutil -convert xml1` + PlistBuddy (which lost a trailing line break). The rule lives once, in `release-checks.zsh`, which `make-appcast.sh` sources. The scripts are now stricter than Swift's `ReleaseNotes.isPlain` on spaces at an item's ends. Alternative: the plan's rules only. | **Approved** 2026-12-17 |
| P4 | 2026-12-17 | 5 | The designer's choices beyond the plan: two panel widths (the update popup without notes is `liveMenuWidth`, 720, like the power menu; panels with notes are `updatePromptWidth`, **1040**, not "about 960", so a 140-character note wraps to two lines, not three); extra Theme tokens (`updatePromptNoteLineSpacing`, `updatePromptBulletWidth`, `updatePromptSectionSpacing`, `updatePromptSubtitleFont`); three extra Debug/Dev screenshot flags (`-whatsNewPreviewNotes longest\|shortest`, `-whatsNewPreviewPIN YES`, `-whatsNewPreviewGlass <style>`, none saved). Alternative: one width of 960. | **Approved** 2026-12-17 |
| P5 | 2026-12-17 | 6 | Router behavior the plan didn't spell out: (a) on the panel **Menu acts like Back** (the plan said both that and "does nothing"); (b) `goHome()` closes the panel **unanswered** (the kiosk guard, a power-off and the global Home call it while the screen is already home, where the screen's `didSet` never fires); (c) the grace period starts only when a panel first appears, not when What's New opens the notes or Back returns; (d) `showWhatsNew` presents only on Settings or home with no menu or panel open (security low). Alternatives: Menu ignored on the panel; restart the grace period on each panel change. | **Approved** 2026-12-17 |
| P6 | 2026-12-17 | 7 | Beyond the plan's *AppDelegate*: (a) Update Now installs only while an update is still on offer (`WhatsNewController.offers(status)`); if it went away while the PIN screen was up, nothing is installed (plain `updater.install()` would have started a fresh check that installs whatever it finds) and a line is logged; (b) `AppRouter.onInstallUpdate` returns a Bool and the "Updating MMTVL. It will restart." toast shows only when an install started; (c) the controller reads the state file in `start()`, not `init`, so a preview never writes it; `onChange` fires only when what is due or offered changes. Alternatives: the plan's unguarded `updater?.install()`; a "The update is no longer available" toast. | **Approved** 2026-12-17 |

## Deviations & questions

Executors append here when the plan is wrong or ambiguous: the date, the step, what happened, and what they need. Do not silently diverge.

- **2026-12-17, step 1:** the implementer asked what to do with U+2028/U+2029 in feed text (not covered by L3). Taken: line breaks (P1). Also added beyond the plan: `WhatsNewCatalog.empty` and `decoded(from:)` (so a bad file can be tested without a bundle), and the tests `plainCharacterClass`, `versionIsKept`, `unicodeLineAndParagraphSeparatorsSplitLines`. QA PASS, no findings; full suite: "Test run with 2357 tests in 204 suites passed".
- **2026-12-17, step 2:** QA PASS twice (before and after the fix round), no findings; full suite: "Test run with 2360 tests in 204 suites passed". Security review: nothing at medium or above. Lows: (1) Sparkle would still download a linked notes file: fixed (P2a); (2) combining-mark flood past the 140-character cap: fixed (P2b); (3) forward-looking, open: the feed's version string (`displayVersionString`) is unfiltered and will be drawn in the panel's title ("What's New in MMTVL <version>"); it is signed feed text already shown under the clock. Passed to steps 4 and 5 to draw it with `Text(verbatim:)`; a filter is left for the user to decide. Cosmetic: invisible non-whitespace characters (U+3164, U+2800) can make a blank-looking item; private-use characters are kept.
- **2026-12-17, step 9:** the agent's worktree was cut from `origin/master` (without step 1) and was removed by the harness while the agent waited; it built the step in the main tree, touching only `scripts/`, while step 2's Swift changes were uncommitted there. No file overlapped; each step is committed by path.
- **2026-12-17, step 3:** QA PASS; full suite: "Test run with 2375 tests in 205 suites passed". One minor, left for the user: `isNewer` reads a component too large for `Int`, or with a sign ("1.-1"), through `Int($0) ?? 0`, so an oversized one is 0 and a signed one is taken as written; real versions never look like this and nothing crashes.
- **2026-12-17, step 4:** QA PASS, no findings; full suite: "Test run with 2388 tests in 206 suites passed". Choices within the plan: the hint line is in the view (as `PowerMenuView`); only `.update` has a subtitle; `.updateNotes` starts on Later. **Ambiguity:** *Types* says Back and Menu both give `.back`/`.close`, while step 6's pitfalls say "the Menu command does nothing while the panel is open". Read as: Menu acts like Back on the panel (Types, and *The router* lists Menu with Select and Back for repeats), and never opens the tile menu under it. Step 6 is briefed that way.
- **2026-12-17, step 9:** QA PASS twice; script suites: "variant: 143 checks passed", "release-checks: 132 checks passed", "make-appcast: 113 checks passed"; a feed from the real `whats-new.json` passes `xmllint --noout`. Security review: nothing at medium or above; its low (a binary plist with a NUL passed the pre-bump check) and QA's minors (blank items, duplicate versions, a huge file, paths starting with `-`) are fixed (P3). Left: a JSON `\u0000` escape is refused with the message "has no releases array" (plutil refuses first; wording only). Not verified: the signed path (`sign_update` with the real key), which only a real `release.sh` run exercises.
- **2026-12-17, step 5:** QA PASS (Debug and Staging build; full suite: "Test run with 2388 tests in 206 suites passed"; the four preview states launched and logged; no state or settings written). Off-screen renders (Glass Solid only) show six two-line notes fitting the 1080 canvas (panel y 100–980), so `maxItems` stays 6. **Not verified:** Glass Clear (`ImageRenderer` drops `.glassEffect`, and this shell has no Screen Recording permission), Reduce Transparency live, and the look on the TV: for the user. Minor, left: the home tiles show faintly through the Solid panel's lower part (the existing `solidPanelFill`, as in the tile menu); the title has `lineLimit(1)`. `AppRouter.swift` holds a temporary hook (state, `showWhatsNewPreviewIfAsked()` from `init`, an overlay without input) that steps 6 and 7 replace.
- **2026-12-17, step 6:** QA PASS; after the fix round the orchestrator ran the full suite: "Test run with 2419 tests in 207 suites passed" (31 router tests). Security review: nothing at medium or above; with a PIN set, every path to `onInstallUpdate` goes through `requestPIN(.installUpdate)` with the shared, escalating lockout, and `hasPIN` is read live when Update Now is chosen. Fixed from the lows: the `showWhatsNew` screen guard; tests for a PIN set or removed while the panel is open and for Home within the grace period. **Open lows for the user:** (L-a, existing behavior) `PINFlow` verifies any code when the stored PIN reads as nil, and `hasPIN` and `requestPIN` read the Keychain separately, so a transient Keychain failure between the two would accept any code, now for Update Now too; (L-e) a device that sends a command at least every 3 s keeps the popup from showing, and Back answers it as Later (Settings → Software Update still offers the install). Passed to step 7: the `.updateNow` answer arrives before the PIN, so the controller must never install on an answer, only `onInstallUpdate` does; `install()` after the PIN must do nothing when no update is on offer any more; the preview must never overwrite the real hooks. Minor, left: a click on a row has no dim guard of its own (the dim overlay takes clicks; same as the tile menu); the mouse wheel moves home focus under the panel (same as the other menus). Not exercised by hand: key presses in the running app (`osascript` isn't allowed to send keystrokes here).
- **2026-12-17, step 7:** QA PASS; full suite: "Test run with 2445 tests in 208 suites passed"; Debug, Staging and (signing off) Release build. Launches on this Mac, read from the `Updater` log and the state file: no state → "What's New: 1.5.0 shown (after the update)" about 3.1 s after it became due, before any update popup; `seenVersion` 1.5.0 → "Update popup: 1.5.0 build 60 shown" about 3.1 s after the update was found; `promptedUpdate` "1.5.0+60" → no popup in 12 s; `-whatsNewPreview update` → shown, no state file written. The user's `whats-new-state.json` (absent before) was removed again. **Not exercised (no key presses possible here), for the user:** What's New shows the notes, Back, Later writes `promptedUpdate`, OK writes `seenVersion`, Update Now with and without a PIN. Minors, left: `(.afterUpdate, .ok)` sets `seenVersion` without the `isNewer` guard (as the plan's table; it can't go backwards today); a failed save logs on every attempt, not once per run.
- **2026-12-17, step 8:** QA PASS, no findings; full suite: "Test run with 2448 tests in 208 suites passed"; Debug and Staging build. Following the plan's row order, the Software Update page now opens focused on **What's New** (the first action row) and no longer on Check Now / Install; noted for the user (alternative: the row after the status and install rows). **Not verified:** the row on screen and Select opening the panel over Settings (no screenshot or key presses possible here).
- **2026-12-17, step 10:** `CLAUDE.md` (the What's New paragraph, `whats-new-state.json`, the feed description and the notes check in the release text, the release checklist line, `-whatsNewPreview`, the log lines) and `README.md` (Updates). `gitleaks dir … docs`: no leaks found.
- **2026-12-17, step 11:** Final QA PASS over `origin/master...HEAD`: Debug and Staging build; "Test run with 2448 tests in 208 suites passed"; the four `-whatsNewPreview` states each logged "shown" 3.1 s after the home screen and wrote no state; gitleaks (the branch's commits; `scripts`, `MMTVLTests`, `docs`): no leaks found; `project.pbxproj` and `Package.resolved` untouched; no test weakened. Security review of the range: nothing at medium or above. Its low L-1 (a repeated JSON key: `plutil` takes the last, `JSONDecoder` the first, so the feed could differ from the bundled notes) is fixed in f1e9063; the orchestrator re-ran the script suites: "variant: 143 checks passed", "release-checks: 149 checks passed", "make-appcast: 119 checks passed". **Open lows for the user:** (L-2) Update Now checks that *an* update is on offer, not the same version and build the popup named, and in Automatic Updates Off `install()` runs a fresh check and installs what that finds (always signed and newer); (L-3) mouse clicks don't restart the 3 s quiet wait, only commands do; (L-4, Dev only) `defaults write dev.mmtvl.launcher.dev whatsNewPreview …` persists and keeps the preview on in Dev until deleted. Minor: the notes panel opened from the popup logs the same "Update popup: … shown" line. **Not verified by anyone:** the panels on a real screen (screen capture isn't available to this shell), Glass Clear, key presses, the signed feed path, U1.
- **2026-12-17, step 13:** PR #27 opened and squash-merged (9157b54). **The repository has no CI** (no `.github/`, no checks on the PR), so "merge on green" had nothing to wait for; the evidence is this run's local suite, script tests, QA and security reviews. gitleaks on the branch's 21 commits before the push: no leaks found.
- **2026-12-17, step 14:** the release agent's path guard lets it edit only version fields, so the approved `whats-new.json` entry was added by an implementer; with 1.6.0: "release-checks: 149 checks passed", "make-appcast: 119 checks passed", `check_whats_new … 1.6.0` → "2 notes for 1.6.0", "Test run with 2448 tests in 208 suites passed". `scripts/release.sh` could not be run in this session: it requires `HEAD` on a branch named `master` (line 103), `master` is checked out in the main checkout, and this session is fenced to its own worktree. The notary profile `mmtvl-notary` **is** visible from a Claude Code shell (checked with `notarytool history`).
- **2026-12-17, step 14, released:** the user ran `scripts/release.sh` in the main checkout (notarization Accepted). This session couldn't commit there, so "Build 62" (3c7d478) was made in its worktree with the identical bump (the two `project.pbxproj` files compared equal) and pushed to `master` as a fast-forward. Read back: `stapler validate` and `spctl` (Notarized Developer ID) on the unzipped app; `sign_update --verify` and `xmllint` on the appcast, whose description is exactly the two approved 1.6.0 lines, no `releaseNotesLink`; gitleaks: no leaks; `v1.6.0` → 3c7d478; the release is published and Latest with the zip (43,226,681 bytes, SHA-256 `21ca100937a86c0eacc8306588658cc3681a23e2ec626e581c8fab55ab699ec5`, equal to the downloaded asset's) and `appcast.xml`; the live feed says 62 / 1.6.0. Not verified: the update installing on a Mac.
