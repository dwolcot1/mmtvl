# M16 — Calls (FaceTime, Google Meet, Google Chat video)

| | |
|---|---|
| Status | In progress |
| Depends on | M3 (YouTube web view), M5 (phone remote), M7b (Reflector monitor, toast window), M7c (foreground ladder, kiosk lock), M7h (Siri Remote, power menu), M7m (still screens) |
| Master plan decisions used | D2, D5, D20, D21, D24, D29, D35, D36, D43, D51, D53; new D59, D60 |
| Planned | 2026-11-29 |

## Next session starts here

- Branch `m16-calls`, worktree `.claude/worktrees/m16-calls`. **Phase 0 in progress** (paused by the user,
  2026-11-29 night): steps 1–3 **done**; step 4 **blocked on the dev Mac's FaceTime**; steps 5–6 not started.
  Results are under *Deviations & questions*: read the "step 3 done" entry and the step 4 entries first.
- **Blocker (not MMTVL's):** FaceTime on the dev Mac asks to sign in at every launch and can't place calls.
  Cause in the log (entry dated 2026-11-29, "FaceTime registration"): the identity service can't use its
  registration key in the keychain. The user couldn't restart that night. To try, in order: restart the Mac
  (then `ssh-add --apple-load-keychain`), sign in to FaceTime; else sign out of FaceTime and Messages, restart,
  sign in. Check before any test call:
  `/usr/bin/log show --last 5m --predicate 'process == "identityservicesd"' | grep -c 'csr: failed'` should be 0,
  and a call placed by hand in FaceTime on the Mac should ring.
- **Step 4, still to do** once FaceTime works (spike: `open build/Build/Products/Debug/MMTVL.app --args
  -windowed YES -callsSpike facetime -callsSpikeCommandDir <dir> -callsSpikeDumpDir <dir>`; both folders the
  user's own with mode 0700; step syntax in the header of `Calls/Spike/CallsSpikeFaceTime.swift`; **ask the user
  before every call**, it rings a person with the camera live; the handle is never written in the repo or log):
  1. `open` with the handle (`facetime://`, then `"form":"plain"`): does a call start, is there a confirm
     prompt and who owns it;
  2. the scripted route that already works up to the call button: `press` `NewFaceTimeCall` → `setvalue`
     `"role":"AXTextField"`, `"method":"keys","return":true` → wait for `video.fill` to be enabled → `press` it;
  3. `windows` (all) and `axdump` while ringing, connected and after; identifiers for End, Mute, camera;
     `fullscreen` (and `"off":true` afterwards); End by `press`.
- Then step 5 (FaceTime incoming, same spike: `windows` with `all`, `axdump` of the alert's owner; add the
  owner to `textAllowList` when found) and step 6 (decide per service, revise phases 1–5). Step 6 can already
  use: Google outgoing by Meet calling and Chat, incoming **Chat only**, picture previews, MMTVL's own ring
  sound, the capture rule for Chat's embedded frame.
- **Dev Mac state to undo when phase 0 ends:** `homeLivePreview` is `false` in `settings.json` (was `true`);
  FaceTime was signed in on the dev Mac for the spike (the user may sign out); Meet's "Desktop notifications"
  switch was turned on for the test account (Meet → Settings → Calls → General); scratch folders hold names
  and addresses, delete them: the two Claude Code session scratchpads used for the spikes, under the system
  temp folder's `claude-<uid>/` (the one with `place-cmds` and `place-dumps`, steps 1–3: `chmod 700` those
  before reusing; and the one with `ft-cmds`, `ft-dumps` and `ft-handle.txt`, the test handle, step 4).
  A reboot may clear them, then nothing is left to delete.
- **Small open items from step 3:** a Chat ring after the display has slept for hours; `Decline` by script; a
  ring while a call is connected (L13).
- **Separate, after phase 0:** plan the mpv CoreAudio hot-plug crash fix off `master` (entry dated 2026-11-29).
- The MM takes notarized `scripts/release.sh` builds only, so every check before phase 6 is on the dev Mac in
  `-windowed YES`.

## Goal

One **Calls** tile on the home screen. It opens a couch-distance grid of people (favorites, then recents); Select
on a person starts a video call on whichever service reaches them (FaceTime, Google Meet, or a Google Chat video
call), full screen, with no tabs or windows to manage. An incoming call on any of the three shows a **banner over
whatever is on the TV** (Live TV, YouTube, Plex, any other app) with a preview of who is calling and **Answer**,
**Decline** and **Preview**; Preview grows it into a large card with its own Answer and Decline. In a call the
remote mutes, turns the camera off and hangs up; Home ends the call. Video calls only: no text chat.

## Out of scope

- Text chat, message history, Chat spaces, the Google Chat REST API.
- Syncing Google or Apple contacts (user, 2026-11-29: a hand-picked list plus recents).
- Scheduling meetings, screen sharing from the TV, recording, captions settings.
- Other services (Teams, Zoom, WhatsApp); `Launcher/CallingApps.swift` keeps treating their web apps as today.
- Removing the user's existing FaceTime and Brave web app tiles (they keep working; the user hides them when
  Calls replaces them).
- Auto-answer. Answering sends the TV's camera and microphone, so it is always a press.

## Research & findings

### What the user reported (2026-11-29)
- FaceTime (the app) and the Brave web apps for Meet and Chat work but are cumbersome: several tabs, and video
  that has to be forced full screen.
- Call alerts don't show over what's playing in a way the remote can pick, and starting a call isn't
  remote-friendly.
- A Gemini conversation proposed: a SwiftUI contact grid; Meet and Chat in one `WKWebView` with injected CSS/JS
  (Chat video calls are Meet calls underneath); FaceTime through `facetime://` plus AppleScript / System Events to
  press Call and set `AXFullScreen`; Remote Buddy for in-call keys. **None of its claims about Google's pages or
  FaceTime's prompts were checked**; they are the spikes' questions below.
- Master plan Q18 (alerts inside apps answerable with the remote?) was closed 2026-10-14 without results
  (`archive/M7c-punchlist.md:455` was never ticked).

### What differs from Gemini's suggestion, and why
- **No AppleScript or System Events.** MMTVL's only Apple Events use is loginwindow
  (`AVControl/PowerController.swift`); System Events would add an Automation prompt per target. MMTVL already
  holds Accessibility and has AX helpers (below).
- **No Remote Buddy** (retired in M7h, D43). The Siri Remote and phone already route through `ExternalRouter`.
- **No Chat API** (text is out of scope).

### Code that exists (lines on `master` at `f8995ae`)
- **Web view host to copy:** `YouTube/YouTubeController.swift:64` `makeWebViewIfNeeded()`: one persistent
  `WKWebView`, user scripts at document start, a `"mmtvl"` script message handler, a separate delegate object held
  weakly. It uses `WKWebsiteDataStore.default()`, and `clearData()` (`:141`) wipes that whole store, so Calls must
  use **its own** store or Clear YouTube Data signs Calls out. Popups return `nil` (`:287`). Web content process
  death reloads the page, which would drop a call.
- **Allow-list and message gate:** `YouTube/YouTubeConfig.swift:11` (`allowedDomains`), `:29`
  `allowsNavigation(to:isMainFrame:)`, `:39` `acceptsMessage(isMainFrame:scheme:host:)`.
- **Keeping a hidden page alive:** `YouTube/YouTubeKeyMap.swift:35` `alwaysVisibleScript` (`document.hidden` and
  `visibilityState` always visible).
- **Native ↔ page pattern with a pure parser:** `YouTube/YouTubeDIAL.swift` (shim at document start,
  `callAsyncJavaScript` with a 3 s timeout, `response(fromJavaScript:)`), tested without a web view in
  `MMTVLTests/YouTubeDIALTests.swift`, `YouTubeMessageTests.swift`.
- **Camera and microphone: nothing exists.** No `requestMediaCapturePermissionFor`, no
  `NSCameraUsageDescription` / `NSMicrophoneUsageDescription` (`MMTVL.xcodeproj/project.pbxproj:281-284` has
  Apple Events, Desktop, Downloads, Local Network only), no camera or audio-input entitlement. The release check
  is an exact allow-list: `scripts/release-checks.zsh:6`
  `app_entitlements=("com.apple.security.automation.apple-events=True")`.
