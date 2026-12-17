# M23 — The TV's own remote over HDMI-CEC

## Status

**Overall: 🟡 Awaiting approval 2026-12-16** · 12 / 13 steps done (TV checks done; the PR, the merge and the reply on issue #25 wait for the user's yes) · [issue #25](https://github.com/dwolcot1/mmtvl/issues/25)

| # | Step | Role | Status | QA | Commit / note |
|---|---|---|---|---|---|
| 1 | Listen probe: a read-only tool that prints incoming CEC frames | implementer, security | ✅ | ✅ | not committed (L12): `build/probes/cec-listen.swift`; QA PASS, security: nothing at medium or above |
| 2 | Run the probe at the TV; record gates A–F | human | ✅ | – | 2026-12-16: A, B, C, E, F answered (keys arrive; no design change); D only in part (no 30-minute run) |
| 3 | `CECTunnel` listens: read-only RX polling, `CECListening` | implementer, security | 🟡 | ✅ | `692b9f5`; pending approval 1 (back-off) |
| 4 | Frames to events: `CECRemoteFrame`, `CECUICommand` | implementer | 🟡 | ✅ | `55724d4`; pending approval 2 (padded frames) |
| 5 | The `cec` trigger, default buttons, revision 4 | implementer | ✅ | ✅ | `955abe2` |
| 6 | `CECKeyHold` and `CECRemoteInput`: presses become commands | implementer, security | ✅ | ✅ | `3c2b3db`; security: nothing at medium or above in the diff |
| 7 | Wire it up: `tvRemoteEnabled`, AppDelegate, hot-plug | implementer, security | ✅ | ✅ | `69ef6e6`; security: nothing at medium or above |
| 8 | TV standby: stop playback and go home | implementer | ✅ | ✅ | `18e1ef8` |
| 8a | **Added in the run:** the PIN lockout escalates (security medium from step 6; pending approval 3) | implementer, security | 🟡 | ✅ | `63d17a7`; pending approval 3 |
| 9 | Settings → Remote & Input → TV Remote; learning a TV button | implementer | 🟡 | ✅ | `c31ffb3`; pending approval 4 ("Starting…"); the look in `-windowed` is a 👤 check |
| 10 | Docs: `CLAUDE.md`, README, master plan | doc | ✅ | – | `7916cf5` |
| 11 | Final QA and security review | qa, security | ✅ | ✅ | QA PASS (2339 tests); security: nothing at medium or above; gitleaks clean |
| 12 | Dev build on the mini; TV checks; close-out | human, release | 🔵 | – | `master` pushed and merged in (`e7680ae`); Dev build 60 (`45f7e9d`); TV checks done 2026-12-16 (the 30-minute run skipped by the user); the mini is back on production; **left: PR, merge, issue reply** |

Legend: ⬜ not started · 🔵 in progress · ✅ done · 🟡 done, pending approval · 🔴 blocked · 👤 waits for the user · ⏭️ skipped

| | |
|---|---|
| Depends on | M7h (the CEC tunnel, D44; the Siri Remote's input path, D43), M7m (still screens, D51), M15 (Power-off goes home, D45 amended), M17 (MMTVL Dev, D65) |
| Master plan decisions used | D20, D27, D36, D43, D44, D45, D51, D65; new **D69** |
| Planned | 2026-12-16 |
| Branch / worktree | `worktree-m23-cec-remote` in `.claude/worktrees/m23-cec-remote` (cut from `origin/master` at `85f1cf4`) |

> **Next session starts here:** step 1 is done (the probe is in `build/probes/`, gitignored: rebuild it with step 1's
> `swiftc` line if `build/` was cleaned; the source is not in git). Step 2 (👤, the user at the TV) is **after** the
> build: steps 3–9 are built ahead on the plan's assumptions (run decision, 2026-12-16). Steps 3 (`692b9f5`), 4 (`55724d4`), 5 (`955abe2`),
> 6 (`3c2b3db`), 7 (`69ef6e6`), 8 (`18e1ef8`), **8a** (`63d17a7`, added: the PIN lockout), 9 (`c31ffb3`) and 10
> (docs, `7916cf5`) and 11 (final QA and security review) are done: **the code is built and waits for the user.**
> Next, in this order: (1) the user's answers to *Pending approvals* 1–4; (2) the look at the Settings page in
> `-windowed YES` (step 9's 👤 check); (3) step 2 at the TV with `build/probes/cec-listen` (rebuild it from step 1's
> line if `build/` was cleaned; if the source is gone too, step 1 runs again), then any change its gates ask for
> (`repeatsWhileHeld`, `listenInterval`, the L7 codes); (4) step 12, each outward action with a new yes (push
> `master`, the Dev build, the PR, the reply on issue #25: not drafted yet, it needs the TV results), one at a time (no parallel worktrees: see *Deviations*).
> Verify code steps with `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test`.

## Goal

With **Settings → Remote & Input → TV Remote → Use TV Remote** on, the TV's own remote drives MMTVL: the arrows,
Select, Back, Play/Pause, fast forward, rewind and channel up/down work on the home screen, in Live TV, YouTube and
Settings, and in other apps the same way the Siri Remote's buttons do. The buttons show in **Remote Buttons** as
"TV Remote Up" and so on, can be removed, and any other key the TV sends (colour keys, digits) can be learned with
*Add a Button*. When the TV is turned off with its own remote, MMTVL stops its playback and goes home. The setting is
**off by default** (user, 2026-12-16).

The request (issue #25, 2026-12-16): "Would you consider supporting the TV's remote for navigation (arrows, Select,
Back, Play/Pause) over the same CEC tunnel?" The reporter's findings came from reading the code and macOS without a
TV attached; this plan treats them as **unverified** until step 2.

## Out of scope

- **Sending anything new on the bus.** `CECFrame.allowed` is unchanged. MMTVL doesn't answer Menu Request, doesn't
  announce itself and doesn't Feature Abort; corercd keeps doing what macOS does. If step 2 shows a TV sends keys
  only after an answer MMTVL would have to send, that is a new decision for the user, not part of this plan.
- **Remotes of other CEC devices** (a receiver's remote passed on from address 5). Only frames from the TV (logical
  address 0) count (L4).
- **Long presses** (hold Select for Menu, as on the Siri Remote). TV remotes have menu keys; Select acts on press.
- **Volume and power defaults.** A TV handles its own volume and power keys; they get no default binding. They can
  be learned.
- **The Roku app.**
- **Turning the setting on by default.** A later decision, after it has run on several TVs.

## Research & findings

### What the code does today

1. **Nothing listens for incoming frames.** `CECTunnel` reads the RX side only inside `queryNow`
   (`MMTVL/AVControl/CEC/CECTunnel.swift:371-411`), while it waits up to 1 s for the reply to a frame MMTVL just
   sent. It reads the IRQ flags `0x3004` every 5 ms (`flagsPollMicroseconds`, :131) and RX info `0x3002` plus 3
   bytes of the RX buffer `0x3010` every second tick (:389-395). A frame that doesn't match the awaited reply is
   logged at debug level and dropped (:403). So the issue's "already reads incoming frames" is right, and "a small
   step" is right for decoding, but a continuous reader is new.
2. **One tunnel, one serial queue.** `private let cecLink = CECTunnel()` (`MMTVL/App/AppDelegate.swift:53`) is shared
   by `HDMICEC` (`setUpTV()`, :705-712) and `CECAudioSystem` (`setUpReceiver()`, :645-651). All work runs on
   `DispatchQueue(label: "dev.mmtvl.launcher.cec")` (`CECTunnel.swift:138`) through `onQueue` (:205); sends and
   queries block that queue with `usleep`. A listener must share the queue without blocking it.
3. **`check()` is too heavy to run per tick.** It reads `0x3000`, `0x3001`, `0x300E`, `0x300F` on every call and the
   revision once per opened device (:218-267). The listener keeps the device from a successful check and checks again
   only every few seconds or after a failed read.
4. **The write fence is in two places** and must stay as it is: `CECTunnel.writeAllowed` (:158-164) and
   `IOKitDPCDDevice.write` (:508-518). `CECTunnelTests.nothingIsEverWrittenToTheIRQFlags`
   (`MMTVLTests/CECTunnelTests.swift:375`) pins it. The listener makes **no write at all**.
5. **Hot-plug:** `DisplayHotplugMonitor` → `AppDelegate.observeDisplayHotplugs()` (:1304-1313) →
   `cec?.noteDisplayChange()` → `link.invalidate()` (`CECTunnel.swift:199-201`), which drops the device. No AVControl
   object is told about wake; a stale device shows as a failed read.
6. **The Siri Remote's path is the model to copy** (`MMTVL/Input/SiriRemote/SiriRemoteInput.swift`):
   - `handle(_:)` (:143-180): on a press, learning first (`inputRouter.capture(.siriRemote(button:))`, :173-176),
     then the binding (`inputRouter.bindings.binding(siriRemote:)`, :177), then the gesture state machine.
   - `route(_:isRepeat:)` (:296-311): volume commands go to `onVolume`, `.power` / `.powerMenu` to `onPower` (never
     on a repeat), everything else to `externalRouter.route(command, isRepeat:)`.
   - Repeats: `SiriRemoteTiming` (`SiriRemoteGestures.swift:4-16`): `repeatDelay` 0.45 s, `repeatInterval` 0.12 s,
     `tickInterval` 30 ms; the tick loop is `updateTicks()` (`SiriRemoteInput.swift:315-332`).
7. **`ExternalRouter`** (`MMTVL/Input/ExternalRouter.swift:4`, `route` at :36-50) decides, in order: end the screen
   saver; MMTVL in front → `dispatch(command, false, isRepeat)`; Home → `dispatch(.home, true, false)`; no
   Accessibility → `.needsAccessibility`; no key for the command → `.unmapped`; else `postExternal(key)`. The Siri
   Remote's instance is `AppDelegate.makeExternalRouter(inputRouter:)` (:743-756) and posts keys to other apps
   **without** the kiosk gate; the phone's (`MMTVL/RemoteServer/PhoneRemote.swift:353-373`) wraps `postExternal` in
   `AppDelegate.remoteInputGate()` (:887).
8. **Activity and idle come for free** through that path: `InputRouter.dispatch` → `onCommandDispatched` →
   `router.noteActivity()` (`AppDelegate.swift:240-243`), and `AppRouter.handle(_:isRepeat:)`
   (`MMTVL/Launcher/AppRouter.swift:873-886`) swallows a press that only wakes a dimmed screen.
9. **Triggers:** `InputBinding.Trigger` (`MMTVL/Input/InputBinding.swift:40-45`) has `key`, `media`, `controller`,
   `siriRemote`; Codable is synthesized (`{"siriRemote":{"button":"tv"}}`). Exhaustive switches that need the new
   case: `TriggerName.describe` (`MMTVL/Input/TriggerName.swift:7`) and `kind` (:24). "Always global" is enforced by
   `isSiriRemote` in `KeyBindings+Editing.swift:19-25` and :39-46, and Settings hides *Works in Other Apps* at
   `MMTVL/Settings/SettingsModel+Pages.swift:1225`.
10. **Defaults and migration:** `KeyBindings.defaultBindings` (`MMTVL/Input/KeyBindings.swift:19-67`),
    `currentRevision = 3` (:71), `migrated(fromRevision:)` (:95-109), `addingDefaults(for:where:)` (:75).
    `StoredBindings` (:169-217) decodes entry by entry, so an older build skips an unknown trigger kind (and copies
    the file to `.bak`) instead of calling the file corrupt. `AppDelegate.migrateBindings` (:535-552) saves both
    files and bumps `keyBindingsRevision`. Tests that name the revision: `KeyBindingsTests.currentRevisionIsThree`
    (:175), `currentRevisionMigratesToItself` (:359), `AppSettingsTests.freshSettingsHaveCurrentRevision` (:66).
11. **Settings:** `AppSettings` (`MMTVL/App/AppSettings.swift:2`) with property defaults and a tolerant
    `init(from:)` (:120; the newer form at :172-173). `SettingKey` (`MMTVL/Settings/SettingsTypes.swift:292`), the
    Siri Remote page `siriRemoteSections` (`SettingsModel+Pages.swift:1396-1427`), its entry row in
    `remoteInputSections` (:204-238), status through `SettingsEnvironment` (`siriRemoteStatus`, :100) and
    `StatusParts` (`SettingsModel.swift:247`). Live changes: `AppDelegate.applySettings` (:1437; the Siri Remote's
    start/stop at :1476-1483).
12. **"The TV turned off by itself" already has a shape:** `ReceiverPowerWatch`
    (`MMTVL/AVControl/ReceiverController.swift:713-760`): ignores an "off" within 30 s of MMTVL's own Power-off
    (`ownPowerOffWindow`), acts at most once in 60 s (`turnedOffInterval`, security L-1), and
    `turnedOffHandler(stopPlayback:goHome:)` is what AppDelegate runs (:826-832).
13. **Tests to build on:** `FakeDPCD` and `FakeCECTime` (`MMTVLTests/CECTunnelTests.swift:6-114`),
    `FakeCECLink` (`MMTVLTests/PowerControllerTests.swift:457`), `SiriRemoteInputTests`
    (`MMTVLTests/SiriRemoteGesturesTests.swift:451`), `ExternalRouterTests` (:201),
    `SettingsSiriRemoteTests`, `SettingsRemoteButtonsTests`.

### The tunnel's receive side (verified sources)

- Registers (Linux [`include/drm/display/drm_dp.h`](https://github.com/torvalds/linux/blob/master/include/drm/display/drm_dp.h),
  read 2026-12-16): `0x3002` RX_MESSAGE_INFO: bits 0–3 length − 1, bit 4 HPD state, bit 5 HPD lost, bit 6 acked,
  bit 7 ended. `0x3004` IRQ_FLAGS: bit 0 RX valid, bit 1 RX overflow. `0x3010…0x301F` the RX buffer. **There is no
  frame counter**: two identical frames in a row look the same in `0x3002` and `0x3010`; only the RX valid bit tells
  them apart, and macOS (DCP) clears it within about 10 ms (M7h, `CECTunnel.swift:130`).
- On the mini (M7h step 14b, 2026-11-08): tunneling is on and owned by corercd, mask `0x8010` (address 4 and
  broadcast), so the RX buffer holds frames addressed to 4 or to all. Reads need no root, entitlement or prompt. The
  RX buffer keeps the last frame (`04:90:00` was still there after the reply), which matches the issue's "the kernel
  doesn't appear to clear the RX buffer".
- Frame timing (CEC 1.4: start bit 4.5 ms, 2.4 ms per bit, 10 bits per byte): a 2-byte frame takes about 52 ms, a
  3-byte one about 76 ms. So two frames can't end less than about 50 ms apart, and a 25 ms poll sees every frame
  that differs from the one before it. Pressed (`04:44:<key>`) and Released (`04:45`) alternate, so a tap is always
  seen; only repeated identical Presseds of a held key can be missed.
- Keys: User Control Pressed `0x44` with a UI command code, Released `0x45`. Codes (Linux
  [`include/uapi/linux/cec.h`](https://github.com/torvalds/linux/blob/master/include/uapi/linux/cec.h)): Select
  `0x00`, Up `0x01`, Down `0x02`, Left `0x03`, Right `0x04`, Root Menu `0x09`, Setup Menu `0x0A`, Contents Menu
  `0x0B`, Favorite Menu `0x0C`, Back/Exit `0x0D`, Media Top Menu `0x10`, digits `0x20`–`0x29`, Dot `0x2A`, Enter
  `0x2B`, Clear `0x2C`, Channel Up `0x30`, Channel Down `0x31`, Previous Channel `0x32`, Display Information `0x35`,
  Page Up `0x37`, Page Down `0x38`, Power `0x40`, Volume Up/Down/Mute `0x41`–`0x43`, Play `0x44`, Stop `0x45`,
  Pause `0x46`, Record `0x47`, Rewind `0x48`, Fast Forward `0x49`, Skip Forward `0x4B`, Skip Backward `0x4C`, EPG
  `0x53`, Play Function `0x60`, Pause-Play Function `0x61`, Blue `0x71`, Red `0x72`, Green `0x73`, Yellow `0x74`,
  F5 `0x75`.
- Linux's own handling ([`cec-adap.c`](https://github.com/torvalds/linux/blob/master/drivers/media/cec/core/cec-adap.c),
  `CEC_MSG_USER_CONTROL_PRESSED`): ignores a broadcast Pressed/Released, and reports one key-down per Pressed frame.
- The TV's own remote broadcasts Standby when it turns the TV off (M7h probe 2: "The TV's own remote broadcasts
  standby, which takes both down"), i.e. `0F:36`.

### Unverified (step 2 answers each)

| | Question | How |
|---|---|---|
| A | Does the user's Panasonic (TC-P55VT50) send `04:44:<key>` to the Mac at all, and for which keys? VIERA Link may need the Mac chosen under *VIERA Link Control*, and the receiver sits between TV and Mac. | Probe, each key once |
| B | Does Released follow every press? While a key is held, does the TV repeat Pressed (how often), or send one Pressed and a Released at the end? | Probe timestamps |
| C | Does macOS do anything with these frames: a Feature Abort from corercd (the issue says no), or a key event delivered to apps (the issue says no)? Either changes the design. | corercd's log; MMTVL's "Unbound key" lines |
| D | What do about 80 DPCD reads a second cost: CPU, and any picture, sound or HDCP glitch over 30 minutes of playback? | Probe `--seconds 1800` with Live TV playing; `top`; mpv's Stats lines |
| E | Is `0F:36` seen when the TV is turned off with its remote? Does MMTVL's own `4F:36` show in the RX buffer? | Probe while pressing the TV's power, then the Siri Remote's Power |
| F | Are frames missed at 25 ms compared with 10 ms? | Probe at both intervals, counting presses |

Also unverified: the reporter's M3 Pro MacBook Pro. On the dev Mac in November the mask held no address
(`0x0000`), which `CECTunnel.check()` reports as not available; whether corercd claims one when a CEC TV is attached
is unknown.

## Design

### Decisions

- **D69 (master plan):** MMTVL may **listen** on the Mac's CEC tunnel, read-only, to use the TV's remote as an input
  source. It reads `0x3002`–`0x3004` and the RX buffer, never writes for it, sends no new frame, and still never
  enables tunneling, changes the mask, claims an address or clears a flag (D44's rules stand). Opt-in
  (`tvRemoteEnabled`, default off).
- **L1 — One listener inside `CECTunnel`,** on its queue, rescheduled with `queue.asyncAfter` (never a blocking
  loop), so sends and queries run between ticks. Frames `queryNow` sees and skips are handed to the same listener,
  so a key pressed during a 1 s query isn't lost.
- **L2 — 25 ms ticks, two reads each:** `0x3002` × 3 bytes (RX info, TX info, IRQ flags in one read) and `0x3010`
  × 4 bytes. A frame is new when RX info or those 4 bytes changed, or RX valid rose. Step 2 (D, F) may change the
  interval; it is one constant.
- **L3 — The frame in the buffer when listening starts, or when the device is reopened, is never delivered** (it is
  old).
- **L4 — Only the TV's frames count:** Pressed and Released from address 0 to address 4; Standby from address 0 to
  all or to 4. Everything else is ignored (debug log, hex only).
- **L5 — Holds are MMTVL's own:** a Pressed emits the command once; while the key is held, direction and channel
  commands repeat with the Siri Remote's timing (0.45 s, then every 0.12 s). The hold ends on Released, on another
  key, or after 8 s (a lost Released can't scroll forever). An identical Pressed seen again only keeps the hold
  alive. **If step 2 (B) shows the TV sends no Released**, `CECRemoteTiming.repeatsWhileHeld` is set to `false`:
  every Pressed seen is one command and nothing repeats.
- **L6 — The trigger carries the raw code:** `{"cec": {"code": 1}}`. Any key a TV sends can be learned; names come
  from a table ("TV Remote Up", "TV Remote Blue", "TV Remote Key 0x52").
- **L7 — Defaults** (revision 4; user, 2026-12-16: Root Menu is Home, else learn a key):

  | Code | Key | Command |
  |---|---|---|
  | `0x01`–`0x04` | Up, Down, Left, Right | `up`, `down`, `left`, `right` |
  | `0x00`, `0x2B` | Select, Enter | `select` |
  | `0x0D` | Back / Exit | `back` |
  | `0x09` | Root Menu | `home` |
  | `0x0A`, `0x0B` | Setup Menu, Contents Menu | `menu` |
  | `0x44`, `0x46`, `0x60`, `0x61` | Play, Pause, Play Function, Pause-Play | `playPause` |
  | `0x49`, `0x4B` | Fast Forward, Skip Forward | `fastForward` |
  | `0x48`, `0x4C` | Rewind, Skip Backward | `rewind` |
  | `0x30`, `0x37` | Channel Up, Page Up | `channelUp` |
  | `0x31`, `0x38` | Channel Down, Page Down | `channelDown` |

  Stop, the colour keys, digits, volume and power have none. Play and Pause are both the toggle, so Play while
  playing pauses.
- **L8 — `cec` bindings are always global,** like the Siri Remote's: the TV sends keys only while it shows the Mac,
  and another app may be in front.
- **L9 — Keys for other apps go through the kiosk gate** (`remoteInputGate()`, as the phone's do), because the
  source is a bus any HDMI device can write to, not a paired remote.
- **L10 — TV standby reuses `ReceiverPowerWatch`'s rules** (not within 30 s of MMTVL's own Power-off, at most once
  in 60 s) and its `turnedOffHandler`. It acts only while the setting is on.
- **L11 — Logs,** category `CEC`: notice for "TV remote: listening", "TV remote: stopped", "TV remote: HDMI-CEC not
  available" and "TV turned off with its own remote"; info for `Unbound TV remote key <name>` (how a user finds a
  key, like "Unbound key"); debug for each bound press and every ignored frame. Bound presses are never logged
  above debug (the PIN is entered with the arrows).
- **L12 — The probe is not committed** (M7h's weren't): source and binary live in `build/probes/` (gitignored);
  its results go into *Deviations & questions*.
- **L13 — Runs in kiosk and `-windowed` mode alike,** like the Siri Remote. MMTVL Dev gets the setting through the
  sync; only one variant runs at a time (D65).

### Files

| File | New | Responsibility |
|---|---|---|
| `MMTVL/AVControl/CEC/CECTunnel.swift` | | `CECListening`; the listen tick; `queryNow` hands skipped frames over |
| `MMTVL/AVControl/CEC/CECRemoteFrame.swift` | ✓ | Pure: bytes → `CECRemoteEvent`; `CECUICommand` names |
| `MMTVL/Input/CECRemote/CECKeyHold.swift` | ✓ | Pure hold and repeat state machine; `CECRemoteTiming` |
| `MMTVL/Input/CECRemote/CECRemoteInput.swift` | ✓ | Main actor: events → learning, binding, volume/power, `ExternalRouter`; status |
| `MMTVL/AVControl/CEC/TVStandbyWatch.swift` | ✓ | The 30 s / 60 s rules for a Standby from the TV |
| `MMTVL/Input/InputBinding.swift`, `TriggerName.swift`, `KeyBindings.swift`, `KeyBindings+Editing.swift` | | `Trigger.cec`, names, defaults, revision 4 |
| `MMTVL/App/AppSettings.swift`, `AppDelegate.swift` | | `tvRemoteEnabled`; set-up, start/stop, standby |
| `MMTVL/Settings/SettingsTypes.swift`, `SettingsEnvironment.swift`, `SettingsModel.swift`, `SettingsModel+Pages.swift` | | The TV Remote page |

### Types

```swift
// CECTunnel.swift
nonisolated enum CECListenState: Equatable, Sendable { case listening, notAvailable, noDisplay }

nonisolated protocol CECListening: AnyObject, Sendable {
    /// Starts (or replaces) the one listener. Both closures run on the tunnel's queue.
    func startListening(onFrame: @escaping @Sendable ([UInt8]) -> Void,
                        onState: @escaping @Sendable (CECListenState) -> Void)
    func stopListening()
}
extension CECTunnel: CECListening {}

// in CECTunnel
static let listenInterval: DispatchTimeInterval = .milliseconds(25)
static let listenRetryInterval: DispatchTimeInterval = .seconds(2)   // no display / not available
static let listenRecheckNanoseconds: UInt64 = 5_000_000_000          // check() again this often while listening
```

```swift
// CECRemoteFrame.swift
nonisolated enum CECRemoteEvent: Equatable, Sendable {
    case pressed(UInt8)   // UI command code
    case released
    case standby
}
nonisolated enum CECRemoteFrame {
    /// L4. nil for anything else. Pure.
    static func parse(_ bytes: [UInt8]) -> CECRemoteEvent?
}
nonisolated enum CECUICommand {
    /// "Up", "Blue", "Key 0x52". Pure.
    static func name(_ code: UInt8) -> String
}
```

```swift
// CECKeyHold.swift
nonisolated enum CECRemoteTiming {
    static let repeatDelay: TimeInterval = SiriRemoteTiming.repeatDelay
    static let repeatInterval: TimeInterval = SiriRemoteTiming.repeatInterval
    static let maxHold: TimeInterval = 8
    static let repeatsWhileHeld = true          // L5; step 2 (B) may set it false
    static let tickInterval: Duration = SiriRemoteTiming.tickInterval
}
nonisolated struct CECKeyHold: Sendable {
    struct Emit: Equatable { var command: RemoteCommand; var isRepeat: Bool }
    /// `command` nil = unbound: tracked (so its release is consumed), emits nothing.
    mutating func press(_ code: UInt8, command: RemoteCommand?, at now: TimeInterval) -> [Emit]
    mutating func release(at now: TimeInterval)
    mutating func tick(at now: TimeInterval) -> [Emit]
    mutating func cancel()
    var needsTicks: Bool { get }
    var heldCode: UInt8? { get }
}
```

Repeating commands: `up`, `down`, `left`, `right`, `channelUp`, `channelDown`. With `repeatsWhileHeld` false,
`press` emits on every call (a repeat of the held code as `isRepeat: true`) and `tick` emits nothing.

```swift
// CECRemoteInput.swift — main actor
enum CECRemoteStatus: Equatable { case off, listening, notAvailable, noDisplay }

final class CECRemoteInput {
    init(inputRouter: InputRouter, externalRouter: ExternalRouter, listener: any CECListening,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime })
    var onVolume: (VolumeAction) -> Void
    var onPower: (RemoteCommand) -> Void
    var onTVStandby: () -> Void
    var onStatusChange: () -> Void
    private(set) var status: CECRemoteStatus          // .off until start()
    private(set) var lastKey: (code: UInt8, at: TimeInterval)?
    func start()
    func stop()                                        // cancels the hold; status .off
    func handle(_ event: CECRemoteEvent)               // internal, for tests
}
```

`handle(.pressed(code))`, in the Siri Remote's order: record `lastKey`; if
`inputRouter.capture(.cec(code: code))` → remember the code as captured and return; look up
`inputRouter.bindings.binding(cec: code)?.command`; with none, log the unbound key (once per press, not per repeat);
feed `CECKeyHold.press`; route each `Emit`. `route`: volume commands → `onVolume`; `.power` / `.powerMenu` →
`onPower` when not a repeat; otherwise `externalRouter.route(command, isRepeat:)` (log `.needsAccessibility` once
per run). `handle(.released)` ends the hold. `handle(.standby)` cancels the hold and calls `onTVStandby`. The
listener's closures hop to the main actor with `Task { @MainActor in … }`, keeping frame order (one `AsyncStream`
consumed by one task, or a serial hop; never one unordered `Task` per frame).

```swift
// TVStandbyWatch.swift — main actor
final class TVStandbyWatch {
    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime })
    var onTurnedOff: () -> Void
    func noteOwnPowerOff()
    func standbySeen()        // ReceiverPowerWatch's two windows (reuse its constants)
}
```

### The listen tick (on the tunnel's queue)

1. Not listening → return (no reschedule).
2. No kept device, or 5 s since the last check: `check()`. No device → `onState(.noDisplay | .notAvailable)` when it
   changed, reschedule in 2 s, return. A device that is new since the last tick → read it once to prime the
   last-seen frame (L3), `onState(.listening)`.
3. Read `0x3002` × 3 and `0x3010` × 4. A failed read → drop the device (`self.device = nil`), reschedule in 25 ms
   (step 2 then reopens).
4. New frame (L2) → read the whole frame when its length is over 4 (`(info & 0xF) + 1` bytes, at most 16), remember
   it, call `onFrame(bytes)`.
5. Reschedule in 25 ms.

`invalidate()` already drops the device; the next tick reopens and primes. `queryNow`, where it logs "received …
while waiting for an answer", calls the same "remember and deliver" function, and when it returns it leaves the
last-seen frame equal to what is in the buffer, so the tick doesn't deliver the awaited reply as a new frame.

## Implementation steps

- [x] **1. Listen probe** `[implementer]` `[security]`: files: `build/probes/cec-listen.swift` (not committed, L12)
  - A single-file Swift command-line tool, read-only: copy `IOKitDPCD.open`'s matching
    (`CECTunnel.swift:456-479`) and the **read** call only. It must not `dlsym` `IODPDeviceWriteDPCD` or contain
    any write.
  - Arguments: `--seconds N` (default 60), `--interval-ms N` (default 25), `--flags` (also print RX-valid edges).
  - At start print DPCD `0x0000`, `0x3000`, `0x3001`, the mask and the current RX frame. Then loop as in *The
    listen tick* and print one line per new frame: milliseconds since start, the hex, and a decode for `44`, `45`,
    `36` and Feature Abort (`00`). At the end print frames seen, reads made, and reads per second.
  - Build: `mkdir -p build/probes && swiftc -O -o build/probes/cec-listen build/probes/cec-listen.swift`.
  - Done when: it builds; `grep -c -i 'write' build/probes/cec-listen.swift` shows no DPCD write code; on the dev
    Mac `build/probes/cec-listen --seconds 3` prints the registers or "no HDMI display" and exits 0.
- [ ] **2. Run the probe at the TV** `[human]` (with the orchestrator; needs the run's approval to copy the binary
  to the mini, *Decisions needed* 2)
  - Set-up: receiver at −75 dB; MMTVL on screen on the mini; `scp build/probes/cec-listen mm:/tmp/`; in a second
    shell `ssh mm "/usr/bin/log stream --predicate 'process == \"corercd\"' --info --debug"`, and in a third the
    MMTVL log stream from `CLAUDE.md`.
  - A: `ssh mm /tmp/cec-listen --seconds 120`; on the TV's remote press each of Up, Down, Left, Right, OK, Return,
    Exit, Menu, the colour keys, Play, Pause, Stop, FF, Rew, CH ±, a digit, once each, saying which. If nothing
    arrives, try the TV's VIERA Link menu (VIERA Link Control → the Mac / player) and HDMI-CEC settings, and note
    what was needed.
  - B: hold Down for 3 s; tap Down quickly 5 times.
  - C: read corercd's lines for the same presses (any Feature Abort, any "TX"), and MMTVL's log for "Unbound key"
    or focus moving on its own.
  - D: Live TV playing; `ssh mm /tmp/cec-listen --seconds 1800`; watch for picture or sound glitches;
    `ssh mm "top -l 3 -pid \$(pgrep cec-listen) -stats cpu"`; afterwards the mpv Stats lines (`CLAUDE.md`).
  - E: with the probe running, turn the TV off with its own remote, on again; then the Siri Remote's Power off and
    on.
  - F: `--interval-ms 10` and 20 taps; compare the count with a 25 ms run.
  - Record every answer in *Deviations & questions* with the raw lines (hex only). Then: set
    `CECRemoteTiming.repeatsWhileHeld` and `listenInterval` in this plan if B, D or F say so; correct L7 if a key
    sends another code. TV and receiver off when done; `ssh mm rm /tmp/cec-listen`.
  - **Gates:** A fails (no key frames) → *Decisions needed* 3. C shows macOS delivering keys itself or a Feature
    Abort that stops the TV sending → stop and ask. D shows a glitch → try 50 ms; still glitching → stop and ask.
  - Done when: A–F each have a recorded answer and the gates are passed or decided.
- [x] **3. `CECTunnel` listens** `[implementer]` `[security]`: files: `MMTVL/AVControl/CEC/CECTunnel.swift`,
  `MMTVLTests/CECTunnelTests.swift`
  - Add `CECListenState`, `CECListening`, the constants and the tick as designed (L1–L3). The tick takes its delay
    through a new injectable `schedule: @Sendable (DispatchTimeInterval, @escaping @Sendable () -> Void) -> Void`
    on `CECTunnel.init` (default `queue.asyncAfter`), so tests drive ticks by hand. Don't change `CECLink`, the
    write fence, `sendNow`, or what `queryNow` returns.
  - Extend `FakeDPCD` with `func receive(_ bytes: [UInt8], edge: Bool)` (sets `0x3010…`, `0x3002`, and RX valid).
  - Tests (suite `CECTunnelListenTests`): `aNewFrameIsDeliveredOnce`; `theFrameAlreadyInTheBufferIsNeverDelivered`;
    `anIdenticalFrameIsDeliveredOnlyOnAnRXValidEdge`; `pressedThenReleasedBothArrive`;
    `listeningWritesNothing` (`writes.isEmpty` after 100 ticks and frames);
    `noDisplayReportsStateAndRetries`; `aFailedReadReopensAndPrimesWithoutDelivering`;
    `invalidateReopensAndPrimes`; `stopListeningEndsTheTicks`; `aFrameSkippedByAQueryReachesTheListener`;
    `theAwaitedReplyIsNotDeliveredAfterTheQuery`; `aLongFrameIsReadWhole`; `checkRunsAtMostEveryFiveSeconds`
    (count reads of `0x3000`).
  - Done when: the full test suite passes, with `CECTunnelTests` unchanged and green.
- [x] **4. Frames to events** `[implementer]`: files: `MMTVL/AVControl/CEC/CECRemoteFrame.swift` (new),
  `MMTVLTests/CECRemoteFrameTests.swift` (new)
  - `parse`: `[0x04, 0x44, code, …]` → `.pressed(code)`; `[0x04, 0x45]` → `.released`; `[0x0F, 0x36]` and
    `[0x04, 0x36]` → `.standby`; anything else nil (other initiators, a broadcast Pressed, a Pressed without an
    operand, longer than 16 bytes, empty).
  - `CECUICommand.name` for every code listed under *Research*; others "Key 0x%02X".
  - Tests: one per rule above, plus `everyDefaultCodeHasAName` and a loop over all 256 first operands that never
    traps.
  - Done when: the suite passes.
- [x] **5. The `cec` trigger, defaults, revision 4** `[implementer]`: files: `MMTVL/Input/InputBinding.swift`,
  `TriggerName.swift`, `KeyBindings.swift`, `KeyBindings+Editing.swift`,
  `MMTVL/Settings/SettingsModel+Pages.swift` (:1225 only), `MMTVLTests/KeyBindingsTests.swift`,
  `KeyBindingsEditingTests.swift`, `AppSettingsTests.swift`
  - `case cec(code: UInt8)`; `var isCEC: Bool`; a shared `var isAlwaysGlobal: Bool { isSiriRemote || isCEC }` used
    at the three places finding 9 names. `TriggerName.describe` → "TV Remote " + `CECUICommand.name`; `kind` →
    "TV Remote".
  - `KeyBindings`: `func binding(cec code: UInt8) -> InputBinding?`; the L7 table as `cecDefaults` appended to
    `defaultBindings` (all `isGlobal: true`); `addingCECDefaults()` through `addingDefaults(for:where:)`;
    `currentRevision = 4`; `migrated(fromRevision:)` adds the CEC defaults when `revision < 4`, and adds none for a
    trigger the file already has.
  - Tests: `cecTriggerJSONRoundTrips` (`{"cec":{"code":1}}`); `cecDefaults` (the whole L7 table; no volume, power,
    Stop or colour key); `revision3GetsTheCECDefaultsAndNothingElseChanges`; `revision1GetsAllMigrations`;
    `currentRevisionIsFour` (rename); `addingACECButtonIsGlobal`; `cecBindingsStayGlobal`;
    `aFileWithACECEntryFromANewerBuildIsntCorrupt` stays true for an out-of-range code (`{"cec":{"code":999}}`
    skipped). Update `freshSettingsHaveCurrentRevision` to 4.
  - Done when: the suite passes; `RokuParityTests` untouched.
- [x] **6. `CECKeyHold` and `CECRemoteInput`** `[implementer]` `[security]`: files:
  `MMTVL/Input/CECRemote/CECKeyHold.swift`, `CECRemoteInput.swift` (new),
  `MMTVLTests/CECKeyHoldTests.swift`, `CECRemoteInputTests.swift` (new)
  - As designed (L5, L11). The tick loop copies `SiriRemoteInput.updateTicks()`.
  - Tests, hold: `aTapEmitsOnce`; `aHeldDirectionRepeatsAfterTheDelay`; `selectAndBackNeverRepeat`;
    `releaseStopsRepeats`; `anotherKeyEndsTheFirstHold`; `anIdenticalPressedKeepsTheHoldAndEmitsNothing`;
    `aHoldEndsAfterEightSeconds`; `anUnboundKeyEmitsNothing`.
  - Tests, input (a fake `CECListening`, a recording `ExternalRouter`): `learningTakesThePressFirst` (and its
    release does nothing); `aBoundKeyRoutesItsCommand`; `volumeGoesToOnVolume`; `powerNeverRepeats`;
    `standbyCancelsTheHoldAndCallsOnTVStandby`; `stopCancelsTheHold`; `statusFollowsTheListener`;
    `framesKeepTheirOrder` (Pressed, Released, Pressed delivered from the queue in a burst give two commands).
  - Done when: the suite passes.
- [x] **7. Wire it up** `[implementer]` `[security]`: files: `MMTVL/App/AppSettings.swift`, `AppDelegate.swift`,
  `MMTVL/Settings/SettingsTypes.swift` (`SettingKey.tvRemoteEnabled` + key path),
  `MMTVLTests/AppSettingsTests.swift`
  - `var tvRemoteEnabled = false`, decoded with the tolerant form (`AppSettings.swift:172-173`).
  - `AppDelegate.setUpTVRemote(inputRouter:)` next to `setUpSiriRemote` (:570-610): a `CECRemoteInput` on
    `cecLink`; `onVolume` → `performVolume`; `onPower` → `powerMenuPresenter?.handle`; an `ExternalRouter` from
    `makeExternalRouter`, changed to take `source: String` (for the screen saver's "by" text: "Siri Remote" /
    "TV remote") and `gated: Bool` (L9: `postExternal` wrapped as in `PhoneRemote.swift:353-373`; the Siri
    Remote passes `false`, unchanged). Start when the setting is on; `applySettings` (:1476-1483) starts and
    stops on a change; `stop()` at termination (:529).
  - Tests: `tvRemoteEnabledDefaultsOffAndRoundTrips`, `aNonBooleanTvRemoteEnabledReadsAsOff`.
  - Done when: the suite passes; with the setting off (the default) `log stream` shows no "TV remote:" line and
    the app makes no DPCD read beyond today's (check: no `startListening` call when off, by test or by reading).
- [x] **8. TV standby** `[implementer]`: files: `MMTVL/AVControl/CEC/TVStandbyWatch.swift` (new),
  `MMTVL/App/AppDelegate.swift`, `MMTVLTests/TVStandbyWatchTests.swift` (new)
  - `power.onPowerOff` (:819-826) also calls `tvStandbyWatch.noteOwnPowerOff()`;
    `tvRemote.onTVStandby = { tvStandbyWatch.standbySeen() }`; `onTurnedOff` runs
    `ReceiverPowerWatch.turnedOffHandler(stopPlayback:goHome:)` with the same closures as :826-832. Log (notice,
    category `CEC`): "TV turned off with its own remote; stopping playback and going home".
  - Tests: `aStandbyGoesHomeOnce`; `aStandbyWithin30SecondsOfOwnPowerOffIsIgnored`;
    `aSecondStandbyWithin60SecondsIsIgnored`.
  - Done when: the suite passes.
- [x] **8a. The PIN lockout escalates** `[implementer]` `[security]` (added 2026-12-16 from step 6's security
  review; pending approval 3): files: `MMTVL/PIN/PINFlow.swift`, its tests
  - Why: CEC has no sender authentication. With Use TV Remote on, any HDMI device can forge the TV's key frames, also
    while the TV shows another input or is off, and try PINs with the arrows and Select. The lockout is a flat 5
    wrong PINs per 60 s, in memory: a 4-digit PIN falls in about 17 h on average. (A USB keyboard on the mini can do
    the same today; CEC adds reach from a device that is only plugged into the receiver.)
  - Change: each further round of wrong PINs locks for longer (60 s, 5 min, 15 min, then 1 h each time), for every
    input source; a correct PIN resets it. In memory, as today. The lockout's text on screen follows the time.
  - Tests: the first round is unchanged (60 s); 20 wrong PINs leave entry locked for at least 15 min; a correct PIN
    resets to 60 s; the existing PIN tests stay green.
  - Done when: the suite passes.
- [x] **9. Settings → Remote & Input → TV Remote** `[implementer]`: files:
  `MMTVL/Settings/SettingsTypes.swift` (page `.tvRemote`, `TVRemoteSettingsStatus`), `SettingsEnvironment.swift`
  (`tvRemoteStatus`), `SettingsModel.swift` (`StatusParts.tvRemote`, refresh), `SettingsModel+Pages.swift`,
  `AppDelegate.swift` (the environment hook; `onStatusChange` → `scheduleSettingsRefresh`),
  `MMTVLTests/SettingsTVRemoteTests.swift` (new), `SettingsRemoteButtonsTests.swift`
  - Entry row "TV Remote" in `remoteInputSections` after Siri Remote; value "On" / "Off".
  - Page rows: **Use TV Remote** (toggle; description "Use the TV's own remote for the arrows, Select, Back and
    Play/Pause, over HDMI-CEC. HDMI-CEC must be on in the TV's settings."); when on: **Status** (info:
    "Listening", "HDMI-CEC Not Available", "No HDMI Display") and **Last Button** (info: the key's name and "just
    now" / "N s ago" / "N min ago", or "None Yet"; description "Press a button on the TV's remote. If nothing
    shows here, the TV isn't sending its buttons to the Mac."). Footer: "MMTVL only listens: it shares the Mac's
    HDMI-CEC with macOS."
  - The learn prompt (`SettingsModel+Pages.swift:1253-1258`) says "On a remote, a keyboard or a game
    controller"; binding rows show "TV Remote Up" with kind "TV Remote" and no *Works in Other Apps* row.
  - Tests: `theTVRemoteRowShowsOnRemoteAndInput`; `offShowsOnlyTheToggle`; `onShowsStatusAndLastButton` (each
    status string); `aLearnedCECButtonIsConfirmedByName` ("Use TV Remote Blue for Home?");
    `aCECBindingRowHasNoWorksInOtherAppsRow`.
  - Done when: the suite passes (`CanvasLengthSourceTests` included), and in `-windowed YES` the page shows, the
    toggle saves `tvRemoteEnabled` to `settings.json`, and Status reads "No HDMI Display" or "HDMI-CEC Not
    Available" on the dev Mac.
- [x] **10. Docs** `[doc]`: files: `CLAUDE.md`, `README.md`, `docs/plans/MASTER_PLAN.md`
  - `CLAUDE.md`: a **TV remote (M23, D69)** paragraph after *Receiver & TV* (what is read, that nothing is
    written, L4, L5, L9, the standby rule, the log lines); `tvRemoteEnabled` in the `settings.json` list; the
    `cec` trigger and `keyBindingsRevision` 4 in the `key-bindings.json` paragraph; "Unbound TV remote key" next
    to the "find a new remote's key codes" line; a `log stream` line for category `CEC` at debug level.
  - README: one line under the remotes it lists, with "off by default" and "depends on the TV".
  - Master plan: M23's row, and D69 if the wording changed during the run.
  - Done when: `git diff` shows only those files; no address, MAC or host name in them.
- [x] **11. Final QA and security review** `[qa]` `[security]`
  - QA: the full suite, quoted result line; the default-off path makes no listener; a Debug run in `-windowed YES`.
  - Security review (threshold: medium and above block): the listener is read-only (no new write path, fence
    untouched, `CECFrame.allowed` untouched); input injection from the bus (L4, L9, the standby throttle, nothing
    above debug logs a bound key); the parser on hostile bytes.
  - Done when: PASS, and no finding at medium or above is open.
- [ ] **12. Dev build on the mini, TV checks, close-out** `[human]` `[release]` (each outward action needs its
  approval, *Decisions needed* 4–6)
  - Merge `master` into the branch; `scripts/release.sh --dev` (the user, in Terminal);
    `scripts/deploy-mm.sh --dev`; commit "Build N (Dev)".
  - At the TV, with Use TV Remote on in Dev (receiver at −75 dB):
    1. Home screen: arrows, OK, Back; hold Right along a row (repeats, stops on release).
    2. Live TV: OK shows the banner, Back opens the guide, CH ± zaps, hold Down in the guide, Play/Pause.
    3. Root Menu (or the learned key) goes Home from Live TV and from Plex HTPC.
    4. Remote Buttons → Home → Add a Button → the blue key: "Use TV Remote Blue for Home?"; it works; remove it.
    5. Plex HTPC in front: arrows and OK reach Plex.
    6. A dimmed still screen: the first press only wakes.
    7. TV off with its own remote while Live TV plays: on again, MMTVL is on its home screen, nothing playing.
    8. The Siri Remote's Power off and on: no extra trip home, and no key acts while the TV is off.
    9. The Siri Remote and the phone still work; 30 minutes of Live TV with the setting on: no glitch;
       `log show … category == "CEC"` shows "TV remote: listening" and no fault.
    10. Setting off: "TV remote: stopped"; the TV's remote does nothing.
  - Then `scripts/deploy-mm.sh --switch prod`; TV and receiver off.
  - Close-out: PR to `master`, watch CI, squash-merge on the user's yes; reply on issue #25 (the user's wording or
    approval); master plan M23 → Done; `git mv` this plan to `docs/plans/archive/`.
  - Done when: the ten checks are recorded here, and the PR is read back merged (`gh pr view`).

## Tests

New suites: `CECTunnelListenTests`, `CECRemoteFrameTests`, `CECKeyHoldTests`, `CECRemoteInputTests`,
`TVStandbyWatchTests`, `SettingsTVRemoteTests`; additions to `KeyBindingsTests`, `KeyBindingsEditingTests`,
`AppSettingsTests`, `SettingsRemoteButtonsTests`. Nothing in them touches IOKit.

```sh
xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test
xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test -only-testing:MMTVLTests/CECTunnelListenTests
```

## Manual verification

- Dev Mac (`-windowed YES`): step 9's page; the setting off makes no listener.
- The TV: step 2 (the probe, one sitting) and step 12 (one Dev build, one sitting).

## Risks & fallbacks

| Risk | Signal | Fallback |
|---|---|---|
| The user's Panasonic doesn't pass its remote to the Mac | Step 2 A: no `04:44` frames | *Decisions needed* 3 |
| macOS starts handling these keys itself (now or in an update) | Step 2 C; later, double moves | Stop and ask; the setting is off by default, and users can turn it off |
| Continuous DPCD reads disturb the link | Step 2 D: glitches, HDCP failures, CPU | 50 ms ticks; then stop and ask |
| A TV sends no Released | Step 2 B | `repeatsWhileHeld = false` (L5) |
| A lost Released | A key scrolls on | The 8 s cap; any other frame ends the hold |
| corercd doesn't hold address 4 on some Macs or TVs | Status "HDMI-CEC Not Available" | As today for CEC power: MMTVL never claims an address |
| A TV wants Menu Status or a vendor answer before it sends keys | Works on some TVs only | Out of scope; a new decision (it would add a frame to send) |
| A rollback to an older build rewrites `key-bindings.json` without the `cec` entries | No TV-remote buttons after updating again | Restore Default Buttons, or learn them; the older build keeps a `.bak` |
| A hostile HDMI device injects keys or Standby | — | L4, L9, the 60 s standby rule; opt-in |
| A private IOKit signature changes in a macOS update | Reads fail | The revision check and "not available"; no write is involved |

## Decisions needed from the user

Asked once at the start of the run; the recommended answer is first. **All answered 2026-12-16** (the
`/orchestrate-plan` run's start).

1. ~~**Branch and PR:** one branch (`worktree-m23-cec-remote`), commits per step, one PR at step 12, squash-merged
   on green after your yes. (Or: a PR per step.)~~ **Answer:** one branch, commits per step; **no push and no PR in
   this run**. The PR comes at step 12, after the Dev build and the TV checks, with a new yes.
2. ~~**The probe on the mini (step 2):** copy the read-only probe binary to the mini's `/tmp` and run it over SSH,
   with you at the TV; it is ad-hoc signed, not notarized, and is not MMTVL.~~ **Answer:** yes, copy to `/tmp` over
   SSH, when the user is at the TV (not during this run).
3. ~~**If your TV sends no keys (gate A):** build it anyway behind the default-off setting, …~~ **Answer:** build it
   anyway, verify what can be verified, ask the reporter to test.
4. ~~**Dev build at step 12:**~~ **Answer:** none in this run; asked again at step 12.
5. ~~**Replying on issue #25:**~~ **Answer:** the run drafts the comment at close-out; nothing is posted until the
   user approves the text.
6. ~~**Release:**~~ **Answer:** none; M23 ships with the next production release.

Run questions (2026-12-16):

- **Step 2 timing:** *build ahead, probe later.* The run builds step 1, then steps 3–9 on the plan's current
  assumptions (25 ms ticks, the TV sends Released, the L7 codes), overriding "nothing after step 2 is built until
  gates A–C are recorded". Step 2 stays 👤; if its results differ, the constants or the L7 table change afterwards.
- **Parallel groups:** step 3 (only `CECTunnel.swift` and its tests) in its own git worktree, beside steps 4 → 5 in
  this tree (5 uses `CECUICommand.name` from 4). Merge order 4, 5, 3, each re-tested here. Steps 6, 7, 8, 9 in
  order: each builds on the one before, and 7–9 share `AppDelegate.swift`.
- **Local `master` is 16 commits ahead of `origin/master`** (M18 plan commits from another session): not pushed by
  this run; it is pushed before M23's PR is opened, with a yes then.
- **This run ends after step 11.** Step 12 (Dev build, TV checks, PR, the issue reply's posting, close-out) waits
  for the user.

## Deviations & questions

Executors append here: the date, the step, what happened, what is needed.

- **2026-12-16, run set-up — the parallel group was dropped.** The step 3 agent's isolated worktree was cut from
  `origin/master` (without this plan), the session's guard refuses git commands aimed at another worktree, and the
  harness removed the worktree after the agent's first hand-back. Steps 3, 4, 5 run in order in this tree instead.
  Nothing needed.
- **2026-12-16, step 1 — done.** `build/probes/cec-listen` (read-only: only `IODPDeviceCreateWithService` and
  `IODPDeviceReadDPCD` are looked up; `grep -ci write` on the source is 0). On the dev Mac it prints "no HDMI
  display" and exits 0, so **its loop has never run**: step 2 is its first real run. Notes for step 2:
  - With no display at start it exits at once, so the TV must already show the Mac when it starts.
  - Run it at the default 25 ms (and 10 ms only for gate F); `--interval-ms 1` would mean ~2000 AUX reads a second.
  - It prints **every** frame on the bus, including other devices' OSD Name / vendor / physical-address frames.
    Paste only the TV's key and standby frames and the counts into this plan, never raw dumps of name frames.
  - Unverified (security low 4): that reading `0x3002`–`0x3004` and `0x3010` has no side effect on the IRQ flags.
    Check at the TV: with the probe running, MMTVL's Test TV / a CEC query still gets its reply.
  - QA minors, not fixed: Ctrl-C can take up to 2 s during the no-display retry; the probe prints the converter's
    BranchDeviceID (a chip tag, not a serial).

- **2026-12-16, step 3 — done, 2266 tests pass.** QA PASS; security: nothing at medium or above. Beyond the plan
  (none changes behaviour for existing callers): an `opens` counter in `check()` (how a reopen is noticed);
  `listenCompareBytes`; `waitForQueue()` for tests; ticks hold the tunnel weakly; RX info is compared without the
  HPD bits (`& 0xCF`), so an HPD change alone doesn't deliver the old frame again; while listening, `queryNow` polls
  the listener once before it sends (reads only) and re-syncs after. Fixed after review: a test for a replaced
  listener (`replacingTheListenerLeavesOneTickChain`); the back-off below (`persistentReadFailuresBackOff`); the
  `CECListening` doc says the closures must return at once. Known and left: a key landing in the microseconds
  between a query's reply and its re-sync read is lost (QA minor, inherent in the design).
  - **Deviation from "The listen tick" step 3 (pending approval 1):** the first failed read is retried in 25 ms as
    planned; from the second failure in a row the retry is every 2 s (`listenRetryInterval`) until a read works.
    Without it a broken tunnel meant an IOKit open 40 times a second.
  - For steps 6 and 8 (security lows): hop off the tunnel's queue at once and hold no strong tunnel reference in the
    closures; a spoofed 40-frames-a-second stream must stay bounded by the hold machine and `TVStandbyWatch`.
- **2026-12-16, step 4 — done, 2284 tests pass.** QA PASS, no findings. **Deviation (pending approval 2):** Released
  and Standby ignore bytes after the opcode (`04:45:xx` → released), as Pressed does; the plan writes them as exactly
  2 bytes. Reason: CEC followers ignore extra operands, and a dropped padded Released would leave a hold running to
  the 8 s cap. Pinned by `releasedAndStandbyIgnoreExtraBytes`.
- **2026-12-16, step 5 — done, 2290 tests pass.** QA PASS. Mechanical: `SettingsRemoteButtonsTests.swift` (it counts
  the default buttons) and `CECRemoteFrameTests.everyDefaultCodeHasAName` (now reads `cecDefaults`) changed though
  the step doesn't name them; the revision < 2 migration leaves CEC triggers out of its own step so a revision-1
  file gets them last, in order. Notes: a TV-remote button now counts as "another button" for the
  last-arrow/Select/Back rule, as a Siri Remote button does. **Question, kept to the plan:** after a switch to a
  pre-M23 build and back, the `cec` entries are gone and revision 4 never adds them again (the *Risks* row:
  Restore Default Buttons, or learn them). The implementer's alternative: a `hasCECBindings` restore at launch like
  `restoreSiriRemoteBindings` (it would also give the defaults back to someone who removed every TV-remote button).
  Not built; for the user to choose.
- **2026-12-16, step 6 — done, 2313 tests pass (`3c2b3db`).** QA PASS (run 5 times, no flakiness). Security: nothing
  at medium or above in the diff. Beyond the plan's API: `CECKeyHold.init(repeatsWhileHeld:)` and `holds(_:at:)`;
  `CECRemoteInput.init` takes `repeatsWhileHeld:` and `capture:` (defaults; a test seam, since `InputRouter.capture`
  reads `NSApp.isActive`); the frame stream keeps the newest 64 messages (a dropped Released ends at 8 s); a
  captured (learned) press cancels the hold and its repeats and Released are swallowed. As built, per L5: an
  identical Pressed restarts the 8 s count. Fixed after review: an unbound **digit** key is logged as "Unbound TV
  remote key (a digit)", so a PIN typed on the TV remote's number pad isn't in the log.
  - **Security medium, for the feature (→ step 8a, pending approval 3):** forged frames can try PINs unattended.
  - **Security lows, not fixed, for the user:** (a) if step 2 sets `repeatsWhileHeld` false (no Released from the
    TV), a just-learned key stays swallowed until another key is pressed: clear `capturedCode` when learning ends
    before flipping the flag; (b) a device repeating an identical Pressed every 7 s keeps a hold going forever (an
    absolute cap, e.g. 30 s from the first Pressed, is one line); (c) if the user *learns* volume or power on the TV
    remote, forged frames can raise the serial receiver to `receiverMaxDB` or toggle power (neither is a default);
    (d) both hold modes top out at the bus's own rate, about 10 commands a second.
  - For step 7: build the TV remote's `ExternalRouter` gated (L9); nothing calls `startListening` while the setting
    is off; `stop()` on a setting change and at termination (the object has no `deinit` clean-up). For step 8:
    every forged Standby reaches `onTVStandby`; the 30 s / 60 s rules bound it.
- **2026-12-16, step 7 — done, 2321 tests pass (`69ef6e6`).** QA PASS; security: nothing at medium or above.
  Mechanical: `onPower` is set in `setUpPower` (the presenter exists only there), as the Siri Remote's is; a new
  `MMTVLTests/TVRemoteWiringTests.swift` and two static helpers on AppDelegate (`applyTVRemoteSetting`,
  `externalPoster`) pin "off → never `startListening`" and "the gated router posts nothing when the gate refuses".
  Hot-plug needed no code: `HDMICEC.noteDisplayChange()` invalidates the shared tunnel whatever `tvBrand` is.
  **Lows, not fixed, for the user:** a key the kiosk gate blocks gives no toast (the phone shows one) and the
  router still reports it as posted; no test pins that the real wiring passes `gated: true` for the TV remote
  (the helpers are tested, the two call sites only read); the gate closure fails open if the app delegate were
  gone (as the phone's does).
- **2026-12-16, step 8 — done, 2325 tests pass (`18e1ef8`).** QA PASS. A fourth test, `aFloodOfStandbysActsOnce`
  (100 forged Standbys → one action). Every sender of MMTVL's own CEC Standby goes through
  `PowerController.runOff`, which calls `onPowerOff` first, so `noteOwnPowerOff()` covers them; MMTVL's own `4F:36`
  never parses as the TV's. As built, accepted: the shared handler also logs its "Power: the receiver turned off…"
  notice and goes home with reason "receiverOff" (the CEC notice comes just before it); when the TV's Standby and a
  receiver's own power-off both arrive, both watches may act (each has its own 60 s limit), which is harmless
  (the second run finds MMTVL already home).
- **2026-12-16, step 8a — done, 2332 tests pass (`63d17a7`).** QA PASS. The lockout was already one shared state
  (`AppRouter.pinLockout`, copied into every PIN screen and back), so every prompt and every input source share the
  escalation; only a correct PIN (or a relaunch) resets it; no decay. `PINEntryModel.swift` changed too (the text:
  "… in N s." up to 60 s as before, "… in N min." above, rounded up). `recordFailure` now ignores tries while
  locked (the screen already refused them). No existing test changed. QA minor, as before this change: the lock
  text has no live countdown; it updates on the next key press, which is more noticeable with an hour's lock.
- **2026-12-16, step 9 — done, 2339 tests pass (`c31ffb3`).** QA PASS on tests and reading. **Not verified on
  screen:** neither the implementer nor QA could capture or drive the windowed app from their tools, so "the page
  shows, the toggle saves, Status reads No HDMI Display" rests on the model tests, the `-settingsDemo
  "remoteInput/tvRemote"` launch without errors, and the log line "TV remote: no HDMI display" from a windowed run
  with the setting on. The user's look is in the final checklist. Beyond the plan: `CECRemoteInput.onStatusChange`
  now also fires once per new press (so Last Button updates while the page is open); the Last Button's time is the
  row's detail ("just now" under 5 s, "N s ago", "N min ago") and doesn't count up until the next press or status
  change; an entry-row description ("Use the TV's own remote over HDMI-CEC."); a Debug `-settingsDemo` route;
  `SettingsModelTests`, `SettingsSiriRemoteTests` and `SettingsTestSupport` follow the new row. **Deviation
  (pending approval 4):** Status reads "Starting…" between turning the setting on and the listener's first report
  (the plan has no string for that moment). During the check the implementer set `tvRemoteEnabled` by hand in the
  dev Mac's `settings.json` (with a backup, restored); it is `false` now, and that Mac's `key-bindings.json` is at
  revision 4.
- **2026-12-16, step 10 — done.** `CLAUDE.md` (the TV remote paragraph, `tvRemoteEnabled`, the `cec` trigger and
  revision 4, the log line), README (one line), master plan (D69: what was built, and D20's escalating lockout).
- **2026-12-16, step 11 — done.** Final QA PASS over `85f1cf4...HEAD`: "✔ Test run with 2339 tests in 202 suites
  passed"; the Staging (MMTVL Dev) configuration builds; `test_variant.sh` 143, `test_release_checks.sh` 72,
  `test_make_appcast.sh` 50 checks passed; a windowed Debug run with the default settings logged no CEC line at
  launch or quit; nothing under `roku/`, `scripts/` or the Xcode project changed. Security review: nothing at
  medium or above; gitleaks "20 commits scanned … no leaks found". Done about the findings: `CLAUDE.md`'s log
  comment now lists every notice and info line; the lockout's cost to the owner and "any HDMI device can press
  these buttons" are written in `CLAUDE.md` and the README (security lows L-A, L-B). **Left for the user:** the
  Settings page's own description doesn't carry that warning (a planned string; one sentence if wanted); Last
  Button and learning accept forged frames like real ones (L-C); and the lows listed under steps 6 and 7.
  **Not verified by anyone:** the TV Remote page on screen (no agent could capture or drive the window), and
  everything that needs the TV (steps 2 and 12).
- **2026-12-16, step 12 (start) — Dev build 60 on the mini.** With the user's yes each time: `master` pushed
  (gitleaks: 16 commits, no leaks) and merged into this branch (`e7680ae`); the user ran `release.sh --dev`
  (`MMTVL-Dev-1.4.1-build60.zip`, stapled, notarized, built at `e7680ae`); `deploy-mm.sh --dev` installed it, the
  sync reported ok with no failed entry; "Build 60 (Dev)" is `45f7e9d` on this branch and **must reach `master`
  before any other build**.
- **2026-12-16, step 2 — the probe at the TV (TC-P55VT50, through the receiver), hex only.**
  - **Set-up found:** tunneling on, mask `0x8010`; about 68 reads a second at 25 ms. The Mac sits behind the
    receiver (the receiver is the TV's input; the Mac is one of the receiver's inputs).
  - **A — yes, once the TV selects the Mac's own path.** First run: no key frame at all; the TV only announced
    itself (`0F:82:00:00`) and set its stream path to the receiver. After the receiver broadcast a routing change to
    the Mac's input, the TV sent Set Stream Path for the Mac's address, **corercd answered by itself** (TX Image View
    On, Active Source, Menu Status `00`), and from then on keys arrived as `04:44:<code>` / `04:45`. Codes seen:
    Up `01`, Down `02`, Left `03`, Right `04`, OK `00`, **Return `0D`**, **Exit `2C`** (Clear), Red `72`, Green `73`,
    Yellow `74`, Blue `71`, Play `44`, Pause `46`, Stop `45`, FF `49`, Rew `48`, CH+ `30`, CH− `31`, digit 5 `25`.
    **Menu sent nothing** (the TV keeps it). So L7 fits this TV except that it has **no Root Menu key: Home needs a
    learned key** (the user's 2026-12-16 choice; Exit `2C` and the colour keys are free).
  - **B — Released follows every press** (57–350 ms after a tap). While a key is held the TV repeats Pressed about
    every 400 ms (corercd's log: 6 in 2 s) and sends Released at the end; the probe saw only 1–2 of those identical
    Presseds per hold, as predicted. `repeatsWhileHeld` stays `true`. Consequence: a hold longer than about 8 s may
    stop repeating (the cap counts from the last Pressed *seen*).
  - **C — macOS neither answers nor acts on the keys.** corercd logs each one ("RX: TV -> Playback Device 1: <User
    Control Pressed> …") and sends nothing back (no Feature Abort, no TX after a key). MMTVL Dev (setting off)
    logged no "Unbound key" for the colour or digit keys, so no key event reached the app (the user's eyes: to
    confirm nothing moved on screen). corercd saw every frame while the probe ran, so the probe's reads take
    nothing from macOS (step 1's unverified low 4: holds).
  - **F — no tap missed at 25 ms:** 5 of 5 quick taps, twice. The 10 ms run isn't needed; `listenInterval` stays.
  - Also seen: once, a frame read mid-reception (`04:44` without its operand, the whole `04:44:45` 31 ms later).
    `CECRemoteFrame` drops the short one and the listener delivers the whole one (RX info changed), so nothing to
    change.
  - **D and E** (30 minutes of Live TV with the listener on; the TV's own power-off) are taken with Dev build 60
    and the setting on (step 12's checks 7 and 9).
- **2026-12-16, step 12 — TV checks on Dev build 60 (the user at the TV; setting on, Status "Listening").**
  - Check 4: Home learned on **Exit** (`2C`, "TV Remote Clear"); works. Checks 1, 2, 3, 5: good (home screen, Live
    TV keys, Home from Live TV and Plex, arrows and OK in Plex HTPC). The Siri Remote and the phone still work
    (first half of check 9). Check 8 (the Siri Remote's Power off and on): good.
  - Check 7 (TV off with its own remote during Live TV): MMTVL logged "TV turned off with its own remote; stopping
    playback and going home" and was on its home screen after the TV's remote turned things on again. Gate **E:
    `0F:36` is seen.** **But the receiver did not go fully off** (its power light stayed blue; it normally goes
    out). corercd's log, same second: after the TV's `<Standby>` the receiver broadcast `<Request Active Source>`,
    **macOS answered `<Active Source>` for the Mac** and then `<Report Power Status> On` to the receiver. MMTVL sent
    nothing (no CEC frame, no serial command) and its receiver watch saw no power-off. So the receiver stays up
    because macOS, as the CEC active source (which is also what makes the TV send its keys to the Mac), says it is
    still on. **Open:** whether this also happens with Use TV Remote off (expected: yes, it is macOS's answer, not
    MMTVL's); and whether MMTVL should turn the receiver off itself when it sees the TV's Standby (a new behaviour,
    for the user to decide).
  - **Answered the same evening: it is macOS, not the listener.** With Use TV Remote **off** ("TV remote: stopped"
    at 23:46:06) the TV's own power-off at 23:46:16 went the same way: the receiver's `<Request Active Source>`,
    macOS's `<Active Source>` for the Mac one second later, and the receiver's light stayed on. MMTVL logged nothing
    and did nothing (check 10: with the setting off the TV's remote and its Standby do nothing in MMTVL). So the
    receiver staying up follows from the Mac being the TV's selected CEC source, whatever MMTVL's setting is.
    Still the user's choice: have MMTVL turn the receiver off (serial) when it sees the TV's Standby while the
    setting is on.
- **2026-12-16, step 12 — the user closed the TV sitting: "we can call this good".**
  - **The receiver after the TV's own power-off: left as it is** (user's decision; MMTVL doesn't turn the receiver
    off on the TV's Standby).
  - **The 30-minute Live TV run (check 9, gate D) was skipped** (too late in the evening). What there is instead:
    about 15 minutes with the listener on, during which the Live TV player's 10-second stats read 59.94 fps, "0
    stuck", at most 3 dropped frames in an interval that included a channel start, and nothing reported by the
    user. The probe's CPU was not measured. Unverified beyond that; the setting is off by default.
  - Check 6 (a dimmed still screen wakes on the first press) was not tried.
  - Afterwards: `scripts/deploy-mm.sh --switch prod` ("MMTVL 1.4.1 build 52 is running"), the probe removed from
    the mini's `/tmp`. MMTVL Dev build 60 stays installed beside production, with Use TV Remote on and Home learned
    on Exit in Dev's own settings (the next Dev sync overwrites them).

## Pending approvals

| # | Date | Step | What was chosen without asking | Status |
|---|---|---|---|---|
| 1 | 2026-12-16 | 3 | Reads that fail twice in a row back off from 25 ms to 2 s retries (the plan says always 25 ms). Alternative: the plan's 25 ms always (an IOKit reopen 40×/s while the tunnel is broken). Overriding: one constant and one test. | Open |
| 2 | 2026-12-16 | 4 | `CECRemoteFrame.parse` accepts Released and Standby with extra trailing bytes (up to 16 in all). Alternative: exactly 2 bytes, as the plan writes them. Overriding: one line each and one test. | Open |
| 3 | 2026-12-16 | 6 → 8a | A security medium on the feature (forged CEC key frames can guess the PIN unattended, ~17 h for 4 digits) is answered by a new step 8a: the PIN lockout escalates (60 s, 5 min, 15 min, 1 h) for every input source. It applies to everyone, also with the TV remote off. **The cost:** a device that keeps entering wrong PINs, or a child with any remote, can keep Settings, Exit to Desktop, ⌘Q and the power menu's Relaunch/Restart locked for up to 1 h at a time (ways out: unplug the device, CEC off on the TV, or SSH). With it, guessing a 4-digit PIN takes about 6 weeks on average instead of 17 h. Alternatives: the PIN screen ignores TV-remote keys; escalate only while Use TV Remote is on; leave the flat 60 s lockout and document the risk (the setting is opt-in). Overriding: revert `63d17a7` (step 6's medium then stands). | Open |
| 4 | 2026-12-16 | 9 | The TV Remote page's Status shows "Starting…" until the listener's first report. Alternatives: no Status row until it reports; "Listening" at once. Overriding: one string and one test. | Open |