- **Built-in tile and screen:** `Launcher/LaunchItem.swift:20` `InternalDestination { youtube, iptv, settings }`,
  defaults at `:77`; `Launcher/AppRouter.swift:15` `enum Screen`, with exhaustive switches at `:447` (leaving a
  screen), `:593` `isStillScreen`, `:690` `stillScreenName`, `:873` `handle`, `:1001`, `:1318` `goHome()`, `:1532`
  `activate`, `:1586`, `:1670` `screenBody`, `:1784`; `Launcher/ScreenVideoLayout.swift`; art in
  `Launcher/TileArt.swift:73` with colors in `DesignSystem/Theme.swift:88-89`. Existing users get a new built-in
  through Settings → Home Screen → Add Tile (`LaunchItem+Editing.swift`, `missingDefaults`). An **older** build
  reading a `launch-items.json` with the new kind moves it to `.bak` (`App/JSONConfigFile.swift`): matters for
  `deploy-mm.sh --rollback`.
- **Settings page:** `Settings/SettingsTypes.swift:3` `SettingsPage` (`:21` `case youtube, …`), actions at
  `:358-359`; `Settings/SettingsModel+Pages.swift:12` `sections(for:)`, `:71` `title(for:)`, `:168`
  `rootSections`, `:240` `youtubeSections`; closures in `Settings/SettingsEnvironment.swift:39-41`.
- **A window over other apps' full screen:** only `DesignSystem/OverlayToast.swift:77` `makePanel()`:
  `[.borderless, .nonactivatingPanel]`, level `.statusBar`, `[.canJoinAllSpaces, .fullScreenAuxiliary,
  .stationary, .ignoresCycle]`, shown with `orderFrontRegardless()`. It ignores the mouse and can't be key. The
  kiosk window is `.normal` level, below other apps' full-screen Spaces, which is why the power menu activates
  MMTVL instead (`Launcher/PowerMenuPresenter.swift:64`, returning with `systemReturn(to:)` `:148`).
- **Input from any app:** `Input/ExternalRouter.swift:36` `route(_:isRepeat:)` (Siri Remote and phone; MMTVL in
  front → the command, Home → Home, else a synthetic key for the front app); `Input/InputRouter.swift:86`
  `dispatch(_:isGlobal:isRepeat:)`; `App/AppDelegate.swift:723` `makeExternalRouter`, `:1226` `handleGlobal`.
  **Nothing lets an overlay take commands while another app is in front**; `captureHandler`
  (`InputRouter.swift:22`) takes raw triggers and only while MMTVL is active. The event tap consumes global
  bindings only (`Input/GlobalEventTap.swift`).
- **Taking the TV from anywhere:** `App/AppDelegate.swift:962` `castToTV(query:)`
  (`endMirroringIfNeeded(); launcher.homePressed(); router?.castYouTube(query:); windowController?.show(reason:)`)
  and `:1236` `goHomeFromAnywhere(reason:)`. `AppRouter.goHome()` pauses YouTube and drops Live TV to its muted
  preview; nothing pauses an **external** app (Plex keeps playing behind).
- **Watching another app's windows:** `Cast/MirroringDetector.swift:13` `WindowSnapshot.onScreen(pid:)`
  (`CGWindowListCopyWindowInfo`, no Screen Recording), `:50` the pure `update(windows:screen:)`;
  `Cast/ReflectorMonitor.swift:172` `poll()` (1 s timer while the app runs), `:87` `endMirroring()` (AX close
  button, else ⌘W to the pid), `:193` `showsHomeAfterSession(…isPowerMenuOpen:)`.
- **Accessibility:** `Launcher/WindowFullScreener.swift:12` `makeFullScreen(pid:timeout:)`, `:33`
  `makeFullScreen(window:timeout:)`, `:45` `findWindow(pid:titlePrefix:)`, `:75`
  `closeWindows(pid:minimumSize:)`; `Launcher/BrowserToolbar.swift:19` `ensureShown(pid:)` (menu bar walk, 500 ms
  retries for 5 s); `Input/AccessibilityPermission.swift` `isTrusted`. **No generic search of a window's AX tree
  and no AX observers**; everything polls.
- **Kiosk guard:** `App/KioskLock.swift:50` `alwaysAllowed` (Reflector), `:72` `opened(bundleIDs:)` (allowed
  until the next Home), `:83` `allows(bundleID:isSelf:)`; the same rule gates remote keys and pointer in the front
  app.
- **Sleep:** `IPTV/Player/SleepAssertion.swift:14` (`PreventUserIdleDisplaySleep` by default), `:23` `hold(_:)`.
- **Phone text:** accepted only on YouTube and Live TV (`App/AppDelegate.swift:900` `launcherAcceptsText`).
- **Already there for calls:** `Launcher/CallingApps.swift` (web apps never reloaded), FaceTime and Meet tile
  colors in `Launcher/AppArtCatalog.swift`.

### Unverified (each is a spike step; none is settled by reading documentation)
- **U1 Google sign-in in a `WKWebView`.** Google refuses some embedded web views ("This browser or app may not be
  secure"). Check: step 1, with a Safari user agent on a `WKWebView` with its own data store.
- **U2 Meet media in a `WKWebView`.** `getUserMedia` needs the usage descriptions, the entitlements and the
  `WKUIDelegate` capture callback; whether Meet then gives full video (layouts, 1080p, echo cancellation) is
  step 1.
- **U3 Placing a call.** No documented URL rings a person through Meet's 1:1 calling (the page the user's web app
  opens is `meet.google.com/home?calling=1`, `archive/M7-launcher-polish.md:45-47`) or starts a Chat DM video
  call. Whether a URL, or a click found by `aria-label`, does it, and whether the other side **rings**: step 2.
- **U4 Incoming Google calls.** Whether an open Meet page and an open Chat page ring, how (`Notification`, a
  dialog in the DOM, a service worker), whether the ringing page shows the **caller's video before answering**,
  and whether a web view that isn't on screen stays connected for hours: step 3.
- **U5 FaceTime outgoing on macOS 27.** Whether `facetime://<handle>` asks to confirm, what the call window's AX
  tree offers (identifiers rather than localized titles), whether full screen sticks, how to end: step 4.
- **U6 FaceTime incoming.** Which process draws the alert, its AX buttons, whether it shows while MMTVL's kiosk
  window is in front, whether there is any caller video before answering: step 5.
- **U7 The mini's camera and microphone**, and echo through the receiver's speakers: step 16 (TV).

## Design

### New and changed files
- `MMTVL/Calls/` (new):
  - `CallsStore.swift`: `calls.json` (people, recents) and `call-pictures/`.
  - `CallModels.swift`: `nonisolated` `CallService { facetime, meet, chat }`, `CallMethod`, `Person`,
    `RecentCall`, `CallSession`.
  - `CallEngine.swift`: the protocol both engines implement, and `CallPreviewSource`.
  - `CallsCoordinator.swift`: the one current call, incoming rings, recents, takeover and hand-back.
  - `CallsWebController.swift`, `CallsWebConfig.swift`, `GooglePageScripts.swift`, `GoogleCallEngine.swift`.
  - `FaceTimeEngine.swift`, `FaceTimeMonitor.swift`, `AXTree.swift`.
  - `CallBanner.swift` (pure model), `CallBannerPanel.swift`, `CallBannerView.swift`.
  - `CallsView.swift` (people grid), `CallControlsView.swift` (in-call bar), `CallsScreenModel.swift`.
- Changed: `Launcher/LaunchItem.swift`, `AppRouter.swift`, `TileArt.swift`, `ScreenVideoLayout.swift`,
  `DesignSystem/Theme.swift`, `Input/ExternalRouter.swift`, `InputRouter.swift`, `GlobalEventTap.swift`,
  `App/AppDelegate.swift`, `App/KioskLock.swift` (only if step 6 says FaceTime is always allowed),
  `Settings/SettingsTypes.swift`, `SettingsModel+Pages.swift`, `SettingsEnvironment.swift`, `App/AppSettings.swift`,
  `MMTVL.xcodeproj/project.pbxproj` (build settings only), `scripts/release-checks.zsh`.

### Key types (sketches)
```swift
nonisolated enum CallService: String, Codable, Sendable { case facetime, meet, chat }
nonisolated struct CallMethod: Codable, Hashable, Sendable { var service: CallService; var address: String }
nonisolated struct Person: Codable, Identifiable, Hashable, Sendable {
    var id: String; var name: String; var methods: [CallMethod]   // tried in order
}
nonisolated struct CallSession: Equatable, Sendable {
    enum State { case ringingOut, ringingIn, connected, ended(Reason) }
    var service: CallService; var personID: String?; var displayName: String; var state: State
    var isMuted = false; var isCameraOff = false
}
protocol CallEngine: AnyObject {
    var service: CallService { get }
    var onEvent: ((CallEngineEvent) -> Void)? { get set }     // ringing(caller), connected, ended, failed
    func place(_ method: CallMethod) async throws
    func answer() async throws
    func decline() async
    func end() async
    func setMuted(_ on: Bool) async
    func setCameraOff(_ on: Bool) async
    var preview: CallPreviewSource { get }                    // .picture, or .liveView(NSView, CGRect)
}
```

### Local decisions
- **L1, people come from `calls.json`.** `people` (favorites, in order) and `recents` (last 20 calls MMTVL
  placed or answered, most recent first). Pictures in `call-pictures/<id>.png|jpg|heic`, the `tile-art/` pattern.
  *Why:* user choice (2026-11-29); no contacts permission.
- **L2, never log who.** Names, numbers, addresses, DM ids and meeting codes never reach the log; only the
  service, the state and counts (category `Calls`). *Why:* the repo's rule for tokens and URLs, applied to
  people.
- **L3, Google runs in MMTVL's own web view** with its own `WKWebsiteDataStore(forIdentifier:)` (a fixed UUID
  constant), a Safari user agent, and an allow-list of Google hosts (D59). *Why:* user choice (2026-11-29); one
  surface MMTVL sizes, scripts and hides. **Fallback if step 1 fails:** keep Brave's web apps and drive them
  through Accessibility; then phase 3 is replanned.
- **L4, capture permission is granted in code only to the allow-listed https main-frame origin**, and only while
  a call is being placed, answered or connected; anything else is denied. *Why:* the listener pages stay loaded
  all day and must not be able to open the camera.
- **L5, page automation lives in one file** (`GooglePageScripts.swift`): pure strings and parsers, selectors by
  `aria-label` / role, each action returning `ok` / `notFound`. On `notFound` the call screen shows Google's page
  as it is with a toast ("Use the phone trackpad"), never a blind click. *Why:* Google changes its pages.
- **L6, incoming Google calls need listener pages**: one hidden web view per service that the user turned on
  (Settings → Calls → Ring on This TV), sharing the store, kept in the window hierarchy. A ring report from the
  page becomes `CallsCoordinator.incoming`. *Why:* user choice (all three ring); there is no push to a native app.
- **L7, FaceTime is driven by Accessibility**, allowed in front through `kioskGuard.opened(bundleIDs:)` for the
  call, so Home revokes it. *Why:* no API; `alwaysAllowed` would let it stay in front after a call.
- **L8, the banner is its own panel**, the toast's recipe plus input through an **overlay capture** (D60), so it
  shows over other apps without bringing MMTVL forward and what's playing keeps playing until Answer.
- **L9, banner behaviour** (user, 2026-11-29: "should be able to answer, decline, or preview it larger that
  includes it's own answer or decline options"): a banner with the preview, the name, the service, and Answer /
  Decline / Preview. Preview grows the panel into a centred card over a dim. Back on the card → banner; Back on
  the banner hides it (the call keeps ringing elsewhere); Home declines. It leaves when the ring stops.
- **L10, the preview is the caller's live video only when the service shows it before answering** (U4, U6);
  otherwise the person's picture, else initials. For Google that is the listener web view itself hosted in the
  panel and clipped to the video element's rectangle. For FaceTime it would take Screen Recording permission
  (ScreenCaptureKit on its window): built only if step 5 finds caller video and the user accepts the permission.
- **L11, Answer takes the TV like a cast**: end mirroring, `goHome()` (YouTube pauses, Live TV drops to its
  preview), then the call. For an external app in front, MMTVL sends it nothing (Play/Pause toggles, and MMTVL
  can't know the state); it is hidden behind the call and still there afterwards. *Open:* Q38.
- **L12, in a call:** Select or Back shows a control bar (Mute, Camera, Hang Up) that fades after 5 s (plasma,
  D51); Play/Pause mutes; **Home ends the call** and goes home, as it ends mirroring. A display-sleep assertion
  holds. The call screen is never a still screen; the Calls grid is.
- **L13, one call at a time.** A second ring while connected shows the banner with Decline and "End & Answer".
- **L14, ringing on the TV has its own sound** only if the service's page or app doesn't already ring through
  the Mac's output (decided from steps 3 and 5).

## Implementation steps

### Phase 0 — spikes on the dev Mac

Throwaway Debug-only code under `MMTVL/Calls/Spike/` behind `-callsSpike <name>`, in `-windowed YES`, deleted in
step 7. Each step writes what it saw under *Deviations & questions* (never an address, name or code). The user is
needed for sign-in and to ring from a second device.

- [x] **1. Spike: Google sign-in and a Meet link call** `[implementer]` `[human]` `[security]`
  - Files: `MMTVL/Calls/Spike/*`, `project.pbxproj` (the two usage descriptions,
    `ENABLE_RESOURCE_ACCESS_CAMERA`, `ENABLE_RESOURCE_ACCESS_AUDIO_INPUT`).
  - A `WKWebView` with its own data store, a Safari user agent, the capture callback granting
    `meet.google.com`. The user signs in, joins a Meet link with a second device in it.
  - Record: does sign-in complete (2-step too) and survive a relaunch; video both ways; resolution; echo with
    speakers; what `codesign -d --entitlements -` shows; which TCC prompts appear.
  - Done when: U1 and U2 are answered with what was seen.
- [x] **2. Spike: placing Google calls** `[implementer]` `[human]`
  - Meet 1:1 calling from `meet.google.com/home?calling=1`, and a video call from a Chat DM
    (`chat.google.com/dm/<id>` and the `mail.google.com/chat` form). Try URL parameters first, then the fewest
    clicks, logging each candidate control's role and `aria-label` (not its text content).
  - Record: per route, the steps that worked, whether the far side rang, and how the page shows ringing,
    connected and ended.
  - Done when: U3 is answered for both services.
- [x] **3. Spike: incoming Google calls** `[implementer]` `[human]`
  - Listener pages for Meet and Chat, off screen but in the window. Ring from the second device: at once, after
    30 minutes, after 3 hours, after display sleep.
  - Record: how the ring surfaces (wrap `window.Notification`, a `MutationObserver` on dialogs), whether the
    ringing page shows the caller's video before answering and in which element, how accept and decline are
    reached, memory per listener (`footprint`).
  - Done when: U4 is answered, including the hours-long case.
- [ ] **4. Spike: FaceTime outgoing** `[implementer]` `[human]` `[security]`
  - `NSWorkspace.open` of `facetime://<handle>` (number and Apple ID address), a first `AXTree` dump of
    FaceTime's windows (role, subrole, identifier; titles only as lengths), `WindowFullScreener.makeFullScreen`,
    End.
  - Record: a confirm prompt or not and who owns it; identifiers for Call, End, Mute, camera; full screen;
    what the windows look like to `WindowSnapshot` while ringing, connected and after.
  - Done when: U5 is answered.
- [ ] **5. Spike: FaceTime incoming** `[implementer]` `[human]`
  - With MMTVL in front (windowed, then a kiosk Debug run on the dev Mac) and with another app full screen,
    ring the Mac.
  - Record: the alert's owning process and window (layer, size), its AX buttons, whether it shows over MMTVL,
    whether any caller video shows before answering, what pressing Accept by AX does.
  - Done when: U6 is answered.
- [ ] **6. Decide** `[human]`
  - From steps 1–5, per service: build as designed / fall back (Brave through Accessibility for Google; the
    phone trackpad for FaceTime's buttons) / leave out. Preview: live video or picture, per service (L10). The
    ring sound (L14). FaceTime always allowed or per call (L7).
  - Done when: the decisions are under *Deviations & questions*, D59/D60 and Q36–Q40 in the master plan match,
    and phases 1–5 below are revised.

### Phase 1 — foundations

- [ ] **7. Camera, microphone and the release check** `[implementer]` `[security]`
  - Files: `project.pbxproj` (`INFOPLIST_KEY_NSCameraUsageDescription`, `INFOPLIST_KEY_NSMicrophoneUsageDescription`,
    `ENABLE_RESOURCE_ACCESS_CAMERA`, `ENABLE_RESOURCE_ACCESS_AUDIO_INPUT`, Debug and Release),
    `scripts/release-checks.zsh:6` (`app_entitlements` gains `com.apple.security.device.camera=True`,
    `com.apple.security.device.audio-input=True`), `scripts/test-build.sh` (run the same exact-entitlement check
    on the built app and fail on anything outside the list; user, 2026-11-29, from step 1's security review),
    delete `MMTVL/Calls/Spike/`.
  - Done when: the Debug build's `codesign -d --entitlements -` lists exactly the three; the full test suite
    passes; `zsh -n scripts/release-checks.zsh`; `scripts/test-build.sh`'s check refuses an app with an entitlement
    outside the list (shown without spending a build number).
- [ ] **8. People and recents** `[implementer]`
  - Files: `Calls/CallModels.swift`, `Calls/CallsStore.swift`; tests `MMTVLTests/CallsStoreTests.swift`.
  - `calls.json` through `JSONConfigFile` (missing → empty; corrupt → `.bak`), unknown services kept and
    ignored, recents capped at 20 and deduplicated per person, pictures found like `tile-art/`.
  - Done when: `CallsStoreTests` pass (round trip, cap, unknown service kept, picture lookup by id and
    extension).
- [ ] **9. Coordinator and engine protocol** `[implementer]`
  - Files: `Calls/CallEngine.swift`, `Calls/CallsCoordinator.swift`; tests `CallsCoordinatorTests.swift`,
    `FakeCallEngine.swift`.
  - One session at a time (L13); method order per person; a failed method tries the next; recents written on
    connect; events from an engine that isn't the current call's are ignored.
  - Done when: `CallsCoordinatorTests` pass.
- [ ] **10. `AXTree`** `[implementer]` `[security]`
  - Files: `Calls/AXTree.swift`; tests `AXTreeTests.swift` (the pure matcher over a fake node tree).
  - A bounded breadth-first search (depth and node limits, 1 s messaging timeout) by role, subrole and
    identifier, `press`, with `BrowserToolbar`'s retry shape. Starts with `AccessibilityPermission.isTrusted`.
  - Done when: `AXTreeTests` pass (limits respected, first match wins, no match).
- [ ] **11. Banner panel and overlay capture** `[implementer]` `[security]`
  - Files: `Calls/CallBanner.swift`, `CallBannerPanel.swift`, `CallBannerView.swift`,
    `Input/ExternalRouter.swift`, `Input/InputRouter.swift`, `Input/GlobalEventTap.swift`,
    `App/AppDelegate.swift`, `Launcher/AppRouter.swift` (wake from idle; not swallowed as a waking press);
    tests `CallBannerTests.swift`, `ExternalRouterTests` and `InputRouterTests` additions.
  - `CallBanner`: pure, like `PowerMenu` (banner ↔ card, focus among the actions, outcomes `answer`, `decline`,
    `hide`, `none`). The panel: the toast's recipe. Overlay capture (D60): one optional handler, checked first
    by `ExternalRouter.route` and `InputRouter.dispatch`; in kiosk mode the event tap consumes the arrow,
    Select, Back and Home bindings while it is set. `SyntheticInput.isOwn` events still pass untouched.
  - A Debug launch argument `-callBannerDemo YES` shows a banner with a picture.
  - Done when: the tests pass, and in `-windowed YES` with `-callBannerDemo YES` the banner shows over another
    app's full-screen window, the arrows and Select move and choose without that app receiving them, Preview
    grows it, Back shrinks it.

### Phase 2 — the Calls screen

- [ ] **12. Design** `[designer]`
  - In the user's pen.dev design (Pencil MCP only): the people grid (favorites, recents, a service mark per
    person, empty state), the banner, the preview card, the in-call control bar, Settings → Calls. Liquid Glass
    (D29), `Theme` tokens, 1920 × 1080. The user picks a frame for each.
  - Done when: the user has picked; the chosen frames are named here.
- [ ] **13. Tile, screen and Settings → Calls** `[implementer]`
  - Files: `Launcher/LaunchItem.swift`, `AppRouter.swift`, `TileArt.swift`, `ScreenVideoLayout.swift`,
    `DesignSystem/Theme.swift`, `Calls/CallsView.swift`, `CallsScreenModel.swift`, `CallControlsView.swift`,
    `Settings/*`, `App/AppSettings.swift`, `App/AppDelegate.swift` (`launcherAcceptsText` for `.calls`).
  - `InternalDestination.calls`, `Screen.calls`, the grid on the custom focus model (D2), Settings → Calls:
    People (add, rename, methods, picture, remove, reorder), Sign In to Google, Ring on This TV (per service:
    `callsRingFaceTime`, `callsRingMeet`, `callsRingChat`, default `true`), Sign Out & Clear Calls Data. With a
    PIN set, People edits and Sign Out ask for it (D20).
  - Done when: `AppRouterTests` (the tile opens Calls; Home leaves; Home ends a fake call),
    `SettingsModelTests` for the new page, and the grid works in `-windowed YES` against the fake engine.

### Phase 3 — Google

- [ ] **14. Web view, scripts and the Google engine** `[implementer]` `[security]`
  - Files: `Calls/CallsWebController.swift`, `CallsWebConfig.swift`, `GooglePageScripts.swift`,
    `GoogleCallEngine.swift`; tests `CallsWebConfigTests.swift` (navigation allow-list, message gate, capture
    origins and call-state gate, L4), `GooglePageScriptsTests.swift` (script shape, state parser).
  - Built from step 6's findings: sign-in, place (Meet and Chat), state reports, mute, camera, hang up, the
    clutter CSS, listener pages (L6), the preview source (L10). A terminated web content process during a call
    ends the session with a toast rather than reloading into it.
  - Done when: the tests pass; on the dev Mac a Meet call and a Chat call are placed from the grid and ended
    with Home; the `Calls` log shows states and no names.

### Phase 4 — FaceTime

- [ ] **15. FaceTime engine** `[implementer]` `[security]`
  - Files: `Calls/FaceTimeEngine.swift`, `FaceTimeMonitor.swift`, `App/AppDelegate.swift`, `App/KioskLock.swift`
    (per step 6); tests `FaceTimeMonitorTests.swift` (the pure window-state detector, like `MirroringDetector`).
  - Built from steps 4–5: place, confirm, full screen, state from the windows, End, the incoming alert → the
    coordinator, Accept and Decline by AX. `ReflectorMonitor.showsHomeAfterSession` gets the same exemption for
    an open call banner as for the power menu.
  - Done when: the tests pass; on the dev Mac a FaceTime call is placed from the grid, shown full screen and
    ended with Home, and MMTVL is back in front.

### Phase 5 — incoming, end to end

- [ ] **16. Incoming calls for all three** `[implementer]` `[security]`
  - Files: `Calls/CallsCoordinator.swift`, `CallBanner*.swift`, `App/AppDelegate.swift`.
  - Ring → banner with the preview (L9, L10) over anything; Answer takes the TV (L11); Decline; the ring
    stopping removes it; a ring during a call (L13); recents.
  - Done when: on the dev Mac, each service rings over Live TV, over YouTube and over another app full screen,
    and can be answered and declined with the keyboard arrows and the phone remote.

### Phase 6 — close-out

- [ ] **17. Security review** `[security]`
  - The whole diff: capture permission, the web view's allow-list and messages, injected scripts, AX on other
    apps, the overlay capture and the event tap, the kiosk guard, entitlements, logging.
  - Done when: no finding above low is open.
- [ ] **18. Docs** `[doc]`
  - `CLAUDE.md`: `calls.json`, `call-pictures/`, the settings keys, the camera and microphone keys and
    entitlements (three in all), the Calls web data store and how to clear it, log category `Calls` with a
    `log show` line, the banner and overlay capture, FaceTime setup on the mini. `README.md`: Calls, and what
    it needs (a camera, FaceTime signed in, Google sign-in). Master plan: D59, D60, the architecture tree,
    Q36–Q40 closed.
  - Done when: both files match the build.
- [ ] **19. On the TV** `[human]`
  - One notarized build (`scripts/release.sh`; ask first). On the mini: allow Camera and Microphone once;
    sign in to Google in Settings → Calls; add two people.
  - Try, from the couch with the Siri Remote: a call out on each service; a call in on each while Live TV
    plays, while YouTube plays, while Plex HTPC plays; Preview, then Answer from the card; Decline; Home ends
    the call; the kiosk lock holds during and after a FaceTime call; echo at normal volume through the
    receiver; a ring after the TV was off overnight.
  - Log: `ssh mm "/usr/bin/log show --last 1h --predicate 'subsystem == \"dev.mmtvl.launcher\" AND category == \"Calls\"' --info"`.
  - Done when: the user reports each line; findings go under *Deviations & questions*.

## Tests

- New suites: `CallsStoreTests`, `CallsCoordinatorTests`, `AXTreeTests`, `CallBannerTests`,
  `CallsWebConfigTests`, `GooglePageScriptsTests`, `FaceTimeMonitorTests`; additions to `ExternalRouterTests`,
  `InputRouterTests`, `AppRouterTests`, `SettingsModelTests`. Fakes: `FakeCallEngine`.
- No test opens a camera, a web page or FaceTime; web and AX pieces are tested as pure logic, as the YouTube
  suites are.
- `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test` after every step.

## Manual verification

- Dev Mac, `-windowed YES`: steps 11, 13, 14, 15 and 16's "done when" lines.
- TV: step 19.

## Risks & fallbacks

| Risk | Signal | Fallback |
|---|---|---|
| Google refuses sign-in or calling in the web view | Step 1 | Brave's web apps driven through Accessibility; phase 3 replanned |
| No way to ring a person from a URL or a stable control | Step 2 | Calls opens the service's calling page full screen, zoomed, for the phone trackpad; outgoing by link only |
| A hidden page stops ringing after hours | Step 3 | Reload the listeners on a timer and after wake; else incoming Google calls ring the phone only |
| Google changes its pages | `notFound` from a script; toast | L5: show the page as it is; fix one file |
| FaceTime's AX tree has no stable identifiers | Step 4 | Match by role and position inside the call window; else the phone trackpad |
| The incoming FaceTime alert can't be found or pressed | Step 5 | MMTVL brings the alert's app forward and moves the pointer to it; else no FaceTime banner |
| No caller video before answering | Steps 3, 5 | L10: the person's picture |
| Echo through the receiver | Step 19 | A conference speakerphone as the Mac's input and output during calls (a Settings choice, later) |
| Listener pages cost memory or CPU all day | Step 3's `footprint` | Ring toggles off by default per service |
| A rollback build can't read the new tile | `launch-items.json.bak` on the mini | Note in the release notes; remove the Calls tile before `--rollback` |

## Deviations & questions

- **2026-11-29, planning:** the plan was first numbered M14 from the `m12-phase1` copy of the master plan;
  `master` already has M14 (Roku versioning) and M15 (software updates), so this is **M16**, with D59, D60 and
  Q36–Q40.
- **2026-11-29, step 1 (harness):** the spike needed a launch hook outside the step's file list: two lines in the
  existing `#if DEBUG` block of `App/AppDelegate.swift` (`CallsSpike.startIfAsked`). While the spike window is key
  it holds the launcher's key bindings off (typing) and the still-screen dim off; a document-start
  `RTCPeerConnection` hook gives Report the sent and received sizes (`-callsSpikeNoRTCStats YES` turns it off).
  All Debug-only, all removed in step 7.
- **2026-11-29, step 1 (build):** the first signed build failed with `errSecInternalComponent`: the login keychain
  was locked to the Claude Code shell. The user unlocked it (`security unlock-keychain`).
- **2026-11-29, step 1, security review (medium 1):** with the camera and audio-input entitlements in the app,
  the **YouTube** web view could ask for the camera or microphone: `YouTubeWebDelegate` has no
  `decideMediaCapturePermissionsFor`, so WebKit would show its own prompt, which a Select could accept. Against
  L4. Fix now, not in step 7 (the entitlements stay): the YouTube delegate denies every capture request, with a
  test. Outside step 1's file list (`YouTube/YouTubeController.swift`).
- **2026-11-29, step 1, security review (medium 2):** `scripts/test-build.sh` runs no entitlement check, so a
  test build from this branch would carry the two new entitlements unchecked (`release.sh` fails on them until
  step 7, as intended). The MM takes notarized builds only, so nothing ships this way today. **Decided (user,
  2026-11-29):** add the entitlement check to `test-build.sh` in step 7 (step 7 updated).
- **2026-11-29, step 1, security review (lows, for phase 3):** the real web view's allow-list must be narrower
  than `*.google.com` (sites.google.com, open redirectors) and must limit subframes (the spike doesn't); capture
  only while a call is placed, answered or connected (the spike grants `meet.google.com` at any time); compare
  hosts as WebKit parses them; the spike view is inspectable from Safari (Debug only).
- **2026-11-29, step 1, QA (harness): PASS.** Signed Debug build; `codesign` lists apple-events, audio-input,
  camera (and Debug's get-task-allow); both usage descriptions in the built Info.plist; the spike window opens
  and loads a Google page (signed out, Meet's start page redirects to `workspace.google.com`); without
  `-callsSpike` no Calls log lines. Suite: "Test run with 2205 tests in 191 suites failed … with 1 issue":
  `TileArtTests.plainIconsGetGlyphArtOnTheirBackground()` (`TileArtTests.swift:160`), which fails the same way on
  an untouched `git archive HEAD` copy on this Mac (macOS 27.2), so it predates M16. **Open:** not looked into;
  not this milestone's unless the user says so. Not verified: a Release compile without the spike files.
- **2026-11-29, step 1, review fix (medium 1): done.** `YouTubeConfig.mediaCaptureDecision` always denies, the
  YouTube delegate uses it and logs the origin's host; `YouTubeMediaCaptureTests` pins it. YouTube's is the app's
  only web view besides the spike's. Suite re-run by the orchestrator: "Test run with 2206 tests in 192 suites
  failed … with 1 issue", the TileArt baseline only. Not run in a live page (optional check: `getUserMedia` from
  Safari's inspector on the YouTube page is rejected with no sheet).
- **2026-11-29, step 1, crash on the dev Mac (not from M16):** MMTVL died seconds after launch and whenever it
  stopped being the active app; `qa-deep` reproduced it with `-windowed YES` alone (no spike, no WebKit). Cause:
  a use-after-free in mpv 0.41.0's `ao_coreaudio` (MPVKit 1.0.0). On macOS 27 its `init()` registers a CoreAudio
  device listener, then fails (`unable to set the input channel layout on the audio unit`, -50) without removing
  it; mpv frees the `ao` and falls back to `ao_avfoundation`; the next audio device change calls `hotplug_cb` on
  freed memory (`mp_msg` with a NULL log). Reports: `MMTVL-2026-11-29-{154810,155421,155551,160133}.ips`
  (and likely `154754`, an AudioQueue SIGBUS). The trigger here is an external display whose audio device drops
  out and returns 12–14 times a minute since 15:40; stopping the home preview on deactivation frees memory and
  makes the stale pointer fatal. Fixed upstream in mpv 0.42.0 (af067b5ea8, c5d391adba, 3dae21b1ed); no MPVKit
  release ships it yet. **Older than M16 and in the production build:** the mini (macOS 27.2.1) logged the same
  coreaudio failure on 4 of 29 stream starts today, no crash reports there; a crash on an HDMI hot-plug there is
  inferred, not seen. Options: `ao=avfoundation` in `MPVOptions` (changes the audio output on the mini for the
  starts where coreaudio works today: needs a check there), or mpv ≥ 0.42.0 (a custom MPVKit build). For the
  spikes: `homeLivePreview: false` on the dev Mac (unverified) and stopping the display flap. **Needed from the
  user:** where the real fix goes (its own plan/branch off `master`, or here), and the workaround for phase 0.
- **2026-11-29, decided (user):** for phase 0 the dev Mac's `settings.json` has `homeLivePreview: false` (was
  `true`; **put it back when phase 0 ends**), and Live TV stays closed during the spikes. The mpv fix gets its
  own plan off `master`, planned after phase 0.
- **2026-11-29, step 1, seen so far (user + log):** Google sign-in completed in the spike's web view (sign-in
  pages, then a signed-in landing on `meet.google.com`, about 45 s; no "not secure" refusal reported). Meet then
  showed **its own in-page prompt** for notifications, which the user approved; no macOS notification prompt
  appeared. Whether `window.Notification` exists in the web view and what the page did with the approval is
  **unverified**: step 3 checks it (`typeof Notification`, `Notification.permission`). The dev Mac (a Mac Studio)
  has **no camera or microphone** (only an OBS Virtual Camera), so sending video, the TCC prompts and echo wait
  for a Continuity Camera iPhone or the mini's webcam.
- **2026-11-29, step 1 result (U1, U2 answered; Q36: yes).** In a `WKWebView` with its own data store and a
  Safari user agent, on the dev Mac with the mini's webcam:
  - **Sign-in:** completes, and survives a relaunch (the user was still signed in). 2-step: not reported separately.
  - **Prompts:** macOS asked for the camera and the microphone (both allowed); the page made one
    `camera+microphone` request from `meet.google.com` (https, main frame), granted in code; none denied.
  - **Entitlements:** `codesign` on the Debug build: apple-events, audio-input, camera (and get-task-allow).
  - **A Meet link call:** video and sound both ways (user). Sent: 1280 × 720 capture at 30 fps, simulcast layers
    1280 × 720, 640 × 360 and 320 × 180 at 30 fps. Received: 180 × 320 at 24–30 fps (the second device's portrait
    video in a 304 × 539 tile of a small window). **Not shown:** what Meet sends to a full 1920 × 1080 view, and
    whether it ever sends or receives 1080p; check in step 14 at full size.
  - **Echo:** none heard through the Mac's speakers (user); the microphone track reports echo cancellation on.
    The receiver's speakers on the TV are step 19.
  - The page has 2 peer connections in a call; the stats hook didn't upset Meet. No crash with the preview off.
- **2026-11-29, step 2, harness:** the user found the Click/Type rows too fiddly, so the spike got a command-file
  runner (`-callsSpikeCommandDir`): the orchestrator sends steps (click, type, key, dump, wait, state, eval) as
  files in the session's scratch folder and reads results there; the log gets step kinds and outcomes only. Dumps
  and results can hold names and addresses: never in the log, the plan or a commit; deleted when phase 0 ends.
  QA (read-only) on the tools: PASS, minors only.
- **2026-11-29, step 2 result, Meet 1:1 calling (U3, Meet half of Q37: yes, by clicks, not by URL).** From
  `meet.google.com/home?calling=1`, all by script with ordinary synthetic clicks (no trusted events needed):
  1. focus the combobox `aria-label="Search contacts or dial"`, set its value to the address (value setter +
     input events): one `[role=option]` result appears;
  2. click that option: a chip appears carrying the address in `data-hovercard-id`;
  3. click the button `aria-label="Continue"`: a modal `[role=dialog]` opens with buttons
     `aria-label="Video call"`, `"Voice call"` and `"Close"`;
  4. click `Video call`: the far side **rang** (a banner on an unlocked phone; user) and the page asked for
     camera+microphone (granted).
  - **States:** the page's address never changes (no call URL exists to load). Ringing: in-call controls present,
    1 peer connection `connected`, 1 video (own). Answered: 3 videos, 2 playing. Ended: no videos, connection
    `closed`, then a "Rate the meeting" dialog with `aria-label="Close"`.
  - **Controls:** `aria-label` `Turn off microphone` / `Turn on microphone`, `Turn off camera` / `Turn on camera`
    (each with `data-is-muted`), `Leave call`; all worked by script (the label flips; the camera's live tracks
    drop to 0). **Not seen:** the far side's view of mute and camera off (the second device was in another room).
  - The call UI (videos and controls) is in a **same-origin iframe** of the calling page: scripts on the top
    document alone find nothing; the engine must search frames.
  - Rows of recent contacts on the calling page have no labels; not tried as a shortcut.
  - `typeof Notification` is `function` with permission `default` and a service worker API on Meet and Chat
    pages (for step 3).
- **2026-11-29, step 2, Chat so far:** `chat.google.com` loads and stays on that host (`/app/home`); DM rows carry
  `data-group-id="dm/<id>"`; `https://chat.google.com/dm/<id>` opens the conversation (`/app/chat/<id>`), which
  has a button `aria-label="Start a video call"`. Not pressed yet.
- **2026-11-29, step 2, orchestrator's mistake:** the first Chat test call went to the wrong conversation (two
  contacts share a name; the check looked for the test address anywhere on the page, not on the conversation).
  Ended by leaving the page; no camera or microphone was sent. Since then the user opens the test conversation
  by hand and its id is read from the page. **For the build:** a Chat conversation shows no address, so a person's
  Chat method must be the stored DM id, never a name match.
- **2026-11-29, step 2 result, Chat (U3, Chat half of Q37: it starts a call, but the far side did not ring).**
  - `https://chat.google.com/dm/<id>` → the button `aria-label="Start a video call"` (a scripted click works)
    opens a **cross-origin `meet.google.com` iframe** (about 712 × 435, `allow` camera and microphone) inside the
    `chat.google.com` page: no navigation, no popup. Its capture request arrives as `origin` = `chat.google.com`,
    subframe; `WKFrameInfo.securityOrigin` and the frame's request are `meet.google.com`.
  - With capture **denied** (the plan's L4 rule as written: main-frame Meet only) the call dies; the far side
    shows a missed call. With a spike rule (subframe whose own origin and request are https `meet.google.com`,
    under a top-level https `chat.google.com` or `mail.google.com` page) it was granted and the frame showed
    Meet's in-call controls (`Leave call`, microphone, camera: the same labels), own video, 1 connection.
  - **The far side (a Pixel 6, Chat and Meet apps) did not ring:** over adb, only a `category=msg` notification
    from the Chat app; the user saw "call missed" in the callee's Chat and a "call started" notice on the
    caller's own account. The Mac's call ended by itself after about 35 s unanswered.
  - **Caveat (unverified):** that phone is signed in to both the caller's and the callee's accounts (the callee
    active). Meet's 1:1 call rang on the same phone, so the double sign-in doesn't stop rings in general, but a
    device with only the callee's account wasn't tried for Chat.
  - Not tried: the `mail.google.com/chat` form (same embedded frame expected), answering a Chat call.
  - **Consequence for step 6:** outgoing Google calls should go through Meet calling; a Chat method adds a call
    that doesn't ring. L4's capture rule needs the embedded-frame case only if Chat calls are kept.
- **2026-11-29, tooling:** the user's second device is a Pixel 6 on adb. Used only to read whether a call rings
  (notifications by package and category, focused window) and, when a test needs it, to answer or decline; no
  screenshots or message text without asking.
- **2026-11-29, step 2, Chat corrected (the caveat above is settled): a Chat video call rings and connects.**
  The user started a Chat call in the spike to a third account on a device signed in to that account only: it
  **rang like a call**, was answered, video both ways (Mac: 3 videos, 2 playing, about 8 s after the start), and
  `Leave call` clicked by script **inside the embedded frame** ended it (connection `closed`, the conversation's
  `Start a video call` back). So the Pixel's missed call came from that phone holding **both** the caller's and
  the callee's accounts, not from Chat. **For step 6:** Chat outgoing works like Meet's (same labels, in a
  cross-origin `meet.google.com` frame), needs the embedded-frame capture rule in L4, and needs the DM id stored
  per person. Unverified: whether a Meet 1:1 call and a Chat call to the same person ring the same devices.
- **2026-11-29, step 3, harness and first rings (listeners off screen in the spike window, signed in):**
  - **At rest:** the Chat page's web process uses about 710–750 MB, the Meet calling page's about 255–265 MB
    (separate processes). Off screen, `document.visibilityState` stays `visible`; 1 s page timers skip ticks
    after about 30 s, with the views fully visible too (cause unverified). The Chat page keeps **two hidden
    `meet.google.com` iframes** at rest; the Meet calling page has none. `PushManager` is absent in the web view
    (a service worker is registered); `Notification.permission` is `default`.
  - **Meet 1:1 call to the signed-in account, twice (second time with the page told notifications are
    granted): the Meet page saw nothing**: no `Notification` use, no dialog, no audio, no video, no connection.
    The calls were real (the caller's phone lists them as missed). Likely cause, **unverified:** Meet's web
    client learns of calls by web push, which `WKWebView` lacks. Check: Meet's own settings page for a calling
    or ringing option; whether the user's Brave Meet web app rings today.
  - **Chat video call to the signed-in account: the Chat page rang**, in one of its hidden `meet.google.com`
    frames, within a second or two: a peer connection, an AudioContext running, 3 audio elements playing, then
    controls with `aria-label` prefixes **`Answer`**, **`Decline`** and `Turn off camera`, until the caller hung
    up (about 35 s). No `Notification` use at all. The top Chat document showed one `aria-live=assertive`
    element meanwhile.
  - **It asked for the camera and microphone before any answer** (subframe `meet.google.com` under
    `chat.google.com`; the spike's rule granted it) and then played one 1280 × 720 video: by its size and the
    live capture tracks, the **Mac's own camera preview, not the caller** (to confirm by eye). So with L4 as
    written (capture only while placing, answering or connected) the ringing page is refused the camera; what the
    page does then is the next check.
  - **No sound was heard on the Mac** (output not muted, volume 44, built-in speakers) although the page reports
    audio playing. Likely the web view's rule that media needs a user action; **unverified**. L14: MMTVL needs
    its own ring sound unless a web view setting lets the page's ringtone play.
  - The same Chat call also opened a tab in the user's Brave (its Chat web app) asking for permissions: the dev
    Mac rings twice while Brave's web app is signed in.
- **2026-11-29, step 3, more rings:**
  - **Answering a Chat ring by script works.** The ring is a 306 × 298 card in the Chat page's hidden
    `meet.google.com` frame (index 0 of the two) with three buttons: `aria-label` `Decline`, `Answer call`,
    `Turn off camera`. A scripted click on `Answer call` connected the call in about 5 s (the frame becomes the
    712 × 435 panel with `Leave call` etc.; video and sound both ways, confirmed by the user); `Leave call` by
    script ended it. The Chat page's own document never changes host or path.
  - **Sound:** during a ring the frame plays 3 audio *streams* at volume 0 and no file; the listeners already
    allowed autoplay (`mediaTypesRequiringUserActionForPlayback = []`), so the earlier guess (autoplay) is
    wrong: the page has no audible ringtone here. L14: MMTVL plays its own ring.
  - **A grant is remembered by the page:** after one granted call, the next ring took the camera (live tracks, a
    1280 × 720 preview) with **no new capture callback**, although the spike had been switched to deny. So L4
    can't be enforced by the callback alone once a listener has had a call: needs `setCameraCaptureState` /
    `setMicrophoneCaptureState`, or reloading the listener after each call. To test.
  - **Answered elsewhere:** when the user answered that ring in Brave's Chat web app, the listener's ring card
    went away within seconds (a ring that stops without Answer or Decline here).
  - **Camera choice:** one call used the **OBS Virtual Camera**, not the webcam: the page picks a default among
    2 cameras. The build needs a way to choose (Meet's own settings, or a constraint), and the mini should have
    no virtual cameras.
  - **Meet 1:1 on the mini (user, early look):** a Meet call didn't ring the Brave Meet web app there either;
    the webcam setup is new and it isn't fully tested.
- **2026-11-29 (21:20–21:28), step 3, the long run and the camera refused from launch.** The spike had run
  untouched since 18:04 (`-callsSpikeCaptureMode deny`, listeners off screen, MMTVL not the active app, no
  display sleep, no ring in between):
  - **At 3 h 15 min:** both pages alive in their first web processes; heartbeats every 5 min reported
    `page hidden` (with MMTVL inactive; the spike's always-visible script was off) and timers at 2–3 ticks per
    5 min. Footprint flat: Chat 459–474 MB, Meet 195–196 MB. Both hidden `meet.google.com` frames still in the
    Chat page.
  - **Chat rings after 3 h 20 min hidden: yes, three in a row**, each seen within 1–2 s of the caller starting
    (peer connection `connected`, 3 silent audio streams, then the card). So throttled timers and a hidden page
    don't stop Chat rings; the 30-minute case is covered by this one. **Still open:** after display sleep.
  - **Camera refused while ringing:** the first ring asked once for camera+microphone (denied); the card still
    showed, with `Decline` and `Answer` only: no `Turn off camera` button, no video, no capture tracks. Later
    rings in the same page **didn't ask again**. So L4 holds for ringing: refusing costs only the own-camera
    preview, and the caller's video isn't shown before answering either way (L10: a picture).
  - **Answer after a refusal:** with the rule switched to allow, a scripted click on `Answer call` connected the
    call in about 2 s **without any capture request**: receive-only (the caller's 180 × 320 video playing, 3
    audio streams), the controls reading `Microphone problem. Show more info` and `Camera problem. Show more
    info`. A scripted click on each made the page ask (first `camera`, then `microphone`, each its own request,
    subframe `meet.google.com` under `chat.google.com`; granted) and the labels became `Turn off camera` and
    `Turn off microphone`. `Leave call` by script ended it. **Unverified:** that the far side then saw and heard
    the Mac (the spike's capture-track count stayed 0 after these grants, which may be the hook missing tracks
    opened this way); the user to say what the caller saw.
  - **For the build:** either grant capture from the moment a ring is *answered* and click the two "problem"
    buttons when they show, or (simpler, to test) reload the listener's Meet frame state by granting at Answer
    time before the click: the refusal is remembered per page, so the engine must handle the "problem" labels
    in any case.
  - **Tooling:** `log stream` into a pipe buffers, so a background watcher on it fires late; poll `log show`
    or the command runner's `state` instead.
- **2026-11-29 (21:28–21:31), step 3, Meet 1:1 incoming: it doesn't ring in the web view, with Meet's own option
  on.** Meet's calling page → `Settings` → **Calls** → **General** has a switch **Desktop notifications** ("Meet
  can show desktop notifications to let you answer incoming video calls"; `role=switch`, same `aria-label`). It
  was off. Turned on in the web view as it is, the page calls `Notification.requestPermission`, which `WKWebView`
  answers `denied` (the switch still reads on). The spike was then relaunched with
  `-callsSpikeNotification granted` (the 18:04 run ended here): the switch read on after the relaunch
  (permission `granted` to the page) and the calling page was reloaded. A Meet 1:1 call to the account then
  produced **nothing in the Meet page for 30+ s**: no `Notification` constructed, no dialog, no connection, no
  audio (third try in all; the Chat listener stayed quiet too). So incoming Meet 1:1 calls can't ring through a
  listener page; the cause (web push, which `WKWebView` doesn't have: no `PushManager`) stays **unverified**.
  **For step 6:** incoming Google calls on the TV are **Chat calls only**; Meet 1:1 rings the user's phone.
  The switch (an account or site setting; which, unverified) was left **on**; no ring ever came of it.
  - Meet's settings open with a "Do you want people to see and hear you" dialog first when capture is refused
    (`Continue without microphone and camera`).
- **2026-11-29 (21:37–21:39), step 3, display asleep (short):** `pmset displaysleepnow` at 21:37:24; a Chat call
  at 21:38:43 (the user didn't wait the 5 minutes) **rang in the listener within a second**, card and capture
  request as before (denied), and the display **stayed asleep**: a ring doesn't wake the screen, so the build
  must wake the display itself to show the banner. **Not covered:** a display asleep for hours (the mini's
  normal night); an overnight run with a morning ring would settle it. With the 21:27 call the user confirmed
  ("yes") that the far side saw and heard the Mac after the two "problem" buttons were clicked; taken as
  confirmed unless corrected.
- **2026-11-29, step 3, camera choice:** with capture allowed, `enumerateDevices` in the Meet page lists 2 video
  inputs here (the webcam and the OBS Virtual Camera) and 1 microphone, with labels. Meet's `Settings` → Calls →
  **Video** tab has one button, `aria-label` "Camera: <device name>" (`aria-haspopup=menu`), reading the webcam
  now; **Audio** has Microphone and Speaker the same way. So two ways for the build: drive that menu once from
  Settings → Calls, or wrap `getUserMedia` at document start to pin a `deviceId` chosen in MMTVL's settings
  (works for Chat's embedded frame too, where no settings page exists). **Unverified:** whether Meet's choice
  carries into Chat's embedded `meet.google.com` frame (same origin, so likely), and why one earlier call took
  the virtual camera. The mini should have no virtual camera installed.
- **2026-11-29, step 3 done (U4, Q38's Google half).** Incoming: **Chat rings** in a hidden listener (at once,
  after 3 h 20 min hidden with throttled timers, with the display asleep) and is answered, declined-by-caller
  and ended by script; **Meet 1:1 never rings** in the web view. No caller video before answering (the ring
  card shows only the Mac's own camera, and only if capture is allowed): L10 = the person's picture. No audible
  ringtone: L14 = MMTVL's own ring. A ring doesn't wake the display. Listener cost: Chat about 460–750 MB,
  Meet about 195–265 MB (and the Meet listener is useless for rings, so the build needs only Chat's). Left
  open, small: a display asleep for hours; `Decline` by script (the label is there; never clicked); a ring
  while a call is connected (L13).
- **2026-11-29, step 4 (harness):** `-callsSpike facetime` (no web view; a small status window that never takes
  the keys), driven by command files like the other spikes: `open` (`facetime://<handle>`), `windows` (FaceTime's
  and, with `all`, every on-screen window: owner, layer, size; names as lengths), `axdump` (a bounded
  Accessibility tree to the dump folder), `press` (one AX action, only in FaceTime, `notificationcenterui` and
  `UserNotificationCenter`), `fullscreen` (and off), `state`, `quit`, `wait`. Syntax in the header of
  `Calls/Spike/CallsSpikeFaceTime.swift`. All Debug-only, removed in step 7.
  - **QA: PASS** (no blocker or major; minor: a hung element can overrun a dump's time budget). Not exercised
    by anyone: `open` with a real handle, a real `press`, full screen and quit on a running FaceTime.
  - **Security review: one medium, fixed.** The command folder was a remote control for MMTVL's Accessibility
    grant with no check on who wrote the files. Now, in both spike runners: the command and dump folders must
    be the user's own with mode 0700, and a command file must be the user's (`CallsSpikeFolderCheck`, tested).
    **The step 2–3 scratch folders are 0755: `chmod 700` them before another `place`/`listen` run.** Also
    (privacy): `axdump` writes text and AX identifiers only for apps on `textAllowList` (the press list for
    now; add step 5's alert owner when found); other apps get lengths.
  - **Review's rules for phases 1–4:** no file- or IPC-driven free-form press or dump in `FaceTimeEngine`
    (fixed actions from MMTVL's own input path only); identify FaceTime and alert owners by **code signature**
    (audit token, Apple anchor), not bundle id or pid, above all for the kiosk guard (L7); AX work off the main
    thread with a hard deadline; treat AX identifiers as text in logs; no security switches read from defaults.
  - Suite, re-run by the orchestrator after the fixes: "Test run with 2221 tests in 193 suites passed"; the
    TileArt baseline failure didn't show in today's later runs (flaky, still not looked into).
- **2026-11-29 (21:57–22:00), step 4, first run (U5 so far):**
  - **Not signed in:** `facetime://<address>` opened FaceTime, which showed only its sign-in dialog (an
    `AXDialog` window at window layer 8; controls with generic `_NS:<n>` identifiers, meaning only in titles).
    The build must detect "not signed in" and say so.
  - **Signed in: the link places no call.** Opened twice (an Apple ID address as the handle): FaceTime came
    forward with its main window (980 × 612, `AXIdentifier` `SceneWindow`, an iOS-style app: `iOSContentGroup`),
    **no call, no confirm prompt, no new window in any process** (checked every on-screen window). The user saw
    the same. Untried: a phone-number handle, the `facetime:` spelling without slashes.
  - **The main window has identifiers:** `NewFaceTimeCall` (button), `FTRecentsView`,
    `FaceTime.RecentsList.Section<n>.Row<n>` (each row's button has named custom actions `Call` and `Details`),
    and SF Symbol names as identifiers on icon buttons. Titles are mostly empty; descriptions carry the words.
  - **`NewFaceTimeCall` by AXPress works:** it opens an `AXSheet` (440 × 367; it also shows as a second
    on-screen FaceTime window) with a focused `AXTextField` (no identifier), `ComposeRecipientAddButton`,
    `CreateLinkButton`, Cancel (by description) and the call button **`video.fill`** (description "FaceTime",
    disabled until a recipient is entered). Cancel by AXPress closes it. So outgoing FaceTime is: press New,
    enter the handle, press `video.fill`. The spike couldn't enter text; a `setvalue` step is being added.
- **2026-11-29 (22:03–22:08), step 4, second run: the dev Mac's FaceTime account isn't working yet, so the
  "link places no call" result above is not settled.**
  - **Entering a recipient:** setting the sheet field's `AXValue` (settable, with `AXConfirm`) puts the text in
    but FaceTime doesn't take it as a recipient. **Typing it as unicode key events to FaceTime's pid plus Return
    works** with FaceTime not frontmost: the text becomes an `AXPopUpButton` chip (description: the contact's
    name and handle) and the field's value drops to 1 character.
  - **The call button stayed disabled** (`video.fill`, `AXEnabled` false; on screen gray with a spinner by the
    chip, for minutes). The same handle works from the user's iPad on the same Apple Account. The Mac's log
    in those minutes: `callservicesd` "Can't perform join call action since queries did not return any
    destinations" (3 times, one per `facetime://` open) and identityservices "Could not find valid account".
    So **the link did try to start a call each time** and failed for lack of a working FaceTime registration on
    this Mac (signed in minutes earlier). To redo once FaceTime on the Mac can place a call by hand.
  - **For the build:** `AXEnabled` on `video.fill` matches what the screen shows, so the engine can wait on it
    (with a timeout and a "can't reach this person on FaceTime" message); and a failed link start is silent
    (FaceTime just shows its main window), so the engine needs its own "the call didn't start" check.
- **2026-11-29 (22:10), step 4 blocked: FaceTime registration on the dev Mac.** FaceTime asks to sign in at each
  launch. In 25 minutes of log, 12 attempts all went the same way in `identityservicesd`: the Apple Account
  authentication succeeds, then building the certificate request fails (`SecKeyCopyExternalRepresentation
  failed … CSSMERR_CSP_INVALID_KEY_REFERENCE`, "csr: failed to encode public key", "missing csr"), then
  `ids/authenticate/fail` (FTErrorDomain 5008) and the registration is removed. So a registration key in this
  Mac's keychain is unusable. **Unverified:** why (the login keychain was locked earlier that day and unlocked by
  hand), and that a restart fixes it. The same account places and receives calls on the user's iPad. Not an
  MMTVL problem, but **for the build:** FaceTime not signed in or not registered is a state the Calls screen
  must show ("FaceTime isn't signed in on this Mac"), detected from the sign-in dialog (`AXDialog` window) or a
  call button that never enables.
