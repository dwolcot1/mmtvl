# M18 — Plex: core, Home users, design, Movies & TV

## Status

**Overall: 🟡 Phase D: feedback round 4 built 2026-12-16 (D48–D62 on `m18-plex`, all QA ✅, final QA and security review ✅; D63, the Dev build and TV sitting, is the user's; approvals 74–91 open; decisions 35–40 answered); feedback round 3 and real-size layout (D25–D44 planned 2026-12-14; D25–D43 built; D44 waits for the user's real-server audit run and go); approvals 52–73 open** · 64 / 95 steps done (**phase D's run began 2026-12-11**, decisions 21–24; phases A, B and C done; *Pending approvals* 20–33 approved 2026-12-11; B3's speed was compared on the mini at C5: Dev is no slower) · Updated 2026-12-16

| # | Step | Role | Status | QA | Commit / note |
|---|---|---|---|---|---|
| A1 | Plex Check: a Dev/Debug tool that answers Q44 and the API unknowns | implementer, security | ✅ Done | ✅ PASS (round 2) | `cecc052` on `m18-plex`; approval 1 given |
| A2 | Run Plex Check on the dev Mac; record the answers | human | ✅ Done | – | 2026-12-10; answers in findings E; Plex Check `490d566`; pending approvals 3 and 4 answered |
| A3 | Pen: tokens, themes, the two styles' home and movie page | designer | ✅ Done | ✅ PASS (round 2) | `aad6109` |
| A4 | The user approves the two styles, the default and the theme options | human | ✅ Done | – | 2026-12-09; `d306280` |
| A5 | Pen: every other frame, both styles | designer | ✅ Done | ✅ PASS (round 3) | `79cc92f` |
| A6 | The user approves the full design | human | ✅ Done | ✅ PASS (round 2, the change) | 2026-12-09; `e3f12de`; approval 2 given |
| A7 | Re-plan checkpoint: frame ids and token names into phases C–E | doc | ✅ Done | – | 2026-12-09; the appendix is [M18-design-reference.md](M18-design-reference.md) |
| B1 | `mmtvl-mpv`: a path-clean, repeatable libmpv build with its sources | implementer, security | ✅ Done | ✅ PASS (round 4) + round 5 checked | `2bf2d25` (dev.2; dev.1 `b075442` didn't link: Libdovi); approvals 5–9, 12 given |
| B2 | Create the public repo and publish the first release | human, release | ✅ Done | ✅ read back | `github.com/dwolcot1/mmtvl-mpv`: `v0.43.0-dev.2` published 2026-12-10 (40 assets; downloaded, 39 checksums OK, `Package.swift` at the tag matches); `v0.43.0-dev.1` marked superseded in its notes (approvals 12, 13) |
| B3 | MMTVL links the published libmpv; Live TV keeps the old renderer | implementer, security | ✅ Done | ✅ PASS; `qa-deep`: the slower starts are not the core | `ed4c120` on `m18-plex` (pinned to `0.43.0-dev.2`); 👤 at C5: zap the same 10 channels in Dev and production on the mini and compare "Playing after"; pending approval 19 (for F5) |
| B4 | `PlexKit` package: skeleton, network, the moved `PlexAPI` | implementer, security | ✅ Done | ✅ PASS (round 2, the security lows) | `d64509f` on `m18-plex`; tests in `MMTVLTests/PlexKit/` (the plan's fallback) |
| B5 | `PlexKit`: models and the browse API | implementer | ✅ Done | ✅ PASS | `3033e67` on `m18-plex` |
| B6 | `PlexKit`: Plex Home (users, switch, server token) | implementer, security | ✅ Done | ✅ PASS (round 2) | `073ffb3` on `m18-plex`; approvals 10, 11 given |
| B7 | `PlexKit`: the SQLite cache and the library repository | implementer, security | ✅ Done | ✅ PASS (round 2) | `74052d0` on `m18-plex` |
| B8 | `PlexKit`: the art pipeline (disk store, decoded window, warmer) | implementer, security | ✅ Done | ✅ PASS (round 2) + the token follow-up | `4a91dd0` on `m18-plex` |
| B9 | `PlexKit`: the playback API (decision, streams, timeline, transcode, markers) | implementer, security | ✅ Done | ✅ PASS (round 2) | `bf6620d` on `m18-plex`; approvals 14–17 given |
| C1 | The Plex screen in the app: router seams, `plexClient`, demo data | implementer | ✅ Done (approved 2026-12-11) | ✅ PASS | `7ae724d` on `m18-plex`; pending approvals 23, 24 |
| C2 | Styles and themes: tokens, presets, per-user choices | implementer | ✅ Done (approved 2026-12-11) | ✅ PASS (worktree, then merged: 2674 tests) | `15214c6` on `m18-plex`; pending approvals 20–22; worktree `m18-c2` removed |
| C3 | Who's watching: the picker, PINs, the 60 s grace, the session | implementer, designer, security | ✅ Done (approved 2026-12-11) | ✅ PASS (after the security fix round) | `cc7614d` on `m18-plex`; security review: 2 mediums fixed; pending approvals 25–30; 👤 the views against the frames, the real Home at C5 |
| C4 | Grid Lab: the held-key scroll, measured | implementer | ✅ Done (approved 2026-12-11) | ✅ PASS; the fix round passed the range's final QA | `9ee2a74` on `m18-plex`; pending approvals 31, 32 |
| C5 | Dev build 1 and TV sitting 1 | human, release | ✅ Done; three checks carried to the next sitting | – | 2026-12-11: Dev builds 57 and 58 on the mini, two sittings (answers and causes in *Deviations*). Verified at the TV: Live TV on the new libmpv, captions off, starts no slower than production (median 411 ms against 472), antenna → playlist 607 ms, Who's watching, three of four avatars, the right PIN, Grid Lab (mode 2 at 4 rows/s). Fixed after sitting 2 and **not in a build** (the user: no hand test needed): a wrong PIN's 403 counts (`f84025b`), the avatar cap and reasons (`6076fca`). **Carried to phase D's first Dev build:** a wrong PIN shakes and counts; the fourth avatar; the launcher-PIN backstop; the resolver's bound on a real stall |
| D1 | Shell and navigation: models | implementer | 🟡 Done, pending approval | ✅ PASS | `138dd18` on `m18-plex`; pending approvals 34–36 |
| D2 | Shell and navigation: both styles' views | designer | ✅ Done | ✅ PASS | `351996e` on `m18-plex`; 👤 the views against the frames |
| D3 | Home hubs: models | implementer | 🟡 Done, pending approval | ✅ PASS (round 2) | `3941807` on `m18-plex`; pending approval 38 |
| D4 | Home hubs: both styles' views | designer | 🟡 Done, pending approval | ✅ PASS (round 2) | `53df5fc` on `m18-plex`; pending approval 42; 👤 the views against the frames |
| D5 | Library grid, sort, filter, jump: models | implementer | 🟡 Done, pending approval | ✅ PASS (round 2) | `e20798d`, merged into `m18-plex` as `4386db6`; pending approvals 39–41 |
| D6 | Library grid: both styles' views | designer | 🟡 Done, pending approval | ✅ PASS (round 2; the merge ✅ PASS) | `06100fe`, merged into `m18-plex` as `4386db6`; pending approval 43; 👤 the views against the frames |
| D7 | Movie, show, season pages: models | implementer | 🟡 Done, pending approval | ✅ PASS (round 2) | `9e549e4` on `m18-plex`; pending approval 44 |
| D8 | Movie, show, season pages: both styles' views | designer | 🟡 Done, pending approval | ✅ PASS (round 2) | `6d764b5` on `m18-plex`; pending approval 45 |
| D9 | Search: model and both styles' views | implementer, designer | 🟡 Done, pending approval | ✅ PASS (model round 2, views round 1) | `8d4fe72` on `m18-plex`; pending approvals 46, 47 |
| D10 | Appearance (in Plex) and Settings → Plex | implementer, designer | 🟡 Done, pending approval | ✅ PASS (model round 2, views round 1) | `7703410` on `m18-plex`; pending approvals 48, 49 |
| D11 | Feedback: Home (the hero follows the focused card, one page slide, captions, one Continue Watching row) | implementer | 🟡 Done, pending approval | ✅ PASS (round 3) | `8805b57` on `m18-plex`; pending approvals 51–53, 55; 👤 on screen |
| D12 | Feedback: the library grid's motion (edge scrolling, an eased stop) | implementer | 🟡 Done, pending approval | ✅ PASS (round 2, on the merged tree) | `3ea9026` on `m18-plex`; pending approvals 54, 56; 👤 on screen and in the Lab |
| D13 | Feedback: Cast & Crew takes focus | implementer | 🟡 Done, pending approval | ✅ PASS | `fc3692a` on `m18-plex`; pending approval 54; 👤 on screen |
| D14 | Feedback: art ready when an item opens, and sharp (seed from the card, dwell prefetch, scale from the view, focused-size art) | implementer, security | 🟡 Done, pending approval | ✅ PASS (round 2 + the final pass) | `4ca13c0` on `m18-plex`; pending approval 57; security review of D11–D14: nothing medium or above; 👤 on screen |
| D15 | Approvals 34, 37: Classic's rail has the user's avatar at the top for Switch User; the shell follows the frames (icons, initials, pen variables for its sizes and shadows; a kids library uses the movie glyph) | designer | ✅ Done | ✅ PASS | `40e6673` on `m18-plex`; 21 new pen variables (154); SF Symbols chosen against the frames' icons; 👤 icons and avatar by eye |
| D16 | Approval 43: grid focus zoom 1.2; each library has Recommended (Continue Watching, Recently Added and New Releases of that library) beside its grid | implementer | 🟡 Done, pending approval | ✅ PASS (round 2) | `db77626` on `m18-plex`; pending approval 61; **unverified:** a TV library's hub identifiers; 👤 Large posters at 1.2 (one full row), Recommended by eye |
| D17 | Approval 45: clear logos for titles; cast pictures through the server, if it can fetch them | implementer, security | 🟡 Done, pending approval | ✅ PASS | `2cf79fb` on `m18-plex`; security: one medium (host rule) fixed with a host list; pending approval 59; 👤 the real server (transcoder fetch, PNG transparency, picture hosts) |
| D18 | Approval 47: Search takes a real keyboard's typing | implementer | 🟡 Done, pending approval | ✅ PASS | `06ec843` on `m18-plex`; pending approval 58; 👤 a real keyboard, dead keys |
| D19 | Approval 48: Appearance's preview shows the user's own library when connected, plain views when not | implementer | 🟡 Done, pending approval | ✅ PASS | `400b9f6` on `m18-plex`; pending approval 60; minors left: the preview goes plain for ~40 ms on a style change; 👤 the preview by eye |
| D20 | Feedback 2: sharp hero art (Native Home's hero at the screen's pixels; the transcoder's `quality`) | implementer | ✅ Done | ✅ PASS | `dc562a4` on `m18-plex`; 3314 tests; `AppearanceContent.swift` changed too (its preview used `heroArtWidth`); **unverified:** the transcoder's answer to `quality=90`; 👤 the hero by eye, full screen |
| D21 | Feedback 2: item pages (every row's art up front, a picture for extras without one, cast pictures from `http://` links, art outcomes in the log) | implementer, security | 🟡 Done, pending approval | ✅ PASS | `07881cc` on `m18-plex`; security review: nothing medium or above (3 lows); pending approvals 62, 63; minors left: the cancelled-save test goes through the helper, not the two call sites; 👤 the real server (extras' stand-in, Related, older-agent cast, the `art:` line), Demo's frames by eye |
| D22 | Feedback 2: libraries ready before they are opened (each library's Recommended and first page warmed after Home loads) | implementer | 🟡 Done, pending approval | ✅ PASS (worktree, then merged: 3342 tests) | `22f862c` on `m18-plex`; pending approval 64; worktree `m18-d22` removed; minors left: the player-cover stop is pinned only at the prewarmer (no player until E2), grid keys aren't compared with the library model's own; 👤 a library never visited opens at once |
| D23 | Feedback 2: the audio chip names the format ("Dolby Atmos 7.1", "DTS-HD MA 5.1") | implementer | 🟡 Done, pending approval | ✅ PASS (worktree, then merged: 3329 tests) | `9e1b79c` on `m18-plex`; pending approval 65; worktree `m18-d23` removed; **unverified:** the profile strings for DTS-HD HRA, DTS-ES, 96/24; 👤 the chip on the real server |
| D24 | Feedback 2: text drawn at the display's pixels when the canvas is magnified | implementer | 🟡 Done, pending approval (the fix didn't work: switch off by default) | ✅ PASS (worktree, then merged: 3353 tests) | `f6047a2` on `m18-plex`; pending approval 66; the `displayScale` override and both fallbacks failed (see *Deviations*, 2026-12-14 run); the switch is **`-canvasNativeText YES`**, off by default, never in Release; worktree `m18-d24` removed |
| D25 | Feedback 3: an item page decodes every row's posters whatever has focus, and keeps them (a peeking Related row showed fills) | implementer | ✅ Done | ✅ PASS | `1c9b554` on `m18-plex`; 3355 tests; minors left: the budget test is arithmetic only; 👤 Related with the focus on Play, the late-poster fade |
| D26 | Feedback 3: the art cache's file names carry the encoding version (D20's quality never reached art already cached) | implementer, security | ✅ Done | ✅ PASS; security: nothing at medium+ | `7a0c1de`; one fix round (the sweep under Clear Plex Cache's rule, older versions only); 3375 tests after the merge; 👤 the heroes after a relaunch, the log's removed count |
| D27 | Real-size layout, spike: what is soft under the canvas scale, and does counter-scaled text work (test code only) | implementer | ✅ Done | ✅ PASS | `cdb9d0f`; counter-scaling is exact only at whole scales: not used; lengths must snap to device pixels (D28) |
| D28 | Real-size layout: `CanvasUnit`, `CanvasHost` at the five scale sites, the switch | implementer | ✅ Done | ✅ PASS | `c7cda74`; 3387 tests; byte-equal to the old scaling at 1920 and 3840; minors carried to D29 (the source test is line-based; no render at a non-16:9 window); 👤 a glance at the menus, a toast and Live TV's video placement |
| D29 | Real-size layout: font specs (`CanvasFont`, `.canvasFont`) | implementer | ✅ Done | ✅ PASS | `1096eaf`; 3396 tests; the 120 `Theme` font sites already use `.canvasFont`; two text styles kept at unit 1 (see *Deviations*) |
| D30 | Real-size layout: DesignSystem and every font site | implementer | ✅ Done | ✅ PASS | `d9989a8`; 3402 tests, three runs; no `.font(` outside `CanvasUnit.swift` (a source test pins it); minor: a stale token name in a comment at `roku/components/theme/Theme.bs:143` |
| D31 | Real-size layout, pilot: power menu, tile menu, PIN; the three mechanical tests | implementer | 🟡 Built, awaiting approval (67, 68) | ✅ PASS (the first test-fix round failed QA; redone) | `bb7b6f1`, tests `657fdc9` and the two commits after; 3417 tests, QA's ten runs clean; the stop rule did not trigger; 👤 the three screens on the dev Mac, with and without `-canvasRealSize NO` |
| D32 | Real-size layout: Settings | implementer | ✅ Done | ✅ PASS | `7c00dff`; 3427 tests, ~44 s (was ~34 s) |
| D33 | Real-size layout: the toast panel and the YouTube overlay | implementer | 🟡 Built, awaiting approval (70) | ✅ PASS | `7d4ba9e`; 3434 tests, ~22 s (the render-load fix `ab6b322`) |
| D34 | Real-size layout: Launcher (home, top shelf, carousel, onboarding) | implementer | 🟡 Built, awaiting approval (71) | ✅ PASS (one fix round: two majors in the tests) | `a1d9129`; 3445 tests, ~25.5 s |
| D35 | Real-size layout: Live TV root, banner, menu, search | implementer | ✅ Done (the family flips at D37) | ✅ PASS | `0413f66`; 3452 tests, ~27.3 s |
| D36 | Real-size layout: the guide | implementer | ✅ Done (the family flips at D37) | ✅ PASS (the first QA failed: unit-1 identity; one fix round) | `18f7658`; 3463 tests, ~31.6 s |
| D37 | Real-size layout: Multiview (and the flip of all of Live TV) | implementer | ✅ Done | ✅ PASS | `47a0c6a`; 3475 tests, ~37 s |
| D38 | Real-size layout: Plex shell, shared menus and art views, Who's watching | implementer | ✅ Done (the family flips at D41) | ✅ PASS | `1d866a3`; 3490 tests, ~43 s |
| D39 | Real-size layout: Plex Home and Search | implementer | 🟡 Done, approval 72 (the family flips at D41) | ✅ PASS | `496eeaf`; 3498 tests, ~50 s |
| D40 | Real-size layout: Plex Library and Grid Lab | implementer | 🟡 Done, approval 72 (the family flips at D41) | ✅ PASS | `ed8d04a`; 3505 tests, ~57 s |
| D41 | Real-size layout: Plex Detail, Appearance, Plex Check (and the flip of `.plex`) | implementer | 🟡 Done, approval 72; **every family is real size** | ✅ PASS (both parts) | `e47044c`, `c039a2a`; 3519 tests, ~64 s |
| D42 | Real-size layout: cleanup, the source test, docs, master plan D67 | implementer, doc | ✅ Done | ✅ PASS | `5b58381`; 3521 tests, ~61 s; 👤 the by-eye pass and the TV at the next Dev build |
| D43 | Art audit (read-only), and the answers D44 needs | implementer, security | 🟡 Done, approval 73; 👤 the run on the real server | ✅ PASS (QA twice, security twice: nothing medium or above) | `48eefb3`; 3569 tests, ~56 s |
| D44 | Art write test in Plex Check (Dev only, one item the user picks): the eight unverified answers | implementer, security | ⬜ Not started | – | **the first library write**; decision 34; 👤 the run |
| D45 | Art: Change Background… and Restore Original Background in the item menu (owner only), with the undo record | designer, implementer, security | ⬜ Not started | – | after D44's answers |
| D46 | Settings: Restore All Original Backgrounds | implementer | ⬜ Not started | – | after D45 |
| D47 | Settings: Improve Backgrounds When Idle (off by default; unattended, on the account's tokens) | implementer, security | ⬜ Not started | – | after D46; master plan D68 |
| D48 | Feedback 4: art and frame timing in the log (open → backdrop, Back → posters, a row's first picture, slow frames on item pages) | implementer | ✅ Done | ✅ PASS | `623c1a8` on `m18-plex`; 3580 tests ×3 (QA twice); minors left: limit-line text is "(h/m after 10 s)", a "slow frames 0 of 0" line when no frames; `kept`/`seed` window sources have no producer until D49/D51; 👤 real numbers on the mini |
| D49 | Feedback 4: a covered page keeps its decoded art (parked windows, one session-wide memory limit) | implementer | 🟡 Done, pending approval | ✅ PASS | `3077789` on `m18-plex`; 3587 tests ×3; pending approvals 74, 75; minors left: Home's hero copy sits outside the ledger (not freed by `emptyParked`), a freed window's bytes read stale-high until the next register; 👤 library → item → Back on the mini shows `kept n/n`; amends D62 (4); reverses "a covered page wants no art" |
| D50 | Feedback 4: libraries stay open across switches and are opened ahead (first screen decoded before the first visit) | implementer | 🟡 Done, pending approval | ✅ PASS (round 2) | `44d22f5` on `m18-plex`; 3599 tests; pending approvals 76, 77; minors left: an interrupted pass by a command isn't retried; 👤 Home → library on the mini shows `kept n/n`, memory with 4 libraries + Search | after D49 |
| D51 | Feedback 4: an item's background is decoded before it opens (the "ahead" slot from every screen, the fetch handed over, a 250 ms dwell) | implementer | 🟡 Done, pending approval | ✅ PASS | `eb82515` on `m18-plex`; 3606 tests; pending approvals 80, 81; minors left: no tests for \"extras card focus starts no prefetch\" and \"Select during a fetch for another item cancels it\"; 👤 rest ¼ s on a grid poster / Search result / Related card then Select shows the background on the first frame (`0 ms (ahead)`) | after D49 |
| D52 | Feedback 4: Trailers & Extras pictures (the stand-in at once, thumbs warmed at the dwell, the server's time measured) | implementer | 🟡 Done, pending approval | ✅ PASS | `e34367e` on `m18-plex`; 3617 tests; pending approval 83; 👤 Tenet on the real server (stand-in, thumbs, any `extras slow: server` line) | after D51; 👤 Tenet on the real server |
| D53 | Feedback 4: Home's hero changes with the row slide (no wait on a single press); **read-ahead everywhere**: the next two items in the direction of travel and the one behind have their background decoded and their details cached, on Home, Recommended, library grids, Search and item-page rows | implementer | 🟡 Done, pending approval | ✅ PASS | `c7b61f7` on `m18-plex`; 3634 tests; pending approval 85; minors: Home's `travel` and PlexModel's `readAheadTravel` are two values (ordering only); no tests for stale-generation read-ahead, task cleanup on close/sign-out, Reduce Motion nil animation; the open-seed `(ahead)` is tested for the grid only; 👤 one press changes the hero during the slide, a held key never strobes it | after D51; amends D11's dwell; widened 2026-12-16 (decision 41) |
| D54 | Feedback 4: Back goes to the start of the row or the top of the grid first, then shows the navigation (both styles) | implementer | 🟡 Done, pending approval | ✅ PASS | `92676d7` on `m18-plex`; 3657 tests; pending approval 87; 👤 Back along a row / scrolled grid / Recommended on Classic, Native side and top (round 4 item 6) | decision 35; amends decision 8 |
| D55 | Feedback 4: item pages scroll without stutter (rows computed once, cast art asked ahead, less per-card work) | implementer | 🟡 Done, pending approval (items 1–3; item 4 reverted; stopped short of 0 slow frames) | ✅ PASS | `f9d208b` on `m18-r4-detail`, merged into `m18-plex` as `688ccb3` (3612 tests after the merge); slow frames per visit, dev Mac 60 Hz, demo with 40 cast / 30 extras: movie 28–30 (worst 67–86 ms) → 2–6 (33 ms); show 54–58 (83–84 ms) → 10–11 (33–39 ms); button-only moves give 1–3; pending approval 82; 👤 the Breaking Bad sequence on the mini | after D48 |
| D56 | Feedback 4: Native item page: the hero slides up with the rows and the title shrinks into the small header | designer | 🟡 Done on `m18-r4-detail` (`95b4960`), not yet merged into `m18-plex`; pending approval 84 | ✅ PASS | 3615 tests; 👤 logo / text / episode titles, Reduce Motion on and off, a long title, frame rate on the mini | after D55 |
| D57 | Feedback 4: Classic Home and Recommended: the backdrop dissolves into the page (no seam) | designer | 🟡 Done, pending approval | ✅ PASS | `905828e` on `m18-plex`; 3658 tests; pending approval 88; 👤 no line under or left of the backdrop in every Classic theme; the pen's other Classic frames still draw the old scrims | decision 35 |
| D58 | Feedback 4: library Recommended: a shorter hero, the row higher, the rows above and below peeking and fading (both styles) | designer | 🟡 Done, pending approval | ✅ PASS | `fc6938b` on `m18-plex`; 3662 tests; pending approval 89; frames `sbKYb` `kP7vi` (Classic) `qlrZA` `jbu7N` (Native); screenshots in the session scratchpad d58-frames/ (a look, not a gate); 👤 the peek reads as a cue, Native Home's hero words over the peek band | decision 35; pen frames first; after D57 |
| D59 | Feedback 4: Search: the first card's room, even spacing, the right edge fades at the screen edge, the caret beside the text | designer | 🟡 Code done (`d3bf089`, merged into `m18-plex` as `ac79d1b`; 3611 tests after the merge; worktree `m18-r4-search` removed); pen frames unsaved | ✅ PASS (code; the suite's second run, the first hit a loopback-TCP flake under load) | pending approvals 78, 79; adds `PlexEdgeFade.swift` for D57; 👤 the pen edits sit unsaved in Pencil's open copy of the worktree's `design/plex.pen` (save by hand: bring that window forward, File › Save), Search by eye on the mini | own worktree |
| D60 | Feedback 4: Continue Watching shows posters with a progress bar (Home and Recommended, both styles) | implementer, designer | 🟡 Done, pending approval | ✅ PASS | `de786b0` on `m18-plex`; 3665 tests; pending approval 90; 👤 posters, bars and captions on the TV; whether real hub answers carry `grandparentThumb` | after D58; reverses approval 53's "episode cards show the still" |
| D61 | Feedback 4: a Trailer button on item pages; File Info in the ⋯ menu (owner only; the file's path in memory only) | designer, implementer, security | 🟡 Done, pending approval | ✅ PASS · security ✅ (no medium+) | `5dc95e0` merged into `m18-plex` as `e873db9` (3652 tests); pending approval 86; lows: log scan is textual, `triedServerOwned` not reset on sign-out, path visible to AX while the panel is open; 👤 File Info panel vs frames M2KDJg / riHvy, Trailer button; the pen frames are saved in the commit | decision 35; after D56; reverses "a Part's `file` isn't decoded" for the owner's open page |
| D62 | Feedback 4: every hero shows the item page's media chips (Home and Recommended, both styles) | implementer | 🟡 Done, pending approval | ✅ PASS | `7dc09db` on `m18-plex`; 3675 tests; pending approval 91; 👤 4K Dolby Vision Atmos vs SD chips equal on Home and the item page; Native Home hero words ~9 lower | after D60 |
| D63 | Feedback 4: Dev build and TV sitting (the round's checks, with the carried round 3 checks) | human, release | ⬜ Not started | – | ask; `release.sh --dev` is the user's |
| E1 | `PlexPlayer`: the VOD core on `MPVHandle` | implementer, security | ⬜ Not started | – | |
| E2 | The playback session: decision, resume, timeline, app wiring | implementer, security | ⬜ Not started | – | |
| E3 | Player controls: seeking, menus, recovery | implementer | ⬜ Not started | – | |
| E4 | Skip Intro and Credits, Up Next, next episode | implementer | ⬜ Not started | – | |
| E5 | Player controls: both styles' views | designer | ⬜ Not started | – | |
| E6 | The home shelf opens items in MMTVL's client | implementer | ⬜ Not started | – | |
| F1 | Art warming and D62's measurements | implementer | ⬜ Not started | – | |
| F2 | Security review of the branch | security-reviewer | ⬜ Not started | – | |
| – | Round 4 final QA and security review (D48–D62, `623c1a8^..b99f95d`) | qa, security-reviewer | ✅ Done | ✅ PASS · security ✅ | 2026-12-16: 3675 tests ×2, nothing flaky; Debug, Staging and unsigned Release build; no 'Playback arrives with the player' in any Release binary; scripts' tests 143 / 72 / 50; gitleaks: no leaks in the round's 31 commits, `scripts`, `MMTVLTests` (`docs`: only the known quoted fixture token); security review of the range: nothing at medium or above (lows listed in "Next session starts here"); minors: the ledger's headroom check (320 MiB) vs a library ahead page that can hold grid 192 + Recommended 320 while decoding (theoretical, ~700 MiB held), Release warnings for `infoSpace` |
| F3 | Dev build 2 and TV sitting 2 (fixes and Dev build 3 if needed) | human, release | ⬜ Not started | – | |
| F4 | Docs | doc | ⬜ Not started | – | |
| F5 | PR, merge, release 1.5.0, the tile switches over | human, release | ⬜ Not started | – | |
| – | Final QA | qa | 🔵 Sections B, C and D passed (D20–D24 too) | ✅ PASS (B4–B9, `accde52...bf6620d`); ✅ PASS (C1–C4, `7893a0c...9ee2a74`); ✅ PASS (D1–D10, `60f378f...bc10bcf`); ✅ PASS (D20–D24, `77a9d92...f6047a2`) | 2026-12-14, feedback round 2: 3353 tests × 2, all passing, nothing flaky; Debug, Staging, unsigned Release (no demo or lab string added); `test_variant.sh` 143, `test_release_checks.sh` 72, `test_make_appcast.sh` 50; security review of the range: nothing at medium or above (lows: the prewarm reads every library's full listing once per 15 minutes; its log line carries the section key; the 192 MiB window); one minor: the prewarmer has its own fetch loop beside `PlexItemPrefetcher.warm`; the UI could not be driven by QA. Earlier: 2026-12-11, phase C: 2784 tests × 3, all passing, nothing flaky; Debug, Staging, unsigned Release (no demo / Lab / Plex Check strings); `test_variant.sh` 143, `test_release_checks.sh` 72, `test_make_appcast.sh` 50; security review of the range: nothing at medium or above. Phase B: 2551 × 3, hardening `ca17eea` 2567 × 3, `ed4c120` 2570. The whole-branch pass comes at F 2026-12-12, phase D: range QA PASS and security review (1 medium, fixed in `bc10bcf`; no high or critical); after the fix round 3168 tests × 2, all passing; Staging and unsigned Release build; Release has no demo, lab or placeholder strings 2026-12-15, round 3 (D25–D43, `1c9b554~1...cd99c51`): QA found the Release configuration didn't compile (D43's row view sat outside `#if DEBUG || MMTVL_DEV`), fixed in `cd99c51`; then Debug, Staging and unsigned Release build, 3569 tests passing (five runs by QA, one after the fix); scripts' tests 143 / 72 / 50; security review of the range: nothing at medium or above; gitleaks: only the known fake token in `PlexAPITests.swift:206` and the plan's quote of it |
| – | Close-out & archive | orchestrator | ⬜ Not started | – | |

Legend: ⬜ Not started · 🔵 In progress · ✅ Done · 🟡 Done, pending approval · 🔴 Blocked ·
👤 Waiting on a person (hardware, device, visual check) · ⏭️ Skipped (reason in note).
QA column: ✅ PASS · ❌ FAIL (round n) · – not run.

This table is the source of truth for progress; the step checkboxes below mirror it.

> **Next session starts here (2026-12-16, round 4 built):** **D48–D62 are built and committed on `m18-plex`** (head: the merge of `master`, `b99f95d`; `623c1a8` … `7dc09db`, see the Status table; 3675 tests, final QA ×2 PASS, security review of the range: nothing at medium or above). **Nothing more can run without the user:** (1) approvals 74–91 (answer "approve all" or override by number); (2) **D63**: `scripts/release.sh --dev` in Terminal (the user's), then ask for the deploy to the mini (`scripts/deploy-mm.sh --dev`), then the TV sitting with *Manual verification* round 4 and the carried round 3 checks (frame lines on the mini's real server: `Plex: item … backdrop after …`, `extras slow: server`, `read-ahead …`, the slow-frames line; the unsaved D59 pen frames; the Breaking Bad sequence); (3) the pen: D59's frame edits were never saved (approval 78); D57's other 11 Classic frames still draw the old scrims. `master` is ahead of `origin/master` (plan commits, local only); `m18-plex` is not pushed; no PR is open. The stale worktrees `m16-calls` and `m17-probe` are not from this run. Lows from the round's security review, not fixed (the plan's recommendation: a small follow-up step): the prefetcher's test-only arrays (`warmLists`, `readAheadStartedKeys`, `startedKeys`, `finishedKeys`) grow for the life of a session; the item-page frame meter (Debug/Dev) keeps every interval; `userEntered()` doesn't call `emptyAheadSlot()` (the old user's items stay in memory until the next rest; not shown: generation checks); `log("Plex: library \(key) page closed …")` (PlexModel.swift ~2066) doesn't use `safeKey`; D56 added two Sendable-closure warnings (`infoSpace`, DetailNativeView.swift:211, :246); a real show's name is in this plan's D55 row. **D44–D47 and phases E and F are not started.** Earlier block: the user's TV sitting on the mini (Dev build 59) gave 16 notes; they are researched in *Deviations & questions* ("2026-12-16, feedback round 4").
>
> **Before the round's build (2026-12-16):** the user's TV sitting on the mini (Dev build 59) gave 16 notes; they are researched in *Deviations & questions* ("2026-12-16, feedback round 4") and planned as **D48–D63** ("Feedback round 4" under Phase D; decision 35 holds the user's answers, decisions 36–40 are asked at the run's start). **Start with D48** (the timing lines the later steps are checked with), then D49. Read: the round's findings entry, the round's step list, `Packages/PlexKit/Sources/PlexKit/PlexArtWindow.swift`, `MMTVL/Plex/PlexModel.swift` (`syncPages`, `syncLibraryPage`, `openItem`). Verify with `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test` (3569 tests at `48eefb3`). Round 4 and D44–D47 are independent; phase E follows both. Run it with `/build-plan docs/plans/M18-plex-client.md` ("round 4, D48–D63"). The earlier block follows.
>
> **Earlier (2026-12-15):** **Feedback round 3 and real-size layout (2026-12-14/15, decisions 31–33): D25–D43 are built on `m18-plex`** (commits in the Status table; every screen is real size, one layout mode, master plan D67; D43's art audit is `48eefb3` + `cd99c51`). The range's final QA and security review passed on 2026-12-15 (Final QA row). **Nothing more can run without the user:** (1) done: the owner's audit run ("D43's answers from the real server"); (2) **D44–D47 are planned (decision 34) and can be built: start with D44**, the Dev-only write test, then its 👤 run; (3) the dev-Mac by-eye pass and the TV check at the next Dev build (*Manual verification*, "Round 3, D25–D43"); (4) pending approvals 52–73. After (3), the `LegacyD30`–`LegacyD41` test copies and tests 1 and 2 can be retired (approval 72). `master`'s plan commits are local (not pushed); `scripts/release.sh --dev` is the user's to run. Then phases E and F.
> ("A2's answers"): Q44 is answered, the server enforces a managed user's filters, and Home users
> go ahead with one rule (image requests only from the current user's own metadata). The design
> is approved (`design/plex.pen` at `e3f12de` on `master`, 122 frames, 133 variables, 17 themes);
> every UI step of C–E names its frames, and the token list is
> [M18-design-reference.md](M18-design-reference.md). Code so far: Plex Check, `490d566` on
> `m18-plex` (local only). **Phase B's run began 2026-12-10** (decisions 13–16): B1 (the libmpv
> build, in `~/Developer/mmtvl-mpv`) runs beside the `PlexKit` chain B4 → B5 → B7 → B8 → B9 in the
> worktree `m18-plex`, with B6 in its own worktree beside B5; B2 (create and publish
> `dwolcot1/mmtvl-mpv`) is approved for this run once B1 passes; B3 follows B2, between chain
> steps. **Phase B is done (2026-12-10):** B1 / B2 (`github.com/dwolcot1/mmtvl-mpv`, `v0.43.0-dev.2` at `2bf2d25`, published and read back; `dev.1` marked superseded), B4 (`d64509f`), B5 (`3033e67`), B6 (`073ffb3`), B7 (`74052d0`), B8 (`4a91dd0`), B9 (`bf6620d`), the hardening commit (`ca17eea`), B3 (`ed4c120`), all on `m18-plex` (local only; one PR at F5). Approvals 5–18 were given 2026-12-10; 19 is open (for F5). **Phase C's run began 2026-12-10** (decisions 17–20): C1 in the worktree `m18-plex` beside C2 in the worktree `m18-c2` (merged back after C1 is committed, then rebuilt and re-tested), then C3, then C4, in order; C5 is prepared by the run (merge `master`, gitleaks), the user runs `release.sh --dev` in Terminal, and the deploy to the mini is approved for this run. C1 (`7ae724d`) and C2 (`15214c6`) are done, pending approvals 20–24; the worktree `m18-c2` is gone. C3 (`cc7614d`) is done, pending approvals 25–30. C4 (`9ee2a74`) is done, pending approvals 31, 32. The range's final QA passed and its security review found nothing at medium or above (2026-12-11). **Phase C is done pending approval (2026-12-11): C5's two sittings are in *Deviations*; the last two fixes (`f84025b`, `6076fca`) are on `m18-plex` but in no build (the user skipped Dev build 59; no number was spent, the counter is 58 everywhere). Next: `/orchestrate-plan M18 phase D` from D1 in a new session, (*Pending approvals* 20–33 were approved on 2026-12-11). Carried into D: Grid mode 2 at 4 rows/s with the Up/Down bounce fixed and a larger focus scale (shown in the Lab first), Switch User reachable early, no step assumes 60 Hz, and at D's first Dev build the checks carried from C5 (a wrong PIN shakes and counts, the fourth avatar, the launcher-PIN backstop). The mini: production 52 running, Dev 58 installed and stopped. Was: sitting 2 pending** (C5's three checks plus the list in *Deviations*, "For the sitting"); afterwards `scripts/deploy-mm.sh --switch prod` (ask). `master` has "Build 57 (Dev)" unpushed: push it before the next build (ask). After the sitting: the answers and the Lab's records go into *Deviations*, `GridScrollMode.standard` and D62's margin are set, pending approvals 20–32 are answered, then phase D from D1 (which follows decision 8 for Back, pending approval 24). Suite at `9ee2a74`: 2784 tests, all passing (the `TileArtTests` failure doesn't occur on a 1x screen). (B3's slow starts on the dev Mac were traced to the network path, not the core: see *Deviations*; the like-for-like check is on the mini at C5.) Read *Security requirements for phases C–F* (under *Deviations*) first: C3 stores the user's id with the tokens in one Keychain item (approval 18), and E1 builds the transcode relay (approval 17). A stale `build/` from before B3 fails with "cannot find 'MPV_RENDER_PARAM_RENDERER'": delete `build/Build` and the module caches, keep `build/SourcePackages`.** PlexKit's tests live in `MMTVLTests/PlexKit/`, not in the package. `master` was pushed at the run's start; its later plan commits
> are local. Known and outside M18: `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()`
> fails on a 2x main screen (see *Deviations*). Verify with
> `xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test` (2570 tests at `ed4c120`).

| | |
|---|---|
| Sub plan of | `docs/plans/MASTER_PLAN.md` |
| Depends on | M17 (go, 2026-12-09; [findings](M17-findings.md)), M7 (Plex sign-in, the shelf), M7f (keyboard), M7m (burn-in guards), M15 (release scripts) |
| Master plan decisions used | D2, D3, D8, D9, D20, D22, D28, D29, D33, D37, D41, D46, D51, D61–D66; Q43, Q44, Q47, Q48 |
| Planned | 2026-12-09 |

## Goal

The Plex tile opens **MMTVL's own Plex client** instead of Plex HTPC. It asks "Who's watching?"
with the Plex Home's users (the kids account included, PINs on the privacy keypad), then shows that
user's home (Continue Watching, On Deck, Recently Added), the movie and TV libraries as poster
grids with sort, filter and a jump list, movie, show and season pages, and search. Art is on screen
when a screen opens: nothing visibly loads. Select plays the file directly through MMTVL's mpv, as
M17 proved: HDR and Dolby Vision tone-mapped, lossless audio as 7.1 PCM, subtitles, resume, audio
and subtitle choice, chapters, Skip Intro and Credits, next episode, with progress and watched
state reported to the server. The client comes in **two complete designs the user switches
between**, *Plex* and *Native*, each with themes, and each Home user keeps their own choice. The
home screen's Plex shelf opens the chosen item in MMTVL's client. Plex HTPC stays installed and
stays selectable (`plexClient`).

## Out of scope

- **Music, photos, Plex Live TV, the standalone app:** M19–M22. Their libraries don't show in M18.
- **Plex Companion / casting to MMTVL's client** (Q43, user 2026-12-09): not built. Plex HTPC keeps
  that role for whoever casts.
- **Collections, playlists, person pages, Discover, Watchlist, reviews, on-demand subtitle search,
  server administration, downloads/sync.** Cast and crew are shown, not opened.
- **Remote (relay) and plain-http connections** (D28 stands): https `plex.direct`, local first.
- **Passthrough (bitstream) audio, refresh-rate switching:** nothing to gain on this setup (M17).
- **JWT sign-in:** the classic token flow stays (findings F1). Revisit if Plex sets an end date.
- **The server's change notifications (WebSocket):** the cache refreshes on screen entry and after
  playback. A later improvement.
- **Moving production to the new mpv before the Plex client ships** (user 2026-12-09): everything
  stays on the branch and in MMTVL Dev until F5.
- **Hardware transcoding on the server:** a server setting, the user's call (M17).

## Research & findings

Marks: **[V]** verified in a primary source or the code on 2026-12-09; **[S]** secondary source;
**unverified** with how to check. `file:line` numbers were read on branch `m17-probe`, which adds
probe cases to a few shared files (`AppRouter.swift`, `AppDelegate.swift`, `Settings*`): on `master`
the same symbols sit a few lines away. **Find by symbol name, not line.**

### A. What M17 settled (copied from [M17-findings.md](M17-findings.md))

- Direct play through `MPVHandle` + `MPVVideoView` with our own libmpv (mpv master `fada47d1`,
  client API 2.7, the render API's `gpu-next`; FFmpeg n9.1; libplacebo master `bfdb8dec` + MR 962;
  libcurl off) works for every class in the library: first frame 0.2–0.9 s, seeks 22–678 ms. [V]
- Audio: `audio-channels=7.1,5.1,stereo`, `ao=coreaudio`; TrueHD and DTS-HD MA leave as 8-channel
  PCM. The display's wake once moved macOS's default output to the mini's speakers. [V]
- VideoToolbox refused two H.264 files (interlaced-type material); they played in software
  **without a deinterlacer**. Sidecar subtitles, passthrough, HLG and Dolby Vision 5 / 8.4 were not
  tested. One remux with a missing index can't seek. [V]
- The server: MMTVL's identity alone gets **400** on the decision. It answers with
  `X-Plex-Client-Profile-Name: Generic`; it converts only when the request's **query** carries
  `X-Plex-Client-Profile-Extra` =
  `add-transcode-target(type=videoProfile&context=streaming&protocol=hls&container=mpegts&videoCodec=h264&audioCodec=aac,ac3,eac3&replace=true)`
  (percent-encoded, the same on the decision and on `start.m3u8`). Codes: general 1001 + transcode
  1001 = can convert; 1000 / 1000 = direct play; 2000 / 3000 / 4005 = neither. Three files' direct
  decisions were refused with 4005 when the chosen audio stream wasn't the first. 1080p SDR
  converts at 4–5×; **4K Dolby Vision at 0.8× (stalls): it must direct-play.** [V]
- Posters (864 items): 17 / 33 / 64 KB each at 218×327 / 326×489 / 488×732; cold p50 115–425 ms,
  warm 2–8 ms; **8 at a time** is fastest; decode 0.4 ms; the whole library is 14.5–55 MB on disk.
  The user chose **grid B** (windowed SwiftUI); a held direction stutters and scrolls too fast.
  Margin, memory limit and frame times on the mini: **not measured**. [V]

### B. The code today (`master`)

- **Plex (4 files, `MMTVL/Plex/`).** `PlexNetwork` (`PlexNetwork.swift:4`): `send: @Sendable
  (URLRequest) async throws -> (Data, Int)`; `.live` is an ephemeral `URLSession` that **follows
  redirects** and has no size cap. `PlexAPI` (`PlexAPI.swift:5`, `nonisolated enum`): `headers(_:token:)`
  (`:191`; token in `X-Plex-Token`, never a URL; `X-Plex-Product: MMTVL`, `X-Plex-Platform: macOS`),
  plex.tv PIN, user and resources requests, `continueWatchingRequest`, `imageURL(server:path:width:height:)`
  (`:249`), `Metadata` (`:103`, no Media/Part/Stream). `PlexConfig` (`plex.json`) and
  `PlexTokenStore` (Keychain accounts `plex-token`, `plex-server-token`; `.inMemory` for tests)
  in `PlexConfig.swift`. `PlexAccount` (`PlexAccount.swift:8`, main-actor `@Observable`): link
  sign-in, `loadServers`, `connect()` (`:238`, **private**; first https non-relay connection whose
  `/identity` matches), `continueWatching: [ShelfCard]`, `signOut()`. [V]
- **There is no "plex" tile kind.** The tile is `LaunchItem(id: "plex", kind: .application(bundleID:
  "tv.plex.htpc"))` (`Launcher/LaunchItem.swift:76`). `launch-items.json` uses synthesized `Codable`
  and a corrupt file is reset to defaults (`App/JSONConfigFile.swift:11-24`): **a new `Kind` or
  `InternalDestination` case written to the file would make an older build reset every tile.** [V]
- **Routing.** `AppRouter.Screen` (`Launcher/AppRouter.swift:15`). A new screen touches:
  `stopPlaybackForPowerOff`, `isStillScreen`, `stillScreenName`, `route`, `goHome`, `open(_:)`,
  `activateShelfCard`, `LauncherRootView.screenBody` / `screenBackground` / `content`,
  `ScreenVideoLayout.placements` (`Launcher/ScreenVideoLayout.swift:30`), and in
  `App/AppDelegate.swift`: `updateIdleSnapshot().videoPlaying`, the `applyAppVolume` closure,
  `applicationWillTerminate`, the phone's `typeEdit` / `postReturn` / `launcherAcceptsText`
  closures. The template is Live TV: `protocol LiveTVHosting` (`IPTV/LiveTVModel.swift:8`),
  `LiveTVOutcome { handled, leave, openSettings }`, injected through `AppRouter.init`, with
  `FakeLiveTV` in tests. `InputRouter` passes `isRepeat`; today only `AppRouter` and
  `SettingsModel` read it. The phone remote sends no repeats. [V]
- **The shelf.** `ShelfCard.Action { playChannel, openTile }` (`Launcher/TopShelf.swift:11`);
  `TopShelfModel.content(for:)` maps `.application("tv.plex.htpc")` to a carousel of
  `plex.continueWatching`; `AppRouter.activateShelfCard` opens the tile (Plex HTPC, not the item);
  the hint "Select: Resume in Plex" is a literal (`Launcher/ShelfCarouselView.swift:149`). [V]
- **Player.** Generic and reusable as they are: `MPVHandle` (`IPTV/Player/MPVHandle.swift:15`:
  `command`, `string`, `double`, `int64`, `setString`; events `fileLoaded`, `playbackRestart`,
  `endFile(reason,error)`, `log`; **no property observation, no node reads**), `MPVVideoLayer` /
  `MPVVideoView` (`MPVVideoView.swift`), `DisplayRefresh`, `MPVOptions.scriptsOff`, `MPVLogText`,
  `SleepAssertion`, `PlaybackStats`, `VideoFormat`. `MPVPlayerController` (`LivePlayer.swift:49`)
  is Live TV's (resolver, relay, timeshift, EOF retried as a failure): **not used for Plex**.
  `MPVOptions.all` sets no audio, subtitle, TLS or colour option. Per-file options are the 4th
  `loadfile` argument after index `-1` (`MPVOptions.swift:57`). [V]
- **Design system.** `Theme` (`DesignSystem/Theme.swift`) is one flat enum of ~300 compile-time
  `static let`s, 901 references in app code. The only run-time look is `glassStyle`, an
  environment value set on the root view and pushed separately to the toast window
  (`Glass.swift:74`, `AppRouter.swift` `.environment(\.glassStyle, …)`). Canvas: every screen
  frames itself at `Theme.canvasSize` and the root scales it. **No theme notion exists.** [V]
- **Focus.** No shared engine: each screen has a pure model with `handle(_ RemoteCommand)`.
  Reusable: `LauncherFocusModel` (`Launcher/LauncherFocusModel.swift:2`, ragged 2-D grid, clamped,
  `focus(index:)` for hover), `ListFocus` (`Settings/SettingsTypes.swift:471`). The guide draws
  windowed rows with `.offset` (`IPTV/Guide/GuideView.swift`), the pattern grid B copied. Menus:
  `LiveMenu` / `TileMenu` / `PowerMenu` are three copies of one model and view; none is generic. [V]
- **Keyboard, PIN, toast.** `OnScreenKeyboard` (`Input/OnScreenKeyboard.swift`, pure; `handle`,
  `apply(_ TextEdit)`) + `OnScreenKeyboardView`. `PINPad` (pure, holds no secret), `PINLockout`
  (5 wrong → 60 s), `PINEntryView` are reusable; `PINEntryModel` / `PINFlow` compare with a
  **locally stored** PIN, synchronously. `OverlayToast.shared.show(_:symbol:)`. [V]
- **Storage.** `Keychain` (`App/Keychain.swift`, legacy login keychain, service from `AppVariant`).
  `AppSettings`: a property with a default plus one decode line; enums decode from a String and
  unknown values fall back. `JSONConfigFile<T>` in `LaunchItemStore.defaultDirectory`. GRDB:
  `EPGStore` (`IPTV/EPG/EPGStore.swift`: `DatabasePool`, a migrator, delete-and-retry on a failed
  open, `inMemory()`), imported only there. `ChannelLogoCache` (memory + SHA-256 files in
  `~/Library/Caches/<bundle id>/`, no request headers); `ShelfImageLoader` (headers, memory only). [V]
- **DevSync is a strict allow-list** (`App/DevSync.swift:35-48`; `DevSyncTests` assert it) and it
  runs **inside production 1.4.1**: until F5 ships, a Dev deploy copies only today's files and
  accounts, and a key production's `settings.json` lacks arrives in Dev as missing (= its default).
  Files and Keychain accounts not on the list are never touched in Dev. [V]
- **Tests.** One app-hosted target, Swift Testing. Helpers: `FakePlexServer`
  (`MMTVLTests/PlexAccountTests.swift:6`), `PlexTokenStore.inMemory`, `StubTunerProtocol`
  (`HDHomeRunAPITests.swift:8`, a `URLProtocol` with real redirects), `FakeLiveTV`,
  `makeSettingsModel` (`SettingsTestSupport.swift`). The scheme's testables hold only `MMTVLTests`.
  No local package with tests exists; a package doesn't inherit the app's MainActor default. [V]
- **Debug arguments.** `-settingsDemo`, `-powerMenuDemoCommands "a,b,…"` (replays `RemoteCommand`s,
  one a second, `AppDelegate.swift`), `-updatePreview <state>` (a fake engine). No screenshot
  tooling: an agent's shell can't send keys or capture the screen here. [V]

### C. The probe (`m17-probe`, never merged): what to port

Read with `git show m17-probe:<path>`. Everything is under `MMTVL/Plex/Probe/`, wrapped in
`#if MMTVL_DEV || DEBUG`.

| Probe code | Use in M18 |
|---|---|
| `PlexProbeModels.swift` (lenient `PlexProbeFields` reader; `Item`, `Media`, `Part`, `Stream` with HDR and `DOVI*` fields, `Decision`) | Port into `PlexKit` nearly as is (step B5) |
| `PlexProbeAPI.swift` (`isPlainKey`, `partURL` origin rule, section / metadata / decision requests, paging headers) | Port (B5, B9) |
| `PlexProbeNetwork.RefusesRedirects`, `CappedBody` (in `PlexProbeModel.swift:8-44`, `PlexProbeImages.swift:318`) | Port into `PlexKit`'s network (B4): redirects refused, https only, a streamed size cap on **every** response |
| `PlexProbeImages.swift`: `posterRequest`, `isUsableThumb`, SHA-256 names, `isCacheFileName`, `preparePrivateFolder`, `writePrivateFile`, `isJPEG`, `thumbnail` | Port (B8); drop the measurement passes |
| `PlexProbeGrid.swift`: `PlexProbeGridLayout` maths, `PlexProbePosterWindow` (decode window, nearest first, 4 decodes) ; `PlexProbeGridWindowed.swift` (grid B, 40 lines) | Reference for B8 and D5/D6. Known flaws to fix: no byte budget, slots never pruned, out-of-range decodes not cancelled, no repeat handling |
| `PlexProbeOptions.swift`: `base(caFile:)`, `isUsableToken`, `loadOptions` (`http-header-fields` per file, `stream-lavf-o=max_redirects=0`, `access-references=no`), `startOptions` | Reference for E1 |
| `PlexProbeTranscode.swift`: query items, session ids, `stopRequest`, the playlist origin rule (`checkedURIs`), HLS load options | Reference for B9, E2 |
| `PlexProbeDecisionCheck.swift` | Keep only the winning request (findings A) and `canTranscode` |
| `PlexProbePlayer.swift`, `PlexProbeLog.redacted(_:secrets:)`, `PlexProbeMeasures.swift` (`PlexProbePlaybackMeter`, `PlexProbeAudioOutput`), `PlexProbeFrameMeter.swift` | Reference for E1; the frame meter is reused by Grid Lab (C4) and F1 |
| `MPVVideoView.swift` changes: `renderer: String?` → `MPV_RENDER_PARAM_RENDERER`, `requestNewRenderContext()` | Port (B3) |
| `PlexProbeCatalog`, `…Model`, `…View`, `…Results`, `…DisplayModes`, grids A and C, the Settings and router hooks, the licence edits | Not ported |

### D. mpv packaging (Q47), checked 2026-12-09

- MPVKit: 1.0.0 (2026-07-25) and the prerelease 1.1.0-n9.0.2 both bundle mpv 0.41.0. PR #89 (mpv
  0.42) is open and probably can't build (mpv 0.42 needs libplacebo ≥ 7.387.0; `mpvkit/libplacebo-build`
  stops at 7.360.1). Nothing mentions 0.43. [V] [MPVKit releases](https://github.com/mpvkit/MPVKit/releases), [PR #89](https://github.com/mpvkit/MPVKit/pull/89)
- mpv 0.42.0 (2026-11-05) has the CoreAudio fix (PR #18679) but **not** the render API's `gpu-next`
  (PR #18845, master, for 0.43: client API 2.7, `MPV_RENDER_PARAM_RENDERER`, **`gpu-next` becomes
  the render API's default**, so an app that wants the old renderer must pass `"gpu"`). 0.43 has no
  date; mpv's last gaps between releases were 5–10 months. [V] [client-api-changes](https://github.com/mpv-player/mpv/blob/master/DOCS/client-api-changes.rst)
- libplacebo MR 962 (fixes mpv #18903, shader errors with VideoToolbox frames) is **still open**,
  in no release (head `172aff82`). Latest tag v7.387.0. [V] [MR 962](https://code.videolan.org/videolan/libplacebo/-/merge_requests/962)
- LGPL: static linking is allowed; the user must be able to relink (MMTVL is public and MIT, so its
  source is the relink material). The library sources "including whatever changes were used" must
  be offered **from the same place as the binaries**: a recipe pointing at upstream hosts isn't
  enough. FFmpeg's checklist adds: the exact source, a `changes.diff`, the configure line. MPVKit's
  scripts pass `--enable-version3` (gmp, gnutls), so the stack is LGPL **v3**. [V] [ffmpeg.org/legal](https://ffmpeg.org/legal.html)
- M17's binaries embed this Mac's build paths (the user name): `mpv-configuration`, FFmpeg's
  configure line, meson's cross file. Fix: build under a neutral path, `-ffile-prefix-map`,
  `strip -S`; check with `strings -a <lib> | grep -E '/Users/|/home/'` on every `.a`. **Unverified**
  until the rebuild (step B1). [V for the flags: Xcode 27's `clang --help`]
- SwiftPM: one `binaryTarget(url:checksum:)` per xcframework zip (29); the manifest's checksums are
  enforced at download; `Package.resolved` pins the package's revision, so `release.sh`'s
  "Package.resolved unchanged" check keeps working. A local `path:` package has no pin at all.
  GitHub release assets: < 2 GiB each. [V] **Unverified:** whether a cached artifact is re-checked;
  test with a wrong checksum (B3).
- Deinterlacing: with `hwdec=videotoolbox` mpv has no hardware deinterlacer; `deinterlace=auto`
  falls back to converting frames for `bwdif`, or logs "no deinterlace filter available".
  `hwdec=videotoolbox-copy` or software decoding is the safe pairing. **Unverified** on a file (E1). [V: `filters/f_auto_filters.c`]
- Audio device: `audio-device=coreaudio/<UID>`; the `audio-device-list` property lists
  `{name, description}`; `audio-fallback-to-null=yes` keeps playing when the device is gone. [V: mpv manual]

### E. The Plex API, read from the official spec (v1.2.5, [developer.plex.tv/pms](https://developer.plex.tv/pms/)), python-plexapi 4.18.3 and plex-api.rs

Nothing here was run against a server on 2026-12-09. **Step A1/A2 checks every "unverified".**

**A2's answers (the user's runs of 2026-12-09 and -10, Plex Check `490d566`; `plex-check.json`,
statuses and counts only). They overrule the bullets below where the two differ.**

- **Home users [A2].** v1 (XML, root `MediaContainer`) and v2 (JSON object: `users`, `guestEnabled`,
  `guestUserID`, `guestUserUUID`, `id`, `name`, `subscription`) both answer 200. Per user, both
  forms: `id`, `uuid`, `title`, `username`, `email`, `thumb`, `admin`, `guest`, `restricted`,
  `protected`, `hasPassword`, `restrictionProfile`; v2 adds `friendlyName`, `pin`, `updatedAt`.
  **`restrictionProfile` is empty for every managed user of this Home** (they are restricted by
  library sharing and label / rating filters): never key anything on it.
- **Switch [A2].** v1 `POST …/users/{id}/switch` → **201**, XML, the token in `authToken` and
  `authenticationToken`; v2 `POST /api/v2/home/users/{uuid}/switch` → **201**, JSON, `authToken`.
  A user without a PIN switches with no `pin`. **A wrong PIN: HTTP 401**, a body with `code` and
  `status` only, no token. Two switches with one client identifier return **the same token**. The
  admin can be switched to with their PIN (that is the PIN check for leaving a kids account).
  The admin's own token works after every switch. Still unverified: the lockout / 429 shape
  (never provoked), a form-body `pin` (the query form is what was run).
- **Exchange [A2].** `GET /api/v2/resources` with the switched token lists the server with its own
  `accessToken` (different from the user token and from the admin's server token). On this
  server the switched plex.tv token **also** answered `/library/sections` with 200 directly,
  unlike the forum report; the client still uses the exchanged server token (L10).
- **Restrictions, Q44 [A2]: enforced.** A show hidden from a managed user by a filter inside a
  library they are given (305 of 609 shows in theirs) is withheld on every route with a control:
  `/library/metadata/{id}` 404, search, the section's `all` (plain and `id=`-filtered, which the
  server honours), `/children`, `/allLeaves`, a season's children and an episode's metadata 404,
  **the show's and the episode's part files 403**. Libraries not shared: 404 / 403 the same way.
  No evidence either way (never a proof by construction): hubs, On Deck, Recently Added, related.
  **Limit:** `/photo/:/transcode` served the hidden show's poster and episode thumb (200) on a
  second run after the admin had requested the same images: the transcoder's cache isn't checked
  per user (inferred). Rule: an image request is built only from metadata the current user's
  token returned; the art cache is per user. The user's decision 2026-12-10: **Home users go
  ahead** (pending approval 4).
- **Browsing [A2].** 9 sections here: 5 movie, 2 show (**the first show section lists nothing**:
  empty sections are skipped in the navigation, D1), 1 artist, 1 photo. Paging works and the
  container has `totalSize`, `offset`, `size`. Movie sorts (9): `titleSort`, `addedAt`,
  `originallyAvailableAt`, `rating`, `audienceRating`, `duration`, `lastViewedAt`, `mediaHeight`,
  `random`; show sorts (8): `titleSort`, `originallyAvailableAt`, `rating`, `audienceRating`,
  `lastViewedAt`, `unviewedLeafCount`, `random` and one `episode.*` key: **a show section has no
  plain `addedAt` sort**. A sort has `key`, `descKey`, `default`, `defaultDirection`, `title`,
  `firstCharacterKey` (`/library/sections/#/firstCharacter`, no `type`: 27 entries for movies, 25
  for shows). Filters: movies 28, shows 15 (show keys carry `?type`); among them `genre`, `year`,
  `decade`, `contentRating`, `resolution` (movies), `unwatched` / `unwatchedLeaves`, `inProgress`
  (movies), `label`, `collection`, `studio`, `network` (shows). `/library/sections/{id}/all?type=4`
  lists episodes, sorted or not. Hubs: `/hubs/promoted` carries `home.continue`, `home.ondeck`,
  `home.playlists`, `home.popular`, `movie.recentlyadded.#`, `movie.recentlyreleased.#`,
  `movie.curated.#.#`, `tv.recentlyadded.#` (and music / photo / video ones to hide);
  `/hubs/sections/{id}` for movies: `movie.inprogress.#`, `movie.recentlyadded.#`,
  `movie.recentlyreleased.#`, `movie.recentlyviewed.#`, `movie.topunwatched.#`, `movie.genre.#.#`,
  `movie.by.actor.or.director.#.#`, `movie.curated.#.#`. Include flags: `includeExtras=1` adds
  `Extras`, `includeMarkers=1` adds `Marker`, `includeChapters=1` adds `Chapter` (on an episode;
  a movie's chapters came without it), **`includeOnDeck=1` added nothing** on a movie or an episode.
- **Playback [A2].** `PUT /library/parts/{id}?audioStreamID=&subtitleStreamID=` → 200. A stopped
  `POST /:/timeline` → 200; its answer holds `playbackState`, `viewOffset`, `viewCount`,
  `skipCount`, `size`; no `terminationCode` seen. Not run: a decision, a transcode, a ping.
- **Markers, chapters [A2].** Markers: `type` (`intro`, `credits`), `startTimeOffset`,
  `endTimeOffset`, `final`, `id`, `Attributes`. Chapters: `index`, `tag`, `startTimeOffset`,
  `endTimeOffset`, `thumb` (`/library/media/#/chapterImages/#`), `filter`, `id`; 8 of 12 movies had
  them.
- **Preview thumbnails [A2]: none found.** No part of 14 has `indexes` (JSON or XML), and
  `/library/parts/{id}/indexes/sd` and `…/sd/{ms}` answer 404 for the part tried, though the user
  says video preview thumbnails are on. **Unverified** whether BIFs exist for other items (the
  user to look in Plex Web on one film: a picture while scrubbing?). Fallback, already L-level
  design: E3's seek shows the target time without a picture when a part has no `indexes`; with
  it, the two endpoints above as documented.
- **Subtitles [A2].** A sidecar stream's `key` is `/library/streams/#` (the extension appended
  by the client as documented: not run).
- **Images [A2].** `thumb` `/library/metadata/#/thumb/#`, `art` `/library/metadata/#/art/#`;
  `Image` types here: `coverPoster`, `background`, `backgroundSquare`, `clearLogo` (URLs
  `…/thumb/#`, `…/art/#`, `…/squareArt/#`, `…/clearLogo/#`); **no `snapshot`**. An episode has
  `grandparentThumb`, `grandparentArt`, `parentThumb`. `UltraBlurColors`: `topLeft`, `topRight`,
  `bottomLeft`, `bottomRight`, on movies and episodes.
- **Still unverified for B5–B9, each with its fallback:** the 429 lockout's shape (treat any 429
  as `.rateLimited`; any other non-201 but 401 as a generic failure); a form-body PIN (use the
  query form that ran); preview thumbnails (above); the transcode decision, stop and ping (E2
  builds from the spec and is checked at TV sitting 2); `/hubs/metadata/{id}/postplay` and
  `/extras` (not run: Up Next falls back to the next episode from `allLeaves`).

- **Home users.** `GET https://plex.tv/api/home/users` (XML): per user `id`, `uuid`, `title`,
  `thumb`, `admin`, `guest`, `restricted` (managed), `protected` (has a PIN), `restrictionProfile`
  (`little_kid` | `older_kid` | `teen`). [S] Switch: `POST https://plex.tv/api/home/users/{id}/switch?pin=`
  → `authenticationToken` (v2: `POST /api/v2/home/users/{uuid}/switch`, JSON `authToken`). [S]
  The switched token got **401 on the server**; it must be exchanged at
  `GET https://plex.tv/api/v2/resources?includeHttps=1` for that server's `accessToken`. [S, a 2026
  forum thread] **Unverified:** the status of a wrong PIN, any lockout (plex.tv does answer 429
  "rate limit exceeded" for 10–20 min in general), whether each switch makes a new token or device
  entry, the v2 JSON shape, whether the admin can be "switched to" for a PIN check.
- **Restrictions.** Plex documents rating profiles for movie and TV libraries. [V, support article]
  **Unverified, and the design depends on it (Q44):** that the server filters *every* endpoint
  (search, hubs, related, a direct `/library/metadata/{id}`) for a managed user's token. Known hole
  [S]: with the server's "allowed without auth" network list set, LAN requests act as the owner.
- **Browsing.** `Accept: application/json`. Sections `GET /library/sections`; items
  `GET /library/sections/{id}/all?type=1|2|4` with the media query language (`sort=titleSort`,
  `:desc`; `genre=`, `year=`, `unwatched=1`…); `…/sorts`, `…/filters` (each filter's `key` lists its
  values); the jump list at the sort's `firstCharacterKey`; paging with `X-Plex-Container-Start` /
  `-Size` (check the response: paging may be ignored); hubs `GET /hubs/promoted?count=`,
  `/hubs/continueWatching?count=`, `/hubs/sections/{id}?count=`; metadata
  `GET /library/metadata/{id}`; `/children`, `/allLeaves`, `/extras`, `/related`; post-play
  `GET /hubs/metadata/{id}/postplay`; search `GET /hubs/search?query=&limit=`. [V] The include flags
  (`includeChapters`, `includeMarkers`, `includeExtras`, `includeOnDeck`) are in python-plexapi
  only. [S] **Unverified.**
- **Playback.** Decision `GET /video/:/transcode/universal/decision` (`path`, `mediaIndex`,
  `partIndex`, `directPlay`, `directStream`, `subtitles`, `protocol`, `offset`…); **no
  `audioStreamID` parameter: it uses the streams selected on the part.** [V] Stream choice
  `PUT /library/parts/{partId}?audioStreamID=&subtitleStreamID=&allParts=1` (0 = no subtitle). [V]
  The spec says not to rely on playing a part without a decision. [V] Timeline `POST /:/timeline`
  (`ratingKey`, `key`, `state=playing|paused|buffering|stopped`, `time`, `duration` in ms,
  `continuing`), header `X-Plex-Session-Identifier`; "whenever the play state changes, or… every 10
  seconds"; the answer may carry `terminationCode` / `terminationText`. [V] The server marks an item
  played from timelines at `LibraryVideoPlayedThreshold` (default 90 %). [V] `PUT /:/scrobble` /
  `/:/unscrobble?identifier=com.plexapp.plugins.library&key=`. [V] Transcode stop
  `/video/:/transcode/universal/stop?session=` [S]; a `ping` is **unverified** (timelines appear to
  keep a session alive).
- **Markers, chapters, thumbnails.** `Marker { type, startTimeOffset, endTimeOffset, final }`;
  `credits` is in the spec, `intro` implied. [V/S] Plex Pass on the server and the account. Chapters:
  `Chapter` elements. Preview thumbnails: `GET /library/parts/{partId}/indexes/sd/{offsetMs}` when
  the part's `indexes` says `sd` (a server setting). [V]
- **Subtitles.** A sidecar `Stream` has a `key`; `GET /library/streams/{id}.{ext}`. [V]
- **Images.** `GET /photo/:/transcode` (`url`, `width`, `height`, `minSize`, `upscale`, `format`
  = `jpg|png`, `quality`, `blur`, `opacity`, `background`, `saturation`); no WebP. M17's posters
  used a relative `url` with the token in a header: it works. [V] Metadata's `Image` array
  (`coverPoster`, `background`, `clearLogo`, `snapshot`) and `UltraBlurColors` (four hex corners,
  usable as an instant placeholder and background tint). [V]
- **Companion (Q43).** The documented LAN protocol (GDM + `/player/*`) is small, but Plex's own
  articles say it "does not apply to Plex for Mobile apps 2025.10 or higher", users report Plex
  HTPC and third-party players gone from the new apps' cast lists through 2026, and the cloud path
  is undocumented. [V articles, S reports] → not in M18.
- **Branding.** A third-party app may not use Plex or a variant in its name, Plex's icons, an
  orange/black play symbol, or copy Plex's look and feel; it may say it works with Plex. [V]
  [Plex trademarks and guidelines](https://www.plex.tv/about/privacy-legal/plex-trademarks-and-guidelines/)
  So: the *Plex* style follows the **structure** of Plex's TV interface, redrawn (D61), with our own
  accent colours; the tile and screens say "Plex" only as the name of the service.

### F. Design references for the two styles

Apple's numbers are from the HIG's own pages (read 2026-12-09). The Plex half is weaker:
plex.tv and support.plex.tv refused automated reads, so its facts are from the forums, search
excerpts and press; the user's Plex HTPC on the mini is the reference for anything marked
**unverified** (D61 allows building from watching it run; nothing is copied from it).

**Native style: how Apple lays out a media app on tvOS 26/27.**

- Safe area: 60 pt top and bottom, 80 pt sides. Grids: 40 pt between columns, at least 100 pt
  between rows; unfocused widths 6 columns 260 pt, 7 columns 217 pt, 8 columns 184 pt (2:3 posters:
  390, 326, 276 pt tall, derived). Titled rows get extra space above the title. [V]
  [HIG Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- Type (SF Pro; default 29, minimum 23): Title 1 76 / Title 2 57 / Title 3 48 / Headline 38 (all
  Medium), Subtitle 1 38 Regular, Callout 31, Body 29, Caption 1 25, Caption 2 23. [V]
  [HIG Typography](https://developer.apple.com/design/human-interface-guidelines/typography)
- Focus: the item rises, grows, tilts with parallax and shines; five distinct states; a label
  appears under the focused item (stated for Top Shelf rows; inside the TV app **unverified**).
  MMTVL's `parallaxFocus` and `glassRim` already do this. [V]
  [HIG Focus and selection](https://developer.apple.com/design/human-interface-guidelines/focus-and-selection)
- Liquid Glass belongs to navigation and controls, never the content layer; never glass on glass;
  the clear variant over media needs dimming behind it; tint only the primary action; image views
  and buttons take glass when focused. [V] [HIG Materials](https://developer.apple.com/design/human-interface-guidelines/materials)
- Navigation: the Apple TV app uses a **left sidebar** that is hidden until Back / Menu and closes
  on a choice, with the profile at its top (Search, Home, …, Library). A tab bar on tvOS is 68 pt
  tall, 46 pt from the top, translucent with the selected tab opaque. [V]
  [Apple TV User Guide](https://support.apple.com/guide/tv/navigate-the-apple-tv-app-atvb59b423ba/tvos),
  [HIG Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- Home: a full-bleed featured item, then Continue Watching, then more rows of tall glass-edged
  posters; a row's title is selectable. [V]
- Item page: Play, Add to Watchlist, Info, then episodes, trailers, related, cast and crew on
  scrolling down. The exact tvOS 26/27 layout (art full-bleed, logo lower-left, a glass button row,
  round cast portraits, information columns) is **unverified**: no Apple document shows it.
- Player: the title above the transport bar, glass controls on its trailing side, a thumbnail above
  the timeline while scrubbing, tabs below it (Info, Chapters, Continue Watching), left / right
  skip 10 s, skip actions at the bottom-trailing corner only while the bar is hidden, Up Next as a
  proposal with the video shrunk. Overlays small and brief (image retention). [V]
  [AVKit](https://developer.apple.com/documentation/avkit/customizing-the-tvos-playback-experience),
  [HIG Playing video](https://developer.apple.com/design/human-interface-guidelines/playing-video)
- tvOS 27 changed none of this that could be found. [S]

**Plex style: the structure of Plex's big-screen interface** (the classic one Plex HTPC runs; the
2025–2026 "new experience" went to top tabs and back to a side panel in 2026-08).

- A left side panel that collapses to an icon rail: pinned libraries, More, settings, the user;
  the pinned order drives the home rows. [S] Exact entries and order: **unverified**.
- Home: hub rows (Continue Watching, Recently Added per library); the focused item's art and
  details shown inline at the top, the background following it ("Modern Layout"). [S] Card shapes
  per row (16:9 with a progress bar against 2:3): **unverified**.
- Library: tabs Recommended / Library / Collections / Playlists / Categories (M18 builds the
  Library tab's grid only), an A–Z jump bar, sort and filter. [S] Their placement: **unverified**.
- Item page: a background of art colours or dimmed art; the poster or the title's logo; year,
  duration, ratings; Play, a "…" menu, the played toggle, audio and subtitle pickers, the summary;
  rows: seasons and episodes, Trailers & Extras, Cast & Crew, related. [S]
- Player: a seek bar over a bottom gradient; a playback settings menu (audio, subtitles, quality);
  Skip Intro and Skip Credits; Up Next during the credits with the video minimised and a countdown
  (15 s on TVs); "Passout Protection" after 2 hours. [S, a staff post of 2023-10-28]
- Users: a profile picker (avatars, initials when there is no picture) and a 4-digit PIN. [S]
- Themes: Dark, Light (a lighter default), High Contrast (true black), Moonlight (dark, blue
  accent), and a fifth, Bubble Gum (dark, pink). Appearance settings: Home Background (Artwork
  Colors | None), Details Background (Artwork Colors | Dimmed Art | None), a clock, Reduce Motion.
  [S] L16's Background option mirrors these.
- **Rules for this style (findings E, branding):** structure and behaviour only. No orange on
  near-black, no play-shaped mark, not Plex's typeface, SF Symbols for icons. Plex's guidelines
  also forbid copying its "look and feel", written about its web sites. **Question for step A4:**
  the style's on-screen label; "Plex" as a mode name isn't covered by the guidelines, "Classic" is
  the safer word.

## Design

### Branches, builds and the shape of the work (L1)

- **L1.** All code is on **`m18-plex`** (worktree `.claude/worktrees/m18-plex`, from `master`), one
  PR at the end (user, 2026-12-09: production moves to the new mpv only with the Plex client). Plan
  and master plan commits go on `master`. `master` is merged into the branch before every Dev
  build (`release.sh --dev` needs the branch's build number to equal `origin/master`'s), and each
  "Build N (Dev)" commit is brought to `master` before the next build (Q46). The probe branch
  `m17-probe` stays as a reference and is deleted at close-out.
- **Five phases.** A: checks and design. B: foundations (libmpv, `PlexKit`). C: the app shell,
  themes, users, Grid Lab → Dev build 1. D: browse screens. E: player. F: measure, review, Dev
  build 2 (3), release. A, B1 and B4–B9 don't wait for each other.

### libmpv (L2, D66)

- **L2.** Our own LGPL build, published in a **dedicated public repo, `dwolcot1/mmtvl-mpv`**
  (created in step B2 after the user's yes): the recipe (from `m17-probe:Vendor/MPVKit-local/BUILD.md`
  and `patches/`), a `Package.swift` with 29 `binaryTarget(url:checksum:)`s, and per release: the
  xcframework zips, a source tarball for each LGPL component as built (mpv, FFmpeg, libplacebo with
  MR 962 applied, fribidi; plus any other LGPL item the build lists), `changes.diff`, the configure
  lines, licence texts, `SHA256SUMS`. MMTVL pins it by exact version. Pins start at M17's rung A;
  re-pin only if B1 finds MR 962 merged (then libplacebo master at the merge) or a build fault.
- **L3.** Live TV passes `MPV_RENDER_PARAM_RENDERER = "gpu"`: with API 2.7 the default would
  silently move it to `gpu-next`. Plex passes `"gpu-next"`. Live TV's options don't change.
- **L4.** The app becomes **arm64 only** (`ARCHS = arm64`, all configurations): the frameworks are
  arm64 and both Macs are Apple silicon.

### `PlexKit` (L5–L9, D61)

A local Swift package, `Packages/PlexKit/` (swift-tools 6.2, macOS 26, Swift 6 mode, **no default
actor isolation**), depending only on GRDB (the same pin as the app). No `import` of anything in
MMTVL; no `os.Logger` subsystem of its own (a `PlexLog` closure is injected); no paths of its own
(folders are injected). Public API in outline:

```swift
// Network
public struct PlexTransport: Sendable {            // moved PlexNetwork, renamed
    public var send: @Sendable (URLRequest, _ maxBytes: Int) async throws -> PlexResponse
    public static func live() -> PlexTransport     // https only, refuses redirects, streamed cap
}
public struct PlexClientInfo: Sendable { identifier, product, version, deviceName, platformVersion }
public struct PlexServer: Sendable, Hashable { let url: URL; let machineID: String }   // origin only
public struct PlexCredentials: Sendable { let userID: String; let serverToken: String }  // never Codable, never logged

// API (pure request builders + decoders, like today's PlexAPI)
public enum PlexAPI { … today's members … }         // moved from the app, made public
public enum PlexBrowseAPI { sections, items(section:type:query:page:), sorts, filters, filterValues,
    firstCharacters, hubs(home|section|continueWatching), metadata(id:includes:), children, extras, related, postPlay, search }
public enum PlexHomeAPI { users, switchUser(id:pin:), resources }           // plex.tv
public enum PlexPlaybackAPI { decision, partURL, selectStreams, timeline, scrobble, unscrobble,
    transcodeStart, transcodeStop, sidecar(streamID:ext:), previewThumbnail(partID:offsetMs:) }

// Models (lenient decoding, every field optional, as PlexProbeModels)
public struct PlexSection, PlexItem (movie|show|season|episode|clip), PlexMedia, PlexPart, PlexStream,
    PlexHub, PlexMarker, PlexChapter, PlexRole, PlexImageRef, PlexBlurColors, PlexHomeUser, PlexDecision

// Stores
public final class PlexCacheStore: Sendable        // GRDB; rows scoped by (serverID, userID)
public actor PlexLibrary                           // stale-while-revalidate over API + cache
public final class PlexArtStore: Sendable          // encoded art on disk, fetch 8 at a time
@MainActor @Observable public final class PlexArtWindow   // decoded bitmaps for what is on screen
public actor PlexArtWarmer                         // whole-library warming while idle
public enum PlexPlaybackPlanner                    // pure: item + streams + decision → a PlaybackPlan
```

- **L5.** `PlexAPI`, `PlexNetwork` (as `PlexTransport`) and the pure parts of `PlexConfig` move
  into `PlexKit`; `PlexAccount` and `PlexTokenStore` stay in the app (main-actor, Keychain). Every
  request goes through one transport that is **https only, refuses redirects, and caps the body
  while streaming** (JSON 8 MiB, images 4 MiB, sidecars 4 MiB, plex.tv answers 1 MiB).
- **L6.** Keys from the server (section keys, rating keys, part and stream ids) must be 1–20 ASCII
  digits before they go into a path (`isPlainKey`); any URL built from a server-supplied path must
  stay on the server's own scheme, host and port (`partURL`'s rule) or it isn't requested. Image
  paths are allow-listed by pattern (step A2 fixes the list from what the server really returns).
- **L7. The cache** is `~/Library/Caches/<bundle id>/Plex/library.sqlite` (0700 folder; a cache:
  deleted and rebuilt if it won't open, like `EPGStore`), **not** Application Support, so DevSync
  never copies it. Tables: `section`, `item` (the JSON of a list item plus indexed `ratingKey`,
  `sectionID`, `type`, `titleSort`, `addedAt`, `parentKey`), `detail` (full metadata JSON),
  `hub` (ordered rating keys per hub), `listing` (ordered keys per section + query, with
  `totalSize`), each row keyed by **`serverID` + `userID`** and stamped `fetchedAt`. A restricted
  user never reads another user's rows; switching users changes the scope, it doesn't clear it.
  Sign-out and Settings → Plex → Clear Cache delete the file and the art folder.
- **L8. `PlexLibrary`** returns `AsyncStream<PlexSnapshot<T>>`: the cached value at once (marked
  `.cached(age)`), then the fresh one when the server answers; a failed refresh keeps the cached
  value and reports `.stale(error)`. Refresh rules: a screen's data on every entry when older than
  60 s; hubs and the opened item after every playback; a section's full listing when its
  `totalSize` or newest `addedAt` changed, else at most every 6 h.
- **L9. Art** (D62). `PlexArtStore`: `~/Library/Caches/<bundle id>/Plex/Art/`, file name =
  SHA-256(`serverID` + path + pixel size) + `.jpg`, 0600, written with `O_EXCL|O_NOFOLLOW` then
  renamed; requests carry the token in a header, ask for the **exact pixel size shown** (points ×
  the canvas scale × the backing scale, rounded up to a multiple of 2), `format=jpg`; JPEG only
  (`isJPEG`); at most **8** in flight, nearest the focus first; a failure is remembered 5 min.
  `PlexArtWindow` holds decoded `CGImage`s for the rows a screen says it wants (visible ± a margin,
  ahead in the direction of travel first), decodes off the main actor (4 at a time,
  `CGImageSourceCreateThumbnailAtIndex`), cancels decodes that fall out of the window, and has a
  byte budget. Provisional numbers until F1 measures them on the mini: margin 2 rows, budget
  96 MiB. `PlexArtWarmer` fetches every poster of every visible library at the grid size, and each
  item's background at 1920 wide for the first 40 items of each home hub, while nothing plays and
  no key was pressed for 10 s; it stops on any key. Placeholders while a bitmap decodes: the item's
  `UltraBlurColors` gradient, else the theme's tile fill; never a spinner.

### Users (L10–L13, D64; the user's answers of 2026-12-09)

- **L10. Who's watching?** Every time the Plex client opens from MMTVL's home screen (the tile or a
  shelf card) it shows the picker, **unless Plex was left less than 60 s ago** (`plexUserGrace`),
  in which case it reopens as the same user where it was. The grace ends early at a wake, a
  Power-off, the screen saver, a relaunch and a sign-out. A Home with one user and a signed-in
  account without a Home skip the picker. The sidebar (or its Native equivalent) has **Switch
  User**, which shows the same picker. *(The planner's reading of "60 sec timeout from Plex to home
  back to Plex before requiring pin again on user account and user switching": inside 60 s neither
  the picker nor a PIN is asked.)*
- **L11. PINs.** A user Plex marks `protected` (the main account included) asks for its 4-digit
  Plex PIN on the privacy keypad (`PINPad`); plex.tv's switch call checks it; **the PIN is never
  stored or logged**. Kids' accounts without a PIN open at once. 5 wrong PINs for one user lock
  that user's entry for 60 s (`PINLockout`, per user, in memory), which also keeps MMTVL under
  plex.tv's rate limit. **Backstop:** choosing an unrestricted user that has **no** Plex PIN asks
  for MMTVL's launcher PIN (D20) when one is set and the Home has at least one restricted user, so
  a child can't leave the kids account by picking an unprotected adult.
- **L12. The session.** `PlexSession` (app, main-actor): the current `PlexHomeUser` (id, uuid,
  flags; the title only in memory) and its `PlexCredentials`. On a pick: switch → exchange at
  `/api/v2/resources` for the chosen server's `accessToken` → the session. The **current user's**
  two tokens are kept in the Keychain as accounts **`plex-current-user-token`** and
  **`plex-current-user-server-token`** (replaced at each switch, removed at sign-out) so the home
  shelf works after a relaunch; other users' tokens aren't kept. The current user's id is
  `plex.json`'s new `currentUserID`. MMTVL never filters in the client: every call uses the
  current user's server token (D64).
- **L13. The home shelf is always the account's primary user's** (D64; the user's answer of
  2026-12-10, replacing "follows the last user picked"): Continue Watching on the home screen is
  loaded with the account's own tokens (`plex-token`, `plex-server-token`, the Plex Home admin),
  whoever was picked last and before anyone picks, as it works today with Plex HTPC. Titles and
  art of items a managed user couldn't see may show there: accepted by the user (playing still
  goes through the picker and the PIN). Its cards and images stay in the primary user's scope,
  separate from the session's. Selecting a card opens the client (picker and PIN by L10, focused
  on the primary user), then the item; if another user is picked instead, the item opens only if
  that user's own token can read it.

### Styles and themes (L14–L18, D63; Q48 answered: two full sets of screens)

- **L14. Two complete sets of screens** (user, 2026-12-09). Shared between them: `PlexKit`, the
  session, the player core, each screen's **content** type (what is loaded and shown), the focus
  helpers and the menu, keyboard, PIN and state components' *models*. Per style: each screen's
  **focus model** where the layout differs (a sidebar against a tab bar is a different focus
  graph), every **view**, and the token values. Files: `MMTVL/Plex/Screens/<Screen>/<Screen>Content.swift`,
  `…/PlexStyle/<Screen>PlexModel.swift` + `…PlexView.swift`, `…/NativeStyle/<Screen>NativeModel.swift`
  + `…NativeView.swift`. A screen whose two focus graphs turn out equal shares one model (decided
  per screen in step A7).
- **L15. Tokens.** `PlexTokens` is a struct of instance properties (colours, fonts, radii, spacing,
  sizes, durations), one static value per style and theme, carried in the environment
  (`\.plexTokens`) and pushed to the toast window like `glassStyle`. Every property has the **same
  name as a pen variable** in `design/plex.pen` (D63); screens read tokens only, never literals and
  never `Theme.` colours or fonts (layout constants that aren't themed, such as `Theme.canvasSize`
  and animation timings, may be reused). `PlexTokensTests` checks every theme is complete.
- **L16. Themes** are per style. Presets: **Dark** (default), **Light**, **High Contrast**,
  **Moonlight**, and **MMTVL Glass** (the default of *Native*). Custom options on top of a preset,
  each a small fixed set: **Accent** (12 swatches, none of them Plex's orange), **Background**
  (Solid, Tinted by Art from `UltraBlurColors`, Art Behind), **Navigation** (*Native* only: Side, the default, or Top; A4), **Panels** (D46's five glass steps;
  *Native* follows MMTVL's `glassStyle` unless overridden), **Poster Size** (Small 8 / Medium 7 /
  Large 6 columns), **Titles** (Under Focused Item, Under Every Item). Reduce Transparency forces
  solid panels in every theme. A4 (2026-12-09): the options stand; A5 adds bolder, more saturated presets beside these (names set in A5, listed in A7).
- **L17. Saved per Home user** in `plex-users.json` (`~/Library/Application Support/MMTVL/`):
  `{ "<user uuid>": { "style": "plex"|"native", "theme": "dark"|…, "accent": …, "background": …,
  "panels": …, "posterSize": …, "titles": … } }`; unknown values read as the defaults; no names, no
  tokens. Default style: **Classic** (`"plex"` in the file; A4, to be confirmed at A6). `"navigation": "side"|"top"` (*Native* only, default `side`) joins the saved keys. Changing the style
  inside Plex → Appearance rebuilds the client at its home; a theme change applies at once.
- **L18. Burn-in (D51).** Browse screens, the picker and paused or ended video are still screens
  (dim after 5 min, then the screen saver). Player overlays fade 15 s after the last press while
  paused (`Theme.pausedOverlayDuration`); Up Next counts down once and then leaves the still frame
  to the dimmer. No theme may show a permanent bright element over video.

### The app side (L19–L24)

- **L19. The tile and `plexClient`.** `settings.json` gains `plexClient`: `htpc` | `native`
  (Settings → Plex → Open Plex With; unknown values read as the default). **Default `htpc` in
  production, `native` in MMTVL Dev** (`AppVariant.isDev`), because production's sync rewrites
  Dev's `settings.json` at each deploy and production 1.4.1 doesn't know the key. The tile stays
  `.application("tv.plex.htpc")` in `launch-items.json` (findings B: a new kind would reset an
  older build's tiles); `AppRouter.open` and `activateShelfCard` open the client instead when
  `plexClient == native`, and the tile menu then hides Quit / Restart / Open Full Screen.
- **L20. One screen, `.plex`**, with `protocol PlexHosting` (like `LiveTVHosting`):
  `open(_ target: PlexOpenTarget)`, `handle(_:isRepeat:) -> PlexOutcome { handled, leave }`,
  `close()`, `stopPlayback()`, `isShowingVideo`, `isStill`, `typeText(_:)`, `submitText()`,
  `setAppVolume(_:muted:)`. `PlexModel` (`MMTVL/Plex/PlexModel.swift`) owns the navigation stack,
  the session and the player. **Back** pops a page; from the client's root Back leaves to MMTVL's
  home (unlike Live TV: nothing keeps playing). **Home** always leaves, stopping playback with a
  final timeline. **Menu** opens the focused item's menu. Channel Up / Down page lists.
- **L21. Components shared by both styles** (`MMTVL/Plex/Shared/`): `GridFocus` (columns, held-key
  rules), `RowsFocus` (stacked rows that remember each row's column), `MenuModel<Action>` (from
  `LiveMenu`: a window of 8 rows, paging, hover and click), `PlexStateContent` (loading / empty /
  error / signed-out). Mouse: hover focuses, a click selects, the wheel moves a row, on every
  Plex screen.
- **L22. Search** uses D41's `OnScreenKeyboard`; the phone's text field types into it while the
  Plex screen is open (added to `typeEdit`, `postReturn`, `launcherAcceptsText`).
- **L23. Logging.** Categories `Plex` (existing) and `PlexPlayer` (new). Never a token, PIN, link
  code, full URI, **user name, item title or file name**: rating keys, counts, statuses, the
  server's name and URI host only. mpv lines pass `MPVLogText.redacted` plus a secrets list (the
  token, the host, the session id), as `PlexProbeLog` did; mpv's `track-list` is read, never logged.
- **L24. Demo data.** Debug and Dev builds take `-plexDemo YES` (a `PlexTransport` that serves a
  bundled, made-up library: `MMTVLTests/Fixtures/Plex/` is test-only, so the demo set lives in
  `MMTVL/Plex/Demo/`, compiled under `#if DEBUG || MMTVL_DEV`, with generated gradient art, 600
  movies, 40 shows, 3 Home users, one with PIN "0000") and `-plexDemoCommands "select,down,…"`
  (replayed one a second, like `-powerMenuDemoCommands`). Every UI step's "Done when" names a
  `-plexDemo` state a person can open and compare with the pen frame. Read from the launch
  arguments only, never `UserDefaults`.

### The player (L25–L33)

- **L25. `PlexPlayer`** (`MMTVL/Plex/Player/PlexPlayer.swift`, main-actor): its own `MPVHandle` and
  `MPVVideoView`, made at first use and kept (D22: cores are never destroyed), separate from Live
  TV's pool; the Live TV preview is already stopped on other screens. Options = `MPVOptions.scriptsOff`
  + `vo=libmpv`, `hwdec=videotoolbox`, `idle=yes`, `keep-open=yes` (EOF holds the last frame for Up
  Next), `tls-verify=yes`, `tls-ca-file=/etc/ssl/cert.pem`, `audio-channels=7.1,5.1,stereo`,
  `sub-auto=no`, `blend-subtitles=no`, `demuxer-max-bytes=512MiB`, `demuxer-max-back-bytes=256MiB`,
  `video-sync=display-resample`, `interpolation=no`, `video-timing-offset=0`; renderer `gpu-next`;
  picture options at mpv's "auto". The display rate goes in as for Live TV (`DisplayRefresh`).
- **L26. The token reaches mpv only as a per-file option** (`http-header-fields`, length-quoted),
  with `stream-lavf-o=max_redirects=0` and `access-references=no` (transcodes: `yes`, with every
  playlist URI checked against the server's origin first); the URL must be https on the server's
  origin. `MPVHandle` gains `observe(_ name:)` / a `.propertyChanged(name)` event (mpv
  `mpv_observe_property`) for `time-pos`, `duration`, `pause`, `paused-for-cache`, `seeking`,
  `eof-reached`, `aid`, `sid`, and `node(_ name:)` returning JSON for `track-list`.
- **L27. Direct play first.** Plan for an item: pick the Media (the highest resolution; a version
  menu when there are several), set the part's selected streams on the server when the user chose
  other than the default (`PUT /library/parts/…`), ask the decision (Generic profile + a direct-play
  profile naming what the mini plays), then play the Part directly. If the decision refuses but
  the container and codecs are ones M17 played, play it directly anyway and log the codes (M17's
  4005 case). A **transcode** happens only when the user picks a quality in the player's menu
  (Original, 1080p 8 Mb/s, 720p 4 Mb/s) or direct play failed twice; **never offered for 2160p
  Dolby Vision or HDR** (the server can't keep up; the row says why). A seek inside a transcode
  restarts the session at the offset.
- **L28. Tracks.** Menus list the server's streams (language, codec, channels, forced, the
  server's `displayTitle`); the choice maps to mpv's track by `ff-index` = the stream's `index`
  (**unverified**; step A2 or E1 checks, fallback: order within the type) and is saved on the
  server. Sidecar subtitles are downloaded by `PlexKit` into
  `~/Library/Caches/<bundle id>/Plex/Subtitles/` (0600, deleted when playback ends) and added with
  `sub-add <file>`, so the token is never a global mpv option.
- **L29. Reporting.** One session id per playback (32 hex). `POST /:/timeline` on every state
  change and every 10 s while playing, `state=stopped` with the last position on every exit (a
  blocking send of at most 2 s at quit); a `terminationCode` in the answer stops playback with the
  server's text. The server marks watched; the item menu's Mark as Watched / Unwatched calls
  scrobble / unscrobble. Resume: a detail page shows **Resume from 1:02:03** and **Play from
  Beginning** when `viewOffset` is past 60 s and before the played threshold.
- **L30. Seeking.** Left / Right step 10 s, Rewind / Fast Forward 30 s; held, the step grows (10 →
  30 → 60 → 300 s) and the seek is sent 300 ms after the last press, with the target time (and
  the preview thumbnail when the part has `indexes`) shown meanwhile. A seek that hasn't drawn a
  frame in 8 s is cancelled: playback reloads at the position before it and a toast says "Can't
  skip in this file" (M17's remux). Chapters, when the item has them, are a menu.
- **L31. Audio output.** `settings.json` `plexAudioOutput`: `hdmi` (default) | `system`. `hdmi`
  sets `audio-device` to the first CoreAudio output whose transport is HDMI or DisplayPort (from
  the code behind `SystemPower.defaultOutputDevice` / `transportName`,
  `AVControl/PowerController.swift`), checked at every playback start, with
  `audio-fallback-to-null=no`; when there is none it follows the system and shows one toast, "Sound
  isn't going to the TV". Live TV is unchanged. MMTVL's `app` volume route reaches the Plex player.
- **L32. Interlaced files** (a video stream whose `scanType` is `interlaced`) load with
  `deinterlace=yes` and `hwdec=videotoolbox-copy`; when VideoToolbox refuses a file mpv already
  falls back to software. **Unverified** on the user's 1080i file: step E1's check, TV sitting 2.
- **L33. Skip and Up Next.** An `intro` marker shows **Skip Intro** while inside it, a `credits`
  marker **Skip Credits** (Select acts; both fade with the overlays). At a `final` credits marker,
  or at EOF, an episode shows **Up Next** (the next episode from the season's children, else the
  post-play hub's first item) with a 10 s countdown: Select plays now, Back cancels and stays.
  After 3 episodes started by the countdown without any press, "Still watching?" waits instead. A
  movie's end returns to its page. **Advanced Picture** (the player's menu → Advanced; also
  Settings → Plex): Renderer (gpu-next | gpu), Target Peak (Auto | 100 | 203), Tone Mapping (Auto +
  mpv's list), one step per Select, applied at once (a renderer change reloads at the position).

### New settings, files, Keychain accounts, log categories

| Kind | Name | Notes |
|---|---|---|
| `settings.json` | `plexClient` | `htpc` \| `native`; default by variant (L19) |
| `settings.json` | `plexAudioOutput` | `hdmi` (default) \| `system` (L31) |
| `settings.json` | `plexRenderer`, `plexTargetPeak`, `plexToneMapping` | Advanced Picture; defaults `gpu-next`, `auto`, `auto` |
| `plex.json` | `currentUserID` | the last Home user picked: **a hint only, never trusted** (approval 18, 2026-12-10); the id a session uses is the one stored with the tokens |
| App Support | `plex-users.json` | per-user style and theme (L17); added to DevSync's allow-list in F4 |
| Caches | `Plex/library.sqlite` (+ `-wal`, `-shm`), `Plex/Art/`, `Plex/Subtitles/` | safe to delete |
| Keychain | `plex-current-user` (approval 18, 2026-12-10: **one JSON item** holding the user's id, plex.tv token and server token, so they can't drift apart; it replaces the two separate accounts `plex-current-user-token` and `plex-current-user-server-token` named elsewhere in this plan) | L12; not synced to Dev |
| Log | category `PlexPlayer` | L23 |
| Launch arguments (Debug, Dev) | `-plexDemo`, `-plexDemoCommands`, `-plexCheck`, `-plexGridLab` | L24, A1, C4 |
| Package | `Packages/PlexKit` (local), `mmtvl-mpv` (remote, exact) replacing MPVKit | |

## Implementation steps

Every code step ends with the full suite
(`xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -derivedDataPath build test`), which must pass,
and the Staging configuration must build
(`xcodebuild -project MMTVL.xcodeproj -scheme MMTVL -configuration Staging -derivedDataPath build build`).
"Demo" means `open "build/Build/Products/Debug/MMTVL.app" --args -windowed YES -plexDemo YES` plus
the arguments the step names; an agent can launch it and read the log but **can't see the screen**:
on-screen comparisons are listed under *Manual verification* for the user and repeated at the TV
sittings.

### Phase A: checks and design

- [x] **A1. Plex Check** `[implementer]` `[security]`: branch `m18-plex`; files:
  `MMTVL/Plex/Check/PlexCheck.swift`, `PlexCheckView.swift` (both `#if DEBUG || MMTVL_DEV`), a
  Settings → System → Testing row, `-plexCheck YES`; tests `MMTVLTests/PlexCheckTests.swift`.
  - A screen with a list of checks, run one at a time with Select, each writing a line to
    `~/Library/Application Support/<variant>/plex-check.json` (0600): **statuses, counts, field
    names and booleans only; never a name, title, token, PIN or URL.** It uses the signed-in
    account's token from `PlexTokenStore` and its own minimal requests (ported probe network:
    https, no redirects, capped). Checks:
    1. Home users: status of `GET /api/home/users`; count; how many `restricted`, `protected`,
       `admin`; the field names present; the same for `/api/v2/home/users` (JSON).
    2. Switch to a user the tester picks (shown by position and flags; the name is on screen only):
       status; whether a token came back; for a protected user the PIN is typed on the keypad.
       **One** deliberate wrong PIN on request: status and error code. Switch twice: are the two
       tokens equal (compare hashes in memory)? Switch to the admin: status.
    3. Exchange at `/api/v2/resources`: status; does the chosen server appear with an
       `accessToken`; does the user token itself get 200 or 401 on the server's `/identity`-guarded
       `GET /library/sections`.
    4. **Restrictions (Q44).** The tester first opens one item the kids account must not see (as
       the admin, from a short list of the newest R / TV-MA items shown on screen) and one it may.
       Then, with the managed user's server token: `GET /library/metadata/{blocked}` (status,
       item count), `/hubs/search?query=<the blocked title>` (does any hub contain the blocked
       key), `/hubs/promoted` and `/hubs/continueWatching` and the section's `/all` (is the blocked
       key in any), `/library/metadata/{blocked}/related`, `/library/sections` (count against the
       admin's), `/photo/:/transcode` of the blocked item's thumb (status), the Part's file with
       `Range: bytes=0-1` (status). Result line per call: `allowed` | `denied` | `absent`.
    5. API forms, as the admin: do `includeMarkers=1`, `includeChapters=1`, `includeExtras=1`,
       `includeOnDeck=1` add those elements (field names found); the marker `type` strings seen
       across 20 episodes; `/library/sections/{id}/sorts` and `/filters` (counts, the keys' shapes);
       the `firstCharacterKey` path form; `/hubs/promoted`, `/hubs/sections/{id}`,
       `/hubs/continueWatching` (statuses, hub identifiers); `/hubs/metadata/{id}/postplay`;
       paging honoured (ask 5, count); the **path shapes** of `thumb`, `art`, `Image[].url`,
       `grandparentThumb`, chapter thumbs (as patterns with digits replaced by `#`);
       `UltraBlurColors` present; a part with `indexes`; a sidecar stream's `key` shape and
       `GET /library/streams/{id}.srt` (status, content type); `PUT /library/parts/{id}` with the
       streams already selected (status; no change made).
    6. Timeline: with a throwaway session id, `POST /:/timeline` `state=stopped` at the item's
       current `viewOffset` for one item the tester picks (status; the answer's field names). The
       tester is told this touches that item's progress by nothing (same offset).
  - Tests: every request builder (no token in a URL, plain keys only), the result file's schema
    (a test that fails if a title-like or URL-like string could be written: results are built from
    enums and integers), `denied` / `allowed` classification from canned answers.
  - Done when: the suite passes; `-plexCheck YES` opens the screen in a windowed Debug build;
    `grep -ci "plex.direct\|X-Plex-Token" plex-check.json` prints 0 after a run against
    `-plexDemo`'s server (step C1 adds that; until then against `FakePlexServer` in tests).
- [x] **A2. Run Plex Check** `[human]` (needs the Debug build signed in: Settings → Plex → Sign In).
  - The user runs checks 1–6 on the dev Mac (about 15 minutes, the kids account's PIN state
    needed), then the orchestrator reads `plex-check.json` and writes the answers into findings E,
    marking each "unverified" as answered, and fixes L6's image path list.
  - **If check 4 shows any `allowed` for the blocked item:** stop and ask the user (D64 rests on
    the server enforcing restrictions). Recorded options: refuse to enable Home users, or add a
    client-side block list as a second layer for the leaking endpoints.
  - Also by hand: on the user's phone, does the Plex app list Plex HTPC as a player today (Q43's
    last check; one line in *Deviations*).
  - Done when: findings E has no "unverified" that step B5–B9 depend on, or each remaining one is
    listed with its fallback.
- [x] **A3. Pen: tokens, themes, two styles' home and movie page** `[designer]`: file
  `design/plex.pen` (new; Pencil MCP only; load the `pencil` skill; save it yourself).
  - Read findings F and E's branding rules first. Read the variables of the user's `mmtvl.pen`
    (through Pencil) and reuse a variable's name where the meaning is the same.
  - Variables: every colour, radius, spacing, type size and duration the frames use, named as the
    Swift tokens will be (`plexBackground`, `plexSurface`, `plexTextPrimary`, `plexAccent`,
    `plexPosterCornerRadius`, …), as **theme modes** of one variable set: Plex-style Dark, Light,
    High Contrast, Moonlight; Native-style MMTVL Glass, Dark, Light, High Contrast, Moonlight.
  - Frames at 1920 × 1080, made-up titles and gradient or generated art only (no real artwork, no
    Plex logo, icon or font, none of Plex's orange): **Home** and **Movie page**, each in *Plex*
    style and *Native* style (4 frames), with the focus state drawn; one strip per style showing
    the home frame in each theme at reduced size; one frame showing the custom options (accent
    swatches, the three backgrounds, the poster sizes, titles on/off).
  - Done when: the frames exist and are saved; `design/plex.pen` holds no real title, name or
    address (checked by eye, D34's rule); a PNG of each frame is exported to the scratchpad and its
    full path given to the user.
- [x] **A4. The user approves the styles** `[human]`.
  - Before the frames are final the user looks at Plex HTPC on the mini for findings F's
    **unverified** layout points and says where the *Plex* frames should follow it.
  - Asked with the frames in front of them: each style approved or changed; the styles' on-screen
    names (findings F); **the default style**;
    the theme presets and custom options (L16); confirm "two full sets" (Q48) now that the
    difference is visible; whether *Native* follows MMTVL's `glassStyle`.
  - Done when: the answers are in *Decisions needed from the user* and L14–L17 are corrected.
- [x] **A5. Pen: the remaining frames, both styles** `[designer]`: `design/plex.pen`.
  - For each style: the shell (navigation collapsed and expanded, or the tab bar), Who's watching
    (3 and 6 users; a kids account; the focus state), the PIN keypad for a Plex user (D20's privacy
    keypad restyled with tokens; the wrong-PIN and locked states), the library grid (Small, Medium,
    Large posters; the sort and filter menus; the jump list; an empty and a loading state with
    `UltraBlurColors` placeholders), the show page, the season page with episodes (watched,
    in-progress, unwatched marks), search (keyboard, results, no results), the player (controls
    shown; paused; the seek target with a thumbnail; the audio, subtitle, quality, chapter and
    Advanced menus; Skip Intro; Up Next with its countdown; Still watching?; the error panel),
    Appearance, and the item menu. Each frame named `<Style> / <Screen> / <State>`.
  - Done when: as A3, and every state named in phases C–E's steps has a frame in both styles.
- [x] **A6. The user approves the full design** `[human]`. Done when: yes, or changes made and yes.
- [x] **A7. Re-plan checkpoint** `[doc]`: this file.
  - For each UI step in C–E: write the frame names, the token names its views use, and whether the
    two styles share a focus model (L14). Generate the token list (name, type, each theme's value)
    from the pen variables into the plan's appendix for step C2. No app code.
  - Done when: every `[designer]` step below names its frames; committed on `master`.

### Phase B: foundations

- [x] **B1. `mmtvl-mpv`: the build** `[implementer]` `[security]`: a new local git repo at
  `~/Developer/mmtvl-mpv` (not inside MMTVL's tree; nothing is pushed in this step).
  - Start from `git show m17-probe:Vendor/MPVKit-local/BUILD.md` and its `patches/`,
    `verify-checksums.sh`, `checksums.txt`. Make it a script (`build.sh`) that: works under the
    fixed path `/private/tmp/mmtvl-mpv-build` (no user name in any path), fetches every input by
    exact commit or checksum and verifies before running any of its code (M17's rule), adds
    `-ffile-prefix-map=<work>=.` to C, ObjC and asm flags, builds release without debug info,
    `strip -S`s each archive, keeps libcurl off and the LGPL-only flags (`-Dgpl=false`, no
    `--enable-gpl`, no `--enable-nonfree`), and writes: 29 `<Name>.xcframework.zip`, `SHA256SUMS`,
    `Package.swift` (29 `binaryTarget(url:checksum:)` for `https://github.com/dwolcot1/mmtvl-mpv/releases/download/<tag>/…`,
    products `MPVKit` → the same module names the app imports today, `Libmpv`), `sources/` (a
    tarball per LGPL component exactly as built, the patches, `changes.diff`, each configure line),
    `LICENSES/`, and `BUILD-INFO.md` (pins, tool versions, the licence each library reports:
    read FFmpeg's `FFMPEG_LICENSE`).
  - First check whether libplacebo MR 962 has merged; if so pin libplacebo master at the merge and
    drop the fork; else keep M17's pin.
  - `check.sh`: fails if `strings -a` on any archive, header, plist or `Package.swift` matches
    `/Users/|/home/` or the builder's login name; if any zip's hash differs from `SHA256SUMS`; if
    `nm` shows a GPL-only symbol list (libsmbclient, x264, x265) — none are built, the check
    proves it.
  - Security review of the recipe (fetch-then-verify order, no network code run before
    verification, no secrets, the published tree contains nothing from this Mac).
  - Done when: `build.sh && check.sh` exits 0 twice in a row from a clean work folder and the two
    runs' `SHA256SUMS` are equal or the differing files are listed with the reason; a test program
    links the frameworks and creates a render context with `gpu-next` and with `gpu`.
- [x] **B2. Create the repo and publish** `[human]` `[release]`.
  - **Ask the user** (outward-facing, twice: creating the public repo `dwolcot1/mmtvl-mpv`;
    publishing release `v0.43.0-dev.1`). Before the push: `gitleaks dir` over the tree with zips'
    text copied to neutral names (the `.gz`/`.zip` skip rule in `CLAUDE.md`), commits with the
    noreply address. Release assets: the zips, `SHA256SUMS`, the source tarballs.
  - Done when: `gh release view v0.43.0-dev.1 -R dwolcot1/mmtvl-mpv` lists every asset;
    downloading each zip and hashing it matches `Package.swift`.
- [x] **B3. MMTVL links the published libmpv** `[implementer]` `[security]`: files
  `MMTVL.xcodeproj/project.pbxproj` (package reference: remote `mmtvl-mpv`, exact version;
  `ARCHS = arm64` in every configuration), `…/swiftpm/Package.resolved`,
  `MMTVL/IPTV/Player/MPVVideoView.swift` (port `renderer` and `requestNewRenderContext()` from
  `m17-probe`), `MMTVL/IPTV/Player/LivePlayer.swift` (Live TV's layers set `renderer = "gpu"`, L3),
  `MMTVL/Settings/ThirdPartyLicenses.swift`, `MMTVL/Licenses/THIRD_PARTY_NOTICES.md` (exact
  versions, "modified" where patched, the source offer pointing at the release),
  `scripts/release-checks.zsh` if its code-item list needs it.
  - Tests: `ThirdPartyLicensesTests` passes with the new list; `MPVOptionsTests` unchanged and
    passing; new `MPVRendererTests/liveTVAsksForTheOldRenderer()` and
    `…/aLayerWithoutARendererPassesNone()`; `MPVScriptsOffTests` against the new core.
  - Checks by the implementer: a deliberately wrong checksum in a scratch copy of the manifest
    makes resolution fail (findings D); `xcodebuild -resolvePackageDependencies` then a build with
    `-disableAutomaticPackageResolution` succeeds.
  - Done when: the suite passes; Debug, Staging and Release build; with this Mac unlocked,
    `open build/Build/Products/Debug/MMTVL.app --args -windowed YES -liveTVMuted YES` then the MPV
    `log show` line shows "Playing after" and no "unable to set the input channel layout"
    (listed for the user if the screen is locked).
- [x] **B4. `PlexKit`: skeleton, network, the moved `PlexAPI`** `[implementer]` `[security]`:
  files `Packages/PlexKit/Package.swift`, `Sources/PlexKit/{PlexTransport,PlexClientInfo,PlexAPI,PlexFields,PlexLog}.swift`,
  `Tests/PlexKitTests/…`; the app: `MMTVL/Plex/PlexNetwork.swift` and `PlexAPI.swift` deleted,
  their users (`PlexAccount`, `ShelfImageLoader`, tests) import `PlexKit`; project: the local
  package reference, the app links `PlexKit`, the scheme gains `PlexKitTests`.
  - `PlexTransport.live()`: ephemeral session, a delegate that refuses redirects, refuses
    non-https, streams the body and cancels past `maxBytes` (port `CappedBody`).
    `PlexFields` = the probe's lenient reader. The moved `PlexAPI` keeps its behaviour.
  - Tests (`PlexKitTests`): `PlexTransportTests` with a `URLProtocol` stub: a redirect is returned
    as a 3xx, never followed; http is refused before a request is made; a body over the cap fails
    with `tooLarge` with and without `Content-Length`; cancellation. The existing `PlexAPITests`
    move into the package. `MMTVLTests/PlexAccountTests`, `TopShelfModelTests`,
    `ShelfImageLoaderTests`, `SettingsPlexTests` pass unchanged in behaviour.
  - Done when: the suite passes and its output shows `PlexKitTests` ran (if the scheme can't run a
    package's tests in this project, **unverified**, move the package's tests into
    `MMTVLTests/PlexKit/` with `import PlexKit` and record it).
- [x] **B5. `PlexKit`: models and the browse API** `[implementer]`: files
  `Sources/PlexKit/Models/*.swift`, `PlexBrowseAPI.swift`, `PlexQuery.swift` (sort and filter →
  query items), `PlexKeys.swift` (`isPlainKey`, the origin rule, the image path allow-list from A2);
  tests `PlexModelsTests`, `PlexBrowseAPITests`, `PlexQueryTests`, fixtures
  `Tests/PlexKitTests/Fixtures/*.json` (made-up titles, `.example` hosts).
  - Port `PlexProbeModels` and `PlexProbeAPI`; add hubs, sorts, filters, first characters,
    children, extras, related, post-play, search, markers, chapters, roles, images, blur colours.
  - Tests assert: every request's path, query and paging headers; no token in any URL; hostile
    keys and off-origin paths give no request; lenient decoding (missing, null, string-typed
    numbers); a hub answer in each form A2 recorded.
  - Done when: the suite passes.
- [x] **B6. `PlexKit`: Plex Home** `[implementer]` `[security]`: files `PlexHomeAPI.swift`,
  `Models/PlexHomeUser.swift`, `PlexHome.swift` (an actor: `users()`, `switchTo(user:pin:) ->
  PlexCredentials`, with the resources exchange and the server match by `machineID`); tests
  `PlexHomeTests`.
  - Use the forms A2 verified (v1 XML or v2 JSON; an XML answer is parsed with `XMLParser`, size
    capped, no external entities). Errors: `.wrongPIN`, `.rateLimited(retryAfter)`, `.notInHome`,
    `.serverNotShared`, `.unauthorized`. `PlexCredentials` and tokens have no `description`,
    aren't `Codable`, and no error carries them.
  - Tests: the list with each flag; a switch with and without a PIN; wrong PIN; 429; a user without
    access to the server; the token never appears in a thrown error's text.
  - Done when: the suite passes.
- [x] **B7. `PlexKit`: the cache and the repository** `[implementer]` `[security]`: files
  `PlexCacheStore.swift`, `PlexLibrary.swift`, `PlexSnapshot.swift`; tests `PlexCacheStoreTests`,
  `PlexLibraryTests`.
  - As L7 and L8. `PlexCacheStore.open(at:)` / `.inMemory()`; migrations v1; the folder 0700.
  - Tests: rows written for user A are invisible to user B and to another server; a corrupt file
    is replaced; `PlexLibrary` yields cached then fresh, keeps cached on failure, pages a section
    until `totalSize` and stops on a repeated page or 100,000 items, refreshes by L8's rules
    (injected clock), is cancellable; 5,000 cached items list in under 50 ms (a loose bound).
  - Done when: the suite passes.
- [x] **B8. `PlexKit`: the art pipeline** `[implementer]` `[security]`: files `PlexArtStore.swift`,
  `PlexArtWindow.swift`, `PlexArtWarmer.swift`, `PlexArtRequest.swift`; tests `PlexArtStoreTests`,
  `PlexArtWindowTests`, `PlexArtWarmerTests`.
  - As L9; port the probe's folder, file and JPEG code. `PlexArtWindow.setWanted(_ keys:focus:direction:)`.
  - Tests: the request (exact size, header token, no token in the URL); path allow-list; a symlink
    in place of the folder or a file is replaced, never followed; non-JPEG bodies are dropped; at
    most 8 fetches and 4 decodes in flight; out-of-window decodes are cancelled and their results
    dropped; the byte budget evicts farthest-first; the warmer stops on `noteActivity()` and never
    runs while `isPlaying`.
  - Done when: the suite passes.
- [x] **B9. `PlexKit`: the playback API** `[implementer]` `[security]`: files
  `PlexPlaybackAPI.swift`, `PlexPlaybackPlanner.swift`, `PlexTranscode.swift` (session ids, the
  playlist origin check), `PlexTimeline.swift`; tests `PlexPlaybackAPITests`,
  `PlexPlaybackPlannerTests`, `PlexTranscodeTests`.
  - The decision request in M17's winning form (findings A); `canDirectPlay` / `canTranscode` from
    the codes; the planner (L27) as a pure function over the item, the user's stream choices, the
    decision and a capability table (containers and codecs M17 played); `selectStreams`;
    `timeline`; `scrobble`; `sidecar`; `previewThumbnail`; transcode start / stop.
  - Tests: each request; the planner's table (direct play; 4005 with a known-good file → direct
    anyway; an unknown codec → transcode; 2160p HDR or Dolby Vision → never transcode; the user's
    quality pick); playlist URIs off the server's origin are refused; ports of the probe's
    `PlexProbeTranscodeTests` origin cases.
  - Done when: the suite passes.

### Phase C: the app shell, themes, users, Grid Lab

- [x] **C1. The Plex screen in the app** `[implementer]`: files `MMTVL/Plex/PlexModel.swift`,
  `PlexHosting.swift`, `PlexSession.swift` (a stub user until C3), `Plex/Shared/{GridFocus,RowsFocus,MenuModel,PlexStateContent}.swift`,
  `Plex/Demo/PlexDemoServer.swift` (L24), `PlexRootView.swift` (a placeholder page per route);
  changed: `Launcher/AppRouter.swift` (every seam in findings B), `Launcher/ScreenVideoLayout.swift`,
  `Launcher/TileMenu.swift`, `App/AppDelegate.swift`, `App/AppSettings.swift` (`plexClient`),
  `Plex/PlexAccount.swift` (a public `server() async -> (PlexServer, token)?`, https only),
  `Settings/*` (the Open Plex With row); tests `PlexModelTests`, `AppRouterPlexTests`,
  `GridFocusTests`, `RowsFocusTests`, `MenuModelTests`, `PlexDemoServerTests`, plus cases in
  `ScreenVideoLayoutTests`, `TileMenuTests`, `SettingsPlexTests`, `AppSettingsTests`.
  - Tests assert: with `plexClient == native` the tile and a shelf card open `.plex` and with
    `htpc` they launch the app as today; Home leaves and calls `close()`; Back at the root leaves;
    Power-off calls `stopPlayback()`; `.plex` is still when not showing video; the update idle
    gate counts Plex video; `plexClient` defaults by variant and unknown values fall back;
    `launch-items.json` is byte-identical after opening Plex (no new kind written).
  - Done when: the suite passes; Demo with `-plexDemoCommands "select"` from home logs
    `Plex: opened (demo)` in category `Plex` and Home returns.
- [x] **C2. Styles and themes** `[implementer]`: files `MMTVL/Plex/Theme/{PlexTokens,PlexStyle,PlexTheme,PlexThemeOptions,PlexUserPrefs}.swift`
  (values from A7's appendix), `plex-users.json` store; tests `PlexTokensTests` (every style ×
  theme defines every token; text on its background meets a contrast ratio of 4.5 in every theme,
  7 in High Contrast), `PlexUserPrefsTests` (defaults, unknown values, corrupt file → `.bak`).
  - Done when: the suite passes; no file under `MMTVL/Plex/Screens/` contains `Color(` or
    `Font.system(` (a test greps the sources, as `render-thread.test.mjs` does for Roku).
  - **A7.** The token list is [M18-design-reference.md](M18-design-reference.md) (133 variables, 17 modes: 8 Classic, 9
    Native; its opening rules say which pen variables get no Swift token and how opacity,
    durations and the 26 unbound size tokens are read). `PlexTheme` cases: Classic `dark`, `light`,
    `highContrast`, `moonlight`, `crimson`, `cobalt`, `emerald`, `violet`; Native the same plus
    `mmtvlGlass` (its default). `plex-users.json` also saves `navigation` (`side` | `top`, Native).
    Focus and selection tokens both styles must honour: `plexFocusFill` / `plexFocusText` /
    `plexFocusSecondaryText` (a focused row, button, tab, key), `plexFocusRing` /
    `plexFocusRingWidth` with `plexFocusSeparator` / `…Width` (a focused card or poster),
    `plexTabSelectedFill`, `plexSelectedStroke` / `…Width`, `plexSelectedMark` (selected, not
    focused), `plexAvatarFocusRing` / `…Width`, `plexError`, `plexMenuFill`, `plexRailFill`,
    `plexProgressFill` / `plexProgressTrack` / `plexProgressBuffered` / `plexProgressSeparatorWidth`.
    One accent-filled (focused) element on screen at a time.
- [x] **C3. Who's watching** `[implementer]` `[security]`; views `[designer]` in the same step:
  files `Plex/Users/{PlexUserPickerModel,PlexPINEntryModel,PlexSessionController}.swift`,
  `…/PlexStyle/*View.swift`, `…/NativeStyle/*View.swift`; changed `PlexSession.swift`,
  `PlexConfig.swift` (`currentUserID`, a hint only), `PlexTokenStore` (one Keychain account,
  `plex-current-user`: the user's id and both tokens in one JSON item; approval 18, 2026-12-10;
  requirements 1–13 under *Security requirements for phases C–F* apply),
  `PlexAccount.swift` (Continue Watching with the session's token; sign-out clears the session,
  both accounts, the cache and the art); tests `PlexUserPickerModelTests`, `PlexPINEntryModelTests`,
  `PlexSessionControllerTests`.
  - As L10–L13. `PlexPINEntryModel` wraps `PINPad` with an async `verify`; while plex.tv answers,
    presses are ignored and the dots pulse; `.wrongPIN` shakes and counts toward the lockout;
    `.rateLimited` shows "Try again in a few minutes".
  - Tests: the picker shows on open and not inside 60 s (injected clock); the grace ends at wake,
    Power-off, screen saver, sign-out; one-user Homes skip it; a protected user asks for the PIN;
    an unprotected kids user doesn't; the launcher-PIN backstop (set / not set / no restricted
    user in the Home); 5 wrong PINs lock that user only; tokens are replaced in the Keychain store
    at a switch and removed at sign-out; the cache scope changes with the user; no token, PIN or
    user title reaches a log line (a capturing logger).
  - Done when: the suite passes; Demo opens the picker, user 2's PIN "0000" enters, a wrong PIN
    shakes (frames `<Style> / Who's Watching / *`).
  - **From B6's security review (2026-12-10), required here:** (1) the PIN lockout escalates
    (each further run of 5 wrong PINs doubles the lock), its per-user counter survives a relaunch,
    and any `.rateLimited` locks that user for at least 10 minutes: 5 tries per 60 s, reset by a
    relaunch, covers the 10,000 PINs in about a day; (2) a pick has a generation (or cancels the
    older task): a switch that finishes after a newer pick is dropped, never applied to the
    session; (3) a user's `thumb` is fetched only over https from plex.tv's own hosts and never
    with `X-Plex-Token` to another host; (4) an error from `PlexHome.users()` never skips the
    picker: only an explicit one-user list or `.notInHome` does; (5) pass the owner's server token
    to `PlexHome` (`accountServerToken`) so a managed user can't be handed it. Tests for each.
  - **A7. Frames** (Classic / Native): Who's Watching 3 users `sLSkT` / `P7EcJx`, 6 users with a
    kids account focused `Qq8Ui` / `Y8GhFF`, a user locked `CienA` / `aNMlq`; PIN entry `CcM1w` /
    `G3kuno`, checking `t2o17h` / `sxOUd`, wrong `pMuF7` / `B0lnMK`, locked `KGazz` / `PHkIR`, rate
    limited `Z6WjpK` / `a5LNxn`, MMTVL's PIN as the backstop `f6oLO` / `W1kHDr`. **One focus model
    for both styles** on each (a row of avatars; D20's keypad graph). Tokens: the reference's
    "Who's Watching" and "PIN" lines; the avatar ring is `plexAvatarFocusRing` (never the accent),
    the wrong-PIN mark `plexError`.
- [x] **C4. Grid Lab** `[implementer]`: files `Plex/Lab/PlexGridLab*.swift` (`#if DEBUG ||
  MMTVL_DEV`; `-plexGridLab YES`, a Testing row), the ported `PlexProbeFrameMeter`; tests
  `PlexGridLabTests`.
  - The real pipeline (B7, B8) and grid B with the real library, in the *Plex* style's approved
    poster sizes. **Scroll modes**, switched with Menu: (1) M17's spring per row, (2) constant
    speed while a key repeats at 4, 6 and 9 rows/s, easing out on release, (3) as 2 with the
    posters' focus zoom suspended while moving. Margin 1, 2, 4 with Play/Pause. A 30 s scripted
    hold of Down and of Channel Down per mode writes one line to `plex-grid-lab.jsonl`: frame
    intervals p50 / p95 / p99, frames over 1.5×, blank-cell samples, peak decoded bytes, memory.
  - `GridFocus` takes `isRepeat` and exposes the mode's rule so D5 uses the winner unchanged.
  - Done when: the suite passes; Demo with `-plexGridLab YES` runs a script and writes a record.
- [ ] **C5. Dev build 1 and TV sitting 1** `[human]` `[release]` (after the user's yes:
  `scripts/release.sh --dev` in Terminal, `scripts/deploy-mm.sh --dev`).
  - Checks at the TV (receiver at −75 dB for sound checks, per the user's habit; TV and receiver
    off afterwards):
    1. **Live TV on the new libmpv:** a playlist channel, an antenna channel (5.1), Multiview with
       3 windows, the home preview, timeshift. `ssh mm "/usr/bin/log show --last 30m --predicate
       'subsystem == \"dev.mmtvl.launcher\" AND category == \"MPV\"' --info | grep -E 'Playing after|Stats|input channel layout'"`:
       starts under 1 s, no channel-layout error.
    2. **Who's watching** with the real Home: every user listed, the kids account opens without a
       PIN, the main account asks for its PIN, a wrong PIN shakes, leaving and returning inside
       and after 60 s, Switch User, the launcher-PIN backstop.
    3. **Grid Lab:** each scroll mode by hand and by script; the user picks the mode and speed
       (M17's go condition 3); the records are copied back and read.
  - Done when: the user's answers and the records' numbers are in *Deviations*; `GridFocus`'s
    default mode and D62's margin are set from them; `--switch prod` returns the TV (ask).

### Phase D: browse screens

Each `[implementer]` step builds the content type, both styles' focus models and their tests;
each `[designer]` step builds the two views against A7's frames and tokens. A view step is done
when the suite passes, Demo opens the named state with the named commands in both styles (set
with `-plexDemoStyle plex|native`), and the state is added to *Manual verification*.

- [x] **D1. Shell and navigation: models** `[implementer]`: `Plex/Screens/Shell/`. Routes: home,
  a library, search, appearance, switch user; the libraries are the server's movie and show
  sections in the server's order (others hidden); the route stack; where focus lands on Back.
  Tests `PlexShellModelTests` (both styles' graphs; a section that disappears; a restricted user
  with one library).
- [x] **D2. Shell and navigation: views** `[designer]`.
  - **A7. Frames.** Classic: rail collapsed `QHEFF`, Back with the rail expanded over a deep grid
    `bWsMX`, Back on Home `xcXWC`, Switch User focused `h4lyWF`, a kids profile with one library
    `Jfo5H`. Native: closed `V0XEK8`; Side: `qlgHJ` (over Home), `e6Kcv` (over a deep grid), kids
    `XNMa7`; Top: `qA7tp` (over Home), `NIbwY` (over a deep grid), the profile menu `mZrSQ`.
    **Three focus models** (D1): Classic's rail (a column Back moves focus to), Native Side (an
    overlay sidebar: profile, Search, Home, the libraries, Appearance), Native Top (an overlay tab
    bar: avatar, Search, Home, the libraries; Switch User and Appearance in the avatar's profile
    menu). The rule for all three (user, A4): **Back never leaves the client, only Home does**; on
    Home or a library's top level Back shows the navigation in place at any scroll position, focus
    on the current entry; Back again (or moving off it) closes it and returns to the same item,
    the list where it was; inside a page Back steps out one level first. Native's form comes from
    `plex-users.json` `navigation` (default `side`). Tokens: the reference's "Shell and navigation"
    lines (`plexRailFill` Classic only; `plexTabBarFill`, `plexNavDim`, `plexTab…`,
    `plexNativeSidebarWidth`, `plexSidebarItemHeight` Native only).
- [x] **D3. Home hubs: models** `[implementer]`: `Plex/Screens/Home/`. Continue Watching, On Deck,
  then Recently Added per library, from the hub endpoints A2 confirmed; rows remember their
  column; Select opens the item's page (an episode: its page, with Play focused); Play/Pause plays
  at once; Menu: Play from Beginning, Mark as Watched / Unwatched, Go to Show. The art window
  wants the focused row ± 1. Tests `PlexHomeContentTests`, `PlexHomeModelTests` (cached first then
  fresh without a focus jump; an empty hub is skipped; a hub that shrinks under the focus).
- [x] **D4. Home hubs: views** `[designer]`.
  - **A7. Frames:** Classic `VnB0C`, Native `pO3vM` (focus on a Continue Watching card); every
    theme: the strips `O4e37o` / `r1O7NO`. Item menu on a card: `KLenZ` / `XVVt2` (one shared
    `MenuModel`). **Focus models differ:** Classic shows the focused item's details inline at the
    top beside its rail; Native has a featured hero with Play / Watchlist and page dots above the
    rows. Classic's posters here are its Medium size (200 × 300); Continue Watching cards are 16:9
    with a progress bar (`plexProgress…`) in both. Tokens: the reference's "Home" lines.
- [x] **D5. Library grid, sort, filter, jump: models** `[implementer]`: `Plex/Screens/Library/`.
  `PlexLibraryContent` (the listing from `PlexLibrary`, the chosen sort and filters per user and
  section, kept in `plex-users.json`), `GridFocus` with C5's scroll rule, the jump list (focus
  moves to the first item of a letter), sort (the server's sorts) and filter (Unwatched, Genre,
  Year, Resolution, Content Rating: the server's filters that A2 saw, values fetched on open)
  as `MenuModel`s, Channel Up / Down page. Tests `PlexLibraryContentTests`, `PlexLibraryModelTests`
  (5,000 items; a sort change keeps nothing stale on screen; a filter with no results; the window
  of wanted art follows the direction of travel; held-key rule).
- [x] **D6. Library grid: views** `[designer]`: windowed rows as grid B; placeholders from
  `UltraBlurColors`.
  - **A7. Frames** (Classic / Native): Medium `XrWVY` / `vvB6x`, Small `LOFd9` / `ipv5r`, Large
    `RZw5c` / `PO7It`, sort menu `xzyX4` / `KH5MA`, filter menu `CrUxL` / `y5cfq`, jump list
    `B67l5U` / `ibc0s`, empty `Pi7cF` / `cw9WC`, loading `R696nE` / `Oq6RN`. **One focus model for
    both styles** (the grid; a header with Sort, Filter, A–Z); columns 8 / 7 / 6 from the per-style
    poster size tokens. Menus and the jump list sit on `plexMenuFill` (opaque in Classic, dark
    frosted glass in Native: no poster text may read through). Tokens: the reference's "Library"
    lines.
- [x] **D7. Movie, show, season pages: models** `[implementer]`: `Plex/Screens/Detail/`. Movie:
  Play / Resume, Play from Beginning, Trailer (the first extra), Watched toggle, version, audio
  and subtitle pickers (saved on the server), summary, cast (shown only), extras, related. Show:
  Play (the on-deck episode), seasons, related. Season: episodes with marks; Menu on an episode.
  The page's background is the item's art, requested at 1920 wide. Tests
  `PlexDetailContentTests`, `PlexDetailModelTests`.
- [x] **D8. Movie, show, season pages: views** `[designer]`.
  - **A7. Frames** (Classic / Native): movie `H35m9` / `P2Q9t`, scrolled to extras and related
    `X6BxIe` / `GRu7n`, audio picker `ww1XQ` / `Hy1AP`, subtitles picker `aswXX` / `q2wpr`, version
    picker `NxuzF` / `P7dfM`; show `A1MirB` / `ERH0g`; season `MKDKT` / `ENu6H`; episode `B0Tk8` /
    `HLi5N`; item menu on an episode `rFNa9` / `rRNNq`. **Focus models differ per style** on all
    four pages (the item menu's is shared). Rules from A4–A6: each fact once per page; selectable
    Video / Audio / Subtitles are dropdowns below Resume with a position bar and the time left;
    Classic's pickers open as a right-hand side sheet, Native's as glass popovers beside the
    picker row; the season page has a Resume row and no stream pickers (the show page carries
    them for its on-deck episode); Native's season page has season tabs. Tokens: the reference's
    "Movie page", "Show page", "Season page", "Episode page" and "Item menu" lines.
- [x] **D9. Search** `[implementer]` `[designer]`: `Plex/Screens/Search/`. The keyboard (L22), a
  300 ms debounce, `/hubs/search` with `limit=12`, results grouped Movies, Shows, Episodes; phone
  text and Return (opens the first result). Tests `PlexSearchModelTests`; `AppDelegate`'s three
  phone closures covered in `AppRouterPlexTests`.
  - **A7. Frames** (Classic / Native): keyboard `DwO0Q` / `oLHFJ`, results `chMan` / `JSAYy`, no
    results `SxQjU` / `J70QT1`. **One focus model for both styles** (the 7-column keyboard, then
    results on the right). Tokens: the reference's "Search" lines.
- [x] **D10. Appearance and Settings → Plex** `[implementer]` `[designer]`: `Plex/Screens/Appearance/`
  (style, theme, the options of L16, applied live, saved per user); `Settings/SettingsModel+Pages.swift`
  and friends: Open Plex With, Home (N users; the current user's position, not name), Audio Output,
  Advanced Picture, Clear Plex Cache (a confirm page; shows the cache's size), the footer text.
  Tests `PlexAppearanceModelTests`, `SettingsPlexTests` cases.
  - **A7. Frames** (Classic / Native): options with a live preview `Pj8ud` / `T1u4d`, theme
    presets `lTsny` / `LJPjf`, accent swatches `QdhN3` / `vPt9s`, Native's Navigation (Side | Top)
    `X7rBKE`; every custom option at once: `aSBga`. **One list model for both styles** (Native has
    one more row, Navigation); the preset grid differs only in count (8 against 9). The row that
    opened a grid shows the selected tint while the grid has focus. **No frame exists for
    Settings → Plex** (MMTVL's own Settings pages, D42's layout: nothing to design) **or for E6's
    shelf hint.** Tokens: the reference's "Appearance" lines.

#### Feedback round 2 (2026-12-14): D20–D24

From the user's pass over the Debug build on the dev Mac (real server, windowed, then full screen
from the green button). The findings, with their evidence, are the 2026-12-14 entry under
*Deviations & questions*; read it first. Every step: the suite passes (3312 tests at `db77626`,
more after), Debug and Staging build, no new string reaches an unsigned Release build that names
a demo or a lab. Logs keep L23: counts, statuses and milliseconds only, never a title, a name, a
host, a path or a URL. PlexKit's tests live in `MMTVLTests/PlexKit/`.

- [x] **D20. Sharp hero art** `[implementer]`: files
  `MMTVL/Plex/Screens/Home/PlexHomeModel.swift`,
  `Packages/PlexKit/Sources/PlexKit/PlexArtRequest.swift`, `MMTVL/Plex/PlexSession.swift`, tests
  `MMTVLTests/PlexHomeModelTests.swift`, `MMTVLTests/PlexKit/` (the art request's tests).
  1. **Native Home's hero at the screen's pixels** (overrides approval 52's second half).
     `PlexHomeModel.backgroundKey(_:scale:)` (`PlexHomeModel.swift:691`) asks Native's hero at
     the fixed `heroArtWidth = 1920` (`:89`). Remove the constant and the `style == .native`
     branch: both styles use `self.size(geometry.background, scale)` (the canvas × the canvas
     scale × the backing scale, capped at 4096 by `PlexArtSize(points:canvasScale:backingScale:)`).
     On the TV (canvas 1, backing 2) that is 3840 × 2160, as the item page already asks
     (`PlexDetailArtGeometry.background`). A page opened from the hero then reuses the same key
     (D14's placeholder rule is unchanged).
  2. **The window's budget.** A 3840 × 2160 bitmap is 33 MB; `PlexArtWindow.Limits.byteBudget`
     is 96 MiB (`PlexArtWindow.swift:33`), and Home holds the hero, the one it fades from, and
     the cards. Give the windows `PlexSession` makes (`PlexSession.swift:149`) a budget of
     **192 MiB** (one named constant in `PlexSession`; the package's default stays 96 MiB).
     Test: with two 4K backgrounds and 40 poster keys wanted, none is dropped for the budget.
  3. **JPEG quality.** `PlexArtRequest.request(for:on:credentials:client:)` adds
     `quality=90` for `.jpeg` keys (the parameter is in the server's spec, findings E "Images";
     its default is **unverified**). PNG requests are unchanged. The cache's file names don't
     change, so files already on disk stay (they are replaced as they age out; Clear Plex Cache
     drops them at once). Update the request's tests (the exact query string).
  - Done when: `PlexHomeModelTests` shows Native's hero key at the background's pixel size for
    scales (1, 2), (2, 1) and (0.667, 1), and at most 4096 on a side for (2, 2); the request test
    has `quality=90`; the suite passes. 👤 the hero by eye, full screen.
- [x] **D21. Item pages: art for every row, extras, cast** `[implementer]` `[security]`: files
  `MMTVL/Plex/Screens/Detail/{PlexDetailModel,DetailContent,DetailViewParts}.swift` (and the
  styles' views under `Detail/NativeStyle`, `Detail/PlexStyle` if a card is drawn there),
  `Packages/PlexKit/Sources/PlexKit/{PlexKeys,PlexArtWindow,PlexArtStore,PlexLibrary}.swift`,
  `Packages/PlexKit/Sources/PlexKit/Models/PlexRole.swift`; tests `PlexDetailModelTests`,
  `PlexDetailContentTests`, `PlexArtWindowTests`, PlexKit's keys tests.
  1. **Every row's first cards are fetched when the page opens.** `PlexDetailModel.updateArt`
     (`PlexDetailModel.swift:1247`) wants only the focused row and its neighbours
     (`order = [index, index + 1, index - 1]`, or `[0]` above the rows), so Related's posters
     start loading when the focus reaches the row. Keep the decoded window as it is, and add a
     **disk warm**: when the rows arrive (and when a row is added by the related answer), every
     row's first `artColumnsAround + 1` cards' base keys that the window doesn't want go to
     `PlexArtStore.image(for:priority:)` at the warmer's priority (as `PlexItemPrefetcher.warm`
     does, `Shared/PlexItemPrefetcher.swift:175`), undecoded, cancelled on close, cover and
     teardown. Reuse the prefetcher's helper rather than a second copy. Test: a page with three
     rows and the focus on Play asks the store for the first cards of all three.
  2. **An extra without a picture gets one.** A landscape card's key is `posterPath ??
     backgroundPath` (`cardKey`, `PlexDetailModel.swift:1140`); an extra has a `thumb` and no
     `art`. When the store's answer for an extra's thumb is `.refused` or `.failed`, the card
     shows the **page item's own background** at the card's size, dimmed, with the play glyph
     the card already draws; until either arrives it shows the page's blur colours
     (`PlexArtView`'s `blurColors`, `Shared/PlexArtView.swift:9`), never an empty tile. For
     that, `PlexArtWindow` keeps why a key settled without an image: a new
     `public func outcome(for key: PlexArtKey) -> Outcome?` (`.refused`, `.failed`; nil while
     loading or when an image is held), filled where `settled.insert` runs
     (`PlexArtWindow.swift:204`, `:213`, `:247`) and cleared with `settled`. The fallback key is
     wanted only for cards whose own key has an outcome. Tests: the window's outcomes; a page
     whose extras' thumbs are refused wants the fallback keys and `cardImage` returns them.
  3. **Art outcomes in the log.** Ten seconds after a page's rows arrive (once per page), one
     line at notice level: `Plex: item <ratingKey> art: extras <shown>/<wanted> (<refused>
     refused, <failed> failed), related …, cast …`. This is what tells a missing thumbnail
     (refused) from a slow server (failed, or still loading), on the real server.
  4. **A cancelled save isn't an error.** `PlexLibrary` logs `Plex cache: couldn't store …`
     (`PlexLibrary.swift:317`, `:479`) when the save throws; a prefetch cancelled by a move
     throws `CancellationError` there (seen once in the session's log, with the item stored
     fine by the next read). Rethrow or return quietly on cancellation; keep the error line for
     real failures. Test with a cancelled task.
  5. **Cast pictures from `http://` links** `[security]`. `PlexKeys.checkedRemoteImage`
     (`PlexKeys.swift:122`) requires `https://`; older agents' metadata names
     `http://image.tmdb.org/t/p/original/<hash>.jpg`. Accept `http://` **only** when the host is
     one of `remoteImageHosts` and no port is given, and hand the server the same URL with
     `https://` (the three hosts all serve https). `PlexImagePath(checkingRemote:)`
     (`PlexArtRequest.swift:44`) still checks provenance against the string as decoded, and its
     `rawValue` is the upgraded URL; `isRequestable` and `PlexArtRequest.request` keep checking
     the upgraded one. `isRemoteImageOffList` counts an `http://` link on an unlisted host as
     off-list. Nothing else about the rule changes (no new host; `thetvdb.com`, 6 of 2,419
     pictures in the cache, stays out: pending approval). Tests: `http://image.tmdb.org/...`
     passes and is requested as `https://`; `http://` with a port, a user, another host or an IP
     literal is refused; the item page's "with pictures" count rises for a fixture of `http://`
     links. `security-reviewer` reviews 5 (and 1's new requests: same scope rule as the warmer).
  - Done when: the tests above pass with the suite; Demo's movie page (`-plexDemo YES`) still
    matches its frames (`P7dfM`, `GRu7n`) with pictures present. 👤 on the real server: a movie
    whose extras had empty tiles, its Related row, a movie from an older agent (cast pictures),
    and the new log line.
- [x] **D22. Libraries ready before they are opened** `[implementer]`: files
  `MMTVL/Plex/PlexSession.swift` (or a new `MMTVL/Plex/Shared/PlexLibraryPrewarmer.swift`),
  `MMTVL/Plex/PlexModel.swift` (the hook), tests `MMTVLTests/PlexLibraryPrewarmerTests.swift`.
  After Home's **fresh** answer of a session (`PlexHomeModel`'s "(fresh)" apply for the `.home`
  scope; once per session and again after 15 minutes at most), in the background and one
  library at a time, in the navigation's order, for each listed, non-empty movie or show library:
  1. drain `library.hubs(.library(sectionKey:))` (`PlexLibrary.swift:105`) so its Recommended
     rows are in the cache (a first visit then draws "(cached)" at once);
  2. drain the library's default listing (the same call the library page makes at open, default
     sort, no filters), so the grid's first page is in the cache;
  3. put on disk, at the warmer's priority and undecoded, the posters of the first
     `artColumnsAround + 1` cards of each Recommended row and the grid's first two rows, at the
     sizes those pages ask for (`PlexDetailArtGeometry` / the library's geometry from the
     current tokens and `PlexPixelScale`), through `PlexArtStore.image(for:priority:)`.
  It stops on a cover by the player, a user switch, sign-out, a 401, Clear Plex Cache and
  teardown (security requirement 10: a switch drops it with the old session), never runs while
  a key is held (the gate `PlexItemPrefetcher` uses), and yields to any open: a page's own
  loads have a better priority. Log one line per library: `Plex: prewarm library <key>: <rows>
  rows, <items> items, <images> images in <ms> ms`. F1's whole-library warmer is unchanged and
  comes later; this is only the first screenful.
  - Done when: `PlexLibraryPrewarmerTests` (a fake library and store: the calls made, the
    order, the stops, nothing for an empty library, nothing twice inside 15 minutes) and the
    suite pass. 👤 after Home has sat for a few seconds, opening a library never visited shows
    its rows and posters at once.
- [x] **D23. The audio chip names the format** `[implementer]`: files
  `MMTVL/Plex/Screens/Detail/DetailContent.swift`, tests `MMTVLTests/PlexDetailContentTests.swift`.
  The user's choice (2026-12-14): **one chip, format + layout**. `badges`
  (`DetailContent.swift:369`) appends `channelText(media.audioChannels)` only. Add
  `static func audioText(_ media: PlexMedia) -> String?` and use it there and in
  `versionDetail` (`:656`, in place of `codecText` + `channelText`), and for the Audio picker's
  rows if they build their own text (check `PlexDetailPicker`'s rows):
  - **The stream:** the version's audio stream (`PlexStream`, `kind == .audio`) with
    `selected == true`, else `isDefault == true`, else the first; with no streams, the
    version's own `audioCodec`, `audioProfile`, `audioChannels`.
  - **The name**, from `codec` and `profile` (both lower-cased at decode), first match wins:
    profile contains `atmos` → "Dolby Atmos"; profile contains `dts:x` → "DTS:X"; `truehd` →
    "Dolby TrueHD"; `eac3` → "Dolby Digital+"; `ac3` → "Dolby Digital"; `dca` or `dts` with
    profile `ma` → "DTS-HD MA", `hra` → "DTS-HD HRA", `es` → "DTS-ES", `96/24` → "DTS 96/24",
    else "DTS"; `aac` → "AAC"; `flac` → "FLAC"; `alac` → "ALAC"; `mp3` → "MP3"; `opus` → "Opus";
    `vorbis` → "Vorbis"; a codec starting `pcm` → "PCM"; anything else `codecText`'s fallback.
    Seen in the user's cache: `eac3` (with and without `dolby digital plus + dolby atmos`),
    `ac3`, `dca` with `ma`, `dts`, `ma + dts:x`, `truehd` (with and without
    `dolby truehd + dolby atmos`), `aac` `lc`. **Unverified:** the profile strings for DTS-HD
    HRA, DTS-ES and 96/24.
  - **The layout:** `channelText` of the stream's `channels` (Mono, Stereo, 5.1, 7.1, "N ch").
  - **The chip:** "<name> <layout>"; with only one of the two, that one; neither: no chip.
    Examples: "Dolby Atmos 7.1", "Dolby Digital+ 5.1", "DTS-HD MA 5.1", "DTS:X 7.1",
    "AAC Stereo". The chip describes the file's track; what the Mac outputs (PCM for the
    lossless formats, Q42) is the player's subject, not the chip's.
  - Done when: `PlexDetailContentTests` has a case per row of the table plus the stream choice
    (selected over default over first) and a version with no streams; Demo's movie page still
    fits its frame's badge row (`oY9zl`) in both styles with "Dolby Atmos 7.1" (check for
    truncation at 1280 × 720). 👤 by eye on the real server.
- [x] **D24. Text at the display's pixels when the canvas is magnified** `[implementer]`: files
  `MMTVL/Launcher/AppRouter.swift`, `MMTVL/Plex/PlexRootView.swift`, `MMTVL/Plex/PlexPixelScale.swift`,
  tests `MMTVLTests/` (the pixel scale's tests; a source test for the sites).
  The user (2026-12-14): text should be "rendered in 4k to match the display resolution instead
  of scaling". The whole app is laid out on 1920 × 1080 points and drawn with one `scaleEffect`
  (`AppRouter.swift:1952`; the tile and power menus at `:1904`, `:1923`). SwiftUI rasterises
  text and effect layers at the environment's `displayScale` and the transform then magnifies
  them: on a 3840-point-wide 1x display (the dev Mac, full screen) every glyph is a 1x bitmap
  drawn 2x. On the TV (canvas scale 1, backing 2) nothing is magnified.
  1. In those three places, inside the scaled content (below `scaleEffect`, so the content sees
     it), set `.environment(\.displayScale, backing * max(scale, 1))`, where `backing` is the
     real display scale read **outside** the override (`@Environment(\.displayScale)` in
     `AppRouter`'s root view) and `scale` is `Theme.scale(for:)`. A canvas scale of 1 or less
     changes nothing (the TV, the 1280 × 720 window).
  2. **Plex's art sizes must not change.** `PlexRootView` computes `PlexPixelScale(canvas:
     backing:)` from `displayScale` (`PlexRootView.swift:28`), which would now be the
     overridden value and double every request. Add `@Entry var plexBackingScale: CGFloat?`
     beside `plexCanvasScale` (`PlexPixelScale.swift:23`), set by `AppRouter` to the real
     backing scale, and have `PlexRootView` use it (falling back to `displayScale` when nil).
     Test: canvas 2 with a real backing of 1 gives a pixel scale product of 2, not 4.
  3. *(As built, 2026-12-14: the override is **off by default** and `-canvasNativeText YES` turns it on in Debug and Dev; item 4's stop rule.)* A Debug and Dev launch argument `-canvasNativeText NO` turns the override off, so the
     two can be compared (`AppEnvironment`'s pattern for `-windowed`).
  4. **Unverified:** that SwiftUI on macOS 26 / 27 re-rasterises text under `scaleEffect` at an
     overridden `displayScale`. If the user sees no difference, try in this order and stop at
     the first that works: the same override on the hosting view's root (`KioskWindowController`'s
     `rootView`); replacing `scaleEffect` for the canvas with a layer-backed container whose
     `layer.contentsScale` is `backing × scale` and whose sublayer transform does the scaling.
     If none works, leave the argument defaulting to off, record it under *Deviations*, and
     stop: a real-size layout of every screen is out of scope for M18.
  5. Live TV's overlays scale inside `LiveTVRootView` and YouTube isn't scaled; both are out of
     scope here (recorded as a follow-up if the fix works).
  - Done when: the suite passes; a source test pins that each `scaleEffect(Theme.scale` site in
    `AppRouter.swift` sets `displayScale`; with the override on, Plex's art keys are byte for
    byte what they were (the test in 2). 👤 the user compares full screen on the dev Mac with
    and without `-canvasNativeText YES` (as built: off by default; no difference is expected) (Plex Home, an item page, MMTVL's Settings), and the TV
    at the next Dev build (it should look as before).

#### Feedback round 3 and real-size layout (2026-12-14): D25–D44

From the user's look at the Debug build of `f6047a2` (dev Mac, real server, full screen) and the
answers of decisions 31–33. The findings are the "2026-12-14, feedback round 3" entry under
*Deviations & questions*; read it first. The same rules as round 2: the suite passes after every
step, Debug and Staging build, logs keep L23, PlexKit's tests live in `MMTVLTests/PlexKit/`.
**Order:** D25, D26, D27 (done or in flight); then D28 → D42 in order (one working tree: they
share `Theme`, `CanvasUnit` and the hosts; D32–D37 touch separate folders and may run side by
side in worktrees once D31 has passed, D38–D41 likewise); D43 any time after D26; D44 only after
D43's answers and a yes from the user. Phase E follows D42, so the player's views (E5) are
written real-size from the start.

- [x] **D25. Item pages: every row's posters are decoded before they show** `[implementer]`:
  `PlexDetailModel.updateArt` wants every row's window (the remembered column ± `artColumnsAround`,
  at most 17 cards) for every focus, after the background, poster, logo, the focused row and its
  neighbours, then the cast; rows are therefore held for the visit. Row cards fade a late picture
  in (`PlexDetailMotion.crossfade`, nothing with Reduce Motion). Built as `1c9b554`.
- [x] **D26. The art cache's file names carry the encoding version** `[implementer]` `[security]`:
  files `Packages/PlexKit/Sources/PlexKit/{PlexArtRequest,PlexArtStore}.swift`, tests
  `MMTVLTests/PlexKit/`. Reverses D20 item 3's "the cache's file names don't change".
  `PlexArtRequest.fileName(for:scope:)` / `filePrefix` hash scope + path only, so a JPEG cached at
  quality 75 before D20 is served for ever (a file in use is never evicted). A named version
  constant beside `jpegQuality` goes into the hashed text ("bump when a request parameter that
  changes the bytes changes"); all sizes of a path still share a prefix (refusals rely on it); two
  users' keys never resolve to one file (security requirement 10); old-named files are swept once
  or provably age out; `hasCached`, the warmers' skip and the window agree with the new name.
  - Done when: a file under the old name for the same scope, path and size is not returned (a
    request is made, "cached" says no); prefix and scope tests hold; old files are removed or age
    out; the suite passes. 👤 the four heroes named in the findings, after a relaunch.
- [x] **D27. Real-size layout, spike** `[implementer]`: test code only (`MMTVLTests/`). A committed
  offscreen render helper (backing 1; black-pixel count, edge energy, the bitmap) and measurements:
  (A) 40-pt text under `scaleEffect(2)`: plain, true 80-pt, and **counter-scaled** (the leaf laid
  out with font × s inside `scaleEffect(1/s)`, reporting size ÷ s) at s = 2, 1.5, 0.667, with
  multi-line, truncated and symbol cases; (B) which non-text layers are soft against their
  true-size twin (SF Symbol, 2-pt stroke, capsule edge, gradient rim, bitmap image, compositing
  group, shadow, blur); (C) a composite built ×2 with no `scaleEffect` against the magnified one,
  and byte-equality at scale 1.
  - Done when: the tables are in *Deviations*; the helper is in the suite. Counter-scaling
    "passes" within 5 % of true size (5593 / 50.1M on D24's fixture). Decision 33: D28–D42 are
    built either way; a pass only means `.canvasFont` can sharpen text on screens not yet migrated.
- [x] **D28. `CanvasUnit`, `CanvasHost`, the switch** `[implementer]`: files new
  `MMTVL/DesignSystem/CanvasUnit.swift`; `MMTVL/Launcher/AppRouter.swift` (`:1924` tile menu,
  `:1947` power menu, `:1982` canvas), `MMTVL/IPTV/LiveTVView.swift` (`:49`; `CanvasGeometry`
  `:5-16`), `MMTVL/DesignSystem/OverlayToast.swift` (`:162`, its own `NSHostingView` `:98`),
  `MMTVL/App/AppEnvironment.swift`, `Theme.swift`; tests.
  1. **The rule (master plan D67, written at D42):** everything outside a view's `body` (tokens,
     metrics, models, focus engines, art sizes, tests) stays in canvas units; a value is
     multiplied by the environment's unit exactly once, where it is handed to SwiftUI or AppKit.
     MMTVL's own modifiers and initialisers (`glassRim(cornerRadius:)`, `parallaxFocus`, `size:`
     parameters) take canvas units and convert inside.
  2. `CanvasUnit`: a `nonisolated` struct, points per canvas unit: `u(CGFloat)`, `u(CGSize)`,
     `u(CGRect)`, `u.font(CanvasFont)`; `@Entry var canvasUnit` defaults to 1; it absorbs
     `CanvasGeometry.windowRect(forCanvasRect:in:)` (the mpv video rects and Live TV's overlay
     must use one conversion: a pure test compares them).
  3. `CanvasHost`: one view at all five sites with the same structure in both modes:
     `.environment(\.canvasUnit, k)`, `.frame(1920k × 1080k)`, `.scaleEffect(s / k)`,
     `.frame(window)`; magnified is k = 1, real size is k = s (`s = Theme.scale(for:)`, width
     only, `Theme.swift:10`). One structure, so switching never changes view identity.
  3a. **Pixel snapping (from D27):** at a non-integer unit (1.5, 1.333, the 1280-wide window's
     0.667) SwiftUI puts layers on fractional pixels and glyphs are resampled (sharpness
     0.72–0.80). `u(…)` therefore rounds its result to the device pixel (`1 / displayScale`),
     and `CanvasUnit` carries the display scale; at unit 1 and 2 the rounding changes nothing
     (pinned by a test), so the TV and the dev Mac full screen are exact.
  4. `CanvasLayout.isRealSize(_ family:)`: a static set of migrated families, empty in this step.
     `-canvasRealSize NO` (Debug and Dev, `-windowed`'s pattern) forces k = 1 everywhere.
  5. Remove D24's `CanvasTextScale`, `-canvasNativeText` and their tests. `plexCanvasScale` stays
     s in both modes; `plexBackingScale` goes (`displayScale` is real again).
  - Done when: the suite passes; a source test pins that no `.scaleEffect(Theme.scale` remains
    outside `CanvasHost`; `artKeysAreUnchanged` passes at canvas 2 / backing 1 and 1 / 2; pure
    tests for `CanvasUnit` (1280/1920, non-finite input) and `CanvasHost`'s numbers at s = 1, 2,
    0.667. Nothing on screen changes.
- [x] **D29. Font specs** `[implementer]`: files `Theme.swift` (39 fonts: 36 `Font.system(size:)`,
  3 text styles at `:35`, `:50`, `:51`), `MMTVL/Plex/Theme/PlexTokens.swift` (`font(size:weight:)`
  `:366`, 150 calls), `CanvasUnit.swift`. The 39 become `CanvasFont(size:weight:)`; the three text
  styles (`clockFont`, `tileTitleFont`, `tileCaptionFont`) become explicit sizes; `PlexTokens`
  gains `fontSpec(size:weight:)`; `.canvasFont(_:)` is `.font(.system(size: spec.size × u))`. **No
  counter-scaling** (D27: exact only at whole scales, breaks with a container font or an inner
  frame): text on a screen becomes sharp when its family is migrated.
  - Done when: a render test shows each of the three text-style tokens pixel-identical to its
    explicit replacement at scale 1 (if not, keep the style at scale 1 and record it); the suite
    passes.
- [x] **D30. DesignSystem and every font site** `[implementer]`: files `Glass.swift`,
  `ParallaxFocus.swift`, `OnScreenKeyboardView.swift`, `OverlayToast.swift`, `QRCodeImage.swift`;
  then the 284 `.font(` sites in 36 files (a rename to `.canvasFont`; literal sizes at
  `TopShelfView.swift:195,207`, `PINEntryView.swift:33`), moving any container-level font to its
  leaves.
  - Done when: the scale-1 identity test (D31's test 1, built here for a few fixtures) passes;
    nothing on screen changes yet (the hosts still magnify).
- [x] **D31. Pilot: power menu, tile menu, PIN** `[implementer]` (about 60 sites, two of the five
  hosts): convert the length sites to `u(…)`, give default-spacing stacks an explicit spacing
  (102 app-wide use the system default, which is in points), add the families to the migrated
  set. **Build the three mechanical tests** every later step reuses:
  1. **Scale-1 identity (the TV's guarantee):** a fixture hosted at 1920 × 1080, magnified (k = 1)
     and real (k = 1): byte-equal bitmaps.
  2. **Layout equivalence at scale 2:** hosted at 3840 × 2160 both ways, the two layer trees walked
     in parallel with public `CALayer` API: every rect within 0.01 pt, text layers within 2 % of
     width with the same line count (D27: SF's tracking moves widths by up to 1.8 % between
     units, and line heights don't scale linearly: 235 → 240 over 5 lines). A missed `u(…)` shows as a half-size rect.
  3. **Sharpness:** the real-size render's edge energy ≥ 1.5 × the magnified render's on a
     text-heavy fixture (D24 saw 1.78 ×). All three are built on D27's `CanvasRender`
     (`MMTVLTests/CanvasRenderKit.swift`); it can't see blur, shadows, materials, Liquid Glass or
     `.drawingGroup()` content, so those stay 👤.
  - Done when: all three pass for these screens. 👤 full screen with and without
    `-canvasRealSize NO`. **Stop and report if test 2 can't be made reliable** (fallback: bitmap
    comparison after a 2× box downsample).
- [x] **D32–D37. One family per step** `[implementer]`, each: convert its length sites, add it to
  the set, run the three tests on its fixtures, wrap its `ProgressView().controlSize(.large)` in
  `.scaleEffect(u.value)`. **D32** Settings (64 sites, 3 files; `matchedGeometryEffect` at
  `SettingsRowView.swift:147`). **D33** the toast panel (its unit comes from its own screen) and
  the YouTube overlay (`YouTubeView.swift:26-33`, today unscaled: half size at scale 2).
  **D34** Launcher: home, top shelf, carousel, onboarding (162 sites, 9 files; `HomeLayout`).
  **D35** Live TV root, banner, menu, search (91 sites; the fourth host; `ProgressView` at
  `LiveTVView.swift:78,133,244`). **D36** the guide (116 sites; `Theme.swift:420-425` hard-codes
  measured text widths: a fit test for the time and channel-number columns at 0.667 and 2).
  **D37** Multiview (30 sites; `MultiviewView.swift:54`).
- [x] **D38–D41. The Plex screens** `[implementer]`, the same recipe (847 of the 1,392 sites;
  `tokens.plex…` 971 lines in 26 files, `Plex…Metrics.` 387 lines; models keep building layouts
  from unscaled tokens, `PlexModel.swift:983-984`, `:1313`, `:1701`, `:1743`; a view never
  recomputes geometry from multiplied tokens: `ceil(25 × 1.25) × 2 = 64` but `ceil(50 × 1.25) =
  63`). **D38** shell, shared menus and art views, Who's watching (`PlexWhoView.swift:170`).
  **D39** Home and Search. **D40** Library and Grid Lab (`LibraryViewParts.swift:374-375` mixes
  tokens and layout in one expression). **D41** Detail, Appearance, Plex Check
  (`PlexDetailBadgeFitTests` copies the views' rows: keep it in step).
- [x] **D42. Cleanup and docs** `[implementer]` `[doc]`: remove the `scaleEffect` from `CanvasHost`
  and the migrated set; remove `-canvasRealSize` (test 1 replaces it); a source test over `MMTVL/`
  that fails on a length-taking call without `u(` (allowlist: `.infinity`, unitless); update
  `CLAUDE.md`'s canvas convention and `Theme.swift:3-4`; add **D67** to the master plan's §4:
  "the 1920 × 1080 canvas is the design unit, not the layout size. Views lay out at the window's
  real size; a canvas unit is `window width ÷ 1920` points. Models, tokens and tests stay in
  canvas units; views convert at the SwiftUI call. Replaces the single `scaleEffect`."
  - Done when: the suite and all three tests pass for every family. 👤 the dev Mac full screen
    and the 1280 × 720 window (no clipped or newly truncated text, hairlines visible); the TV at
    the next Dev build looks exactly as before.
- [x] **D43. Art audit** `[implementer]` `[security]`: a seventh Plex Check, or a Dev/Debug tool
  beside it (`MMTVL/Plex/Check/PlexCheck.swift`, `apiForms` `:1784`; opened from
  `SettingsModel+Pages.swift:326` or `-plexCheck YES`). For each movie and show of the current
  user's libraries: ask the transcoder for `art` with `upscale=0` at 4096 (a variant of
  `PlexArtRequest.request`, `PlexArtRequest.swift:228`, `upscale=1` at `:244`; not cached, or under
  its own name), read the declared size from the header (`:296–327` already does), and list the
  titles under 2560 wide **on screen only** (never logged: L23), idle, two at a time, cancellable
  (the warmer's manners, `PlexArtWarmer.swift:13,16`). It also answers, read-only and with the
  owner's token, what D44 needs: the shape of `GET /library/metadata/{id}/arts` entries, whether
  `upscale=0` returns the native size (and with `minSize=1`), and the status a managed user's
  token gets on `…/arts`. Recorded as statuses, counts and field names only.
  - Done when: tests with a fake server (sizes read, the list, cancel, nothing logged but counts);
    the suite passes. 👤 run it on the real server; the answers go into findings E.
- **D44–D47: better backgrounds (decision 34, 2026-12-16; replaces the earlier single D44).**
  D43's answers: 1033 of 1524 backgrounds are under 2560 wide; the server never upscales;
  `…/arts` lists about 17 alternatives per item with `key`, `provider`, `ratingKey`, `selected`,
  `thumb` and **no size**. The user's choices: a per-item picker and restore in the item menu, a
  bulk restore in Settings, and an **opt-in idle task** that upgrades soft backgrounds by itself
  (this reverses the earlier "never automatic"); movies, shows, **seasons and collections**;
  restore = the exact previous entry and lock state, else the server's default; the managed-user
  audit run is dropped (owner only makes it moot).
  **Research (2026-12-16; code `file:line` on `m18-plex`; the API from Plex's spec v1.2.5 at
  developer.plex.tv/pms and, secondary, python-plexapi 4.18.3):**
  - *The write.* `PUT /library/metadata/{id}/art?url=<v>`: `v` is http(s), `metadata://`,
    `media://`, `upload://`, `default://`, or one of the listed choices (python-plexapi's
    `select()` sends the entry's `ratingKey`); "the server may store the first usable choice
    instead"; 200 / 400 / 500; "generally only the admin". Lock and unlock:
    `PUT /library/sections/{section}/all?type=<n>&id=<id>&art.locked=0|1`; lock state is read from
    the item's `Field` list, which `PlexItem` doesn't decode today (`PlexItem.swift:17-19` has
    `librarySectionID` and `type`). `GET …/arts` itself isn't in the spec. PlexKit's only PUTs
    are playback (`PlexPlaybackAPI.swift:143`, `:253`).
  - *"No `provider`" isn't "the user's choice"*: it also covers `media://` (embedded or local)
    and legacy-agent entries; `upload://` marks an upload; **a locked `art` field before MMTVL's
    write** is the best sign of a choice made by hand.
  - *Menus.* `MenuModel` (`Plex/Shared/MenuModel.swift:7-95`) has no submenu or confirm; the
    detail page's More menu is `PlexDetailMenuAction` (`Screens/Detail/DetailContent.swift:94-103`,
    rows `:461-476`, `PlexDetailModel.swift:805-819`, performed `:904-922`); cards
    `PlexHomeMenuAction` (`Screens/Home/HomeContent.swift:118-123`, `:363-378`); the library grid
    `LibraryModel.swift:109`, `:901-911`. No row is gated by user today, and the Plex client has
    no confirm step; the write pattern to copy is `PlexDetailModel.setWatched` (`:987-1003`). A
    picker with thumbnails, sizes and a confirm is a new overlay beside `.picker` (`:122`,
    `:834-857`; view `DetailViewParts.swift:1063`).
  - *Owner.* `PlexHomeUser.isAdmin` is plex.tv's Home admin, **not** the server's owner: the
    server can be a shared one (`PlexAPI.Resource.owned`, `PlexAPI.swift:78`, not kept in
    `plex.json`, `PlexConfig.swift:6-33`). Keep `owned`, and treat the server's refusal as final.
  - *Reuse.* `PlexArtAudit.swift` (`request` `:35-62`, `declaredSize` `:98-104`, `measure`
    `:275-311`, `probeArts` `:319-344`; public, compiled into Release, unused there);
    `PlexArtAuditRun.swift` is wholly `#if DEBUG || MMTVL_DEV` (listing `:224-266`, movies and
    shows only). `measure` takes a `PlexImagePath`, which only exists for allow-listed shapes
    (`PlexArtRequest.swift:33-45`, `PlexKeys.swift:46-58`, remote hosts `:92-93`): **measuring an
    alternative needs a new allowed shape with its own provenance** (an entry of the `…/arts`
    answer for that item, from the owner's token). `artsShape` (`:127`) reads names only: an
    entry parser is new. `PlexArtStore.removeCached` (`:181-189`) drops the old file.
  - *Idle.* `UpdateIdlePolicy` (`Updates/UpdateIdlePolicy.swift:2-39`) and
    `AppDelegate.updateIdleSnapshot()` (`:602-616`) are pure and reusable; the updater's loop
    (`SoftwareUpdater.swift:453-488`) is a one-shot trigger, so a long task needs its own stop:
    `AppRouter.handle`'s wake (`:955-959`), `noteInputSincePowerOff` (`:495-497`),
    `screensDidWake` (`:456-462`). Every idle window ends the Plex grace (`:458`, `:477`, `:513`),
    so the rule recorded in "D43 as built" (`resumesWithoutPicker` at the write) **can't hold for
    D47**: it runs on the account's tokens (`plex-token`, `plex-server-token`,
    `PlexAccount.swift:278`, `:299-305`), like the home shelf's reads (`:335-367`), with its own
    `PlexLibrary`/`PlexArtStore` in the owner's scope, torn down on sign-out, Clear Plex Cache
    and a server change. That skips the owner's Plex PIN: decision 34 allows it once the setting
    is on (Settings is behind the launcher PIN). **A new security requirement is written in D47.**
  - *Settings.* Plex page `Settings/SettingsModel+Pages.swift:1304-1341`; a toggle is a
    `SettingKey` (`SettingsTypes.swift:282-311`; no Plex Bool yet); confirm pages: Clear Plex
    Cache (`:1403-1408`, `SettingsModel.swift:623-627`); state files through `JSONConfigFile`
    (`App/JSONConfigFile.swift:7-60`, `ownerOnly`); `DevSync`'s list (`App/DevSync.swift:35-39`).
  - *Unverified, answered by D44 on the real server:* (1) does selecting lock `art`; (2) does
    `art.locked=0` keep the selection until a refresh; (3) what `default://` restores, and
    whether it locks; (4) does the item's `art` path stamp change; (5) does the transcoder
    measure an entry by its `ratingKey`, `key` or `thumb` with `upscale=0`; (6) is the entry
    asked for the one `selected` afterwards; (7) seasons and collections on `…/arts` and the PUT;
    (8) the status a refusal carries.
- [ ] **D44. Art write test** `[implementer]` `[security]`: an eighth Plex Check row (Dev/Debug
  only, like D43's; same session rule as "D43 as built": start inside the grace, owner). The
  user opens an item in Plex first; the test works on **that one item** (shown by title on
  screen only), after a confirm page that says it changes the item's background on the server
  and puts it back. It records the item's `art`, its `Field` lock and the `selected` entry;
  measures up to 3 alternatives in each `url=` form; selects one other entry; re-reads; unlocks;
  re-reads; selects the recorded entry again and restores the recorded lock; re-reads; reports
  the eight answers as rows (statuses, yes/no, field names; never a title, path or URL in a
  log). Writes go through a new `PlexLibraryEdits` in PlexKit (the PUTs above, owner's scope
  only, 401 → the session's rule, any refusal ends the test). If the restore fails it says so
  with the item's title on screen. A full security review before it reaches the MM.
  - Done when: fake-server tests cover each answer, a refusal at each step, restore-on-failure
    and the logs; Release compiles without it. 👤 the run on one test item; answers recorded here.
- [ ] **D45. Change Background… and Restore Original Background** `[designer]` `[implementer]`
  `[security]`: a pen frame first (the picker: thumbnails, measured size, the current one
  marked, a confirm). In the detail page's More menu and the cards' and grid's menus, **only
  for the Home admin on an owned server** (and gone for good in the session after a refusal).
  The picker lists `…/arts`, measures on demand (two at a time, behind screen requests), and on
  confirm: re-reads `selected`, **writes the undo record first**, sends the PUT, re-reads the
  item, drops the old cached file and loads the new one. The undo record
  (`plex-art-changes.json`, 0600, keyed by server machine id + rating key: the previous entry's
  `ratingKey`, the previous lock, what MMTVL set, when, by hand or by the idle task) survives
  Clear Plex Cache; Restore puts back the exact entry and lock, else `default://`, and says
  which. Scope: movies, shows, seasons, collections, as D44's answers allow. The measuring and
  entry code moves out of the Dev-only files. Decide in this step, from D44's answers, whether a
  hand pick locks the field.
  - Done when: tests for the gate (not admin, not owned, refused), the order (record before
    PUT), a changed `selected` between list and write, restore with the entry gone, a 404 item,
    requirement 10 on switch and sign-out; QA and security pass. 👤 by eye on the TV.
- [ ] **D46. Restore All Original Backgrounds** `[implementer]`: Settings → Plex, a confirm page
  (Cancel first, the count as the value), then one restore per record with progress, Back to
  stop, and a result ("Restored N, M could not be restored"); failed ones stay in the record.
  Works without a picked user, on the account's tokens under D47's requirement.
  - Done when: tests for progress, stop, partial failure, an unreachable server; QA passes.
- [ ] **D47. Improve Backgrounds When Idle** `[implementer]` `[security]`: Settings → Plex, a
  toggle **off by default** (`plexImproveBackgrounds`), with a page that says what it does, how
  many it has changed, and Restore All. While on, in `UpdateIdlePolicy`'s When Idle windows
  only (TV off by MMTVL's Power, or MMTVL's screen saver), it walks the library from a saved
  cursor: for an item whose background is under 2560 wide, **not locked** and not an upload, it
  measures the alternatives and selects the largest only when it is at least 2560 wide **and**
  the same aspect within 2 %; it then unlocks or keeps the lock as D44's answers say; a hand
  pick (D45) or a restore marks the item "leave alone". A budget per window (items and
  requests), two requests at a time, stop at once on any press, wake or Power-on, on 5 failures
  in a row, and **for good** (setting turned off, a line in Settings) on a refusal or a 401.
  **Security requirement (new, written with the reviewer before code):** unattended writes use
  only the account's own server token, only these two PUT shapes, only to the saved server
  while it is `owned`, only for items listed by that token in this run; the task's objects are
  dropped on sign-out, Clear Plex Cache and a server change; logs carry counts and statuses.
  - Done when: tests for every skip rule, the budget, each stop, the cursor across launches and
    the turned-off-for-good cases; QA and security pass. 👤 a week on the MM, then a look at
    what changed.
- **F1 addition (art ready before focus):** F1's warmer list gains the home hubs' items'
  backgrounds at the hero's real size (it plans 1920 points wide) and the disk budget is re-sized
  (300–600 KB each; `PlexArtStore.swift:57–58` is sized for "a few hundred backgrounds").

#### Feedback round 4 (2026-12-16): D48–D63

From the user's TV sitting on the mini (Dev build 59) and the answers of decision 35. The
findings are the "2026-12-16, feedback round 4" entry under *Deviations & questions*: **read it
first**; each step names its item there and doesn't repeat the `file:line` facts. The same rules
as rounds 2 and 3: the full suite passes after every step (`xcodebuild -project MMTVL.xcodeproj
-scheme MMTVL -derivedDataPath build test`), Debug and Staging build, logs keep L23 (rating
keys, counts, milliseconds; never a title, path or file name), PlexKit's tests live in
`MMTVLTests/PlexKit/`, lengths follow the canvas-unit convention (`CanvasLengthSourceTests`,
`PlexScreensSourceTests`), every animation is off with Reduce Motion, and a changed layout
updates the frozen `CanvasMigration…Legacy` copies only where a test compares against them
(approval 72 lets those tests retire instead: ask the orchestrator, don't delete on your own).
New numbers are named constants beside the ones they join, in canvas units. **Order:**
decision 36. Round 4 doesn't depend on D44–D47.

**Choices made in planning (the user can change any; each is one constant or one branch):**
the session's decoded-art limit is 1 GiB (the mini has 16 GB); 4 library pages are kept;
the dwell before a prefetch drops from 400 to 250 ms; an episode's Continue Watching card
shows the **show's** poster; the Trailer button shows only when the item has an extra of
subtype "trailer"; File Info is a full-height panel, not a menu-sized one.

- [ ] **D48. Art and frame timing in the log** `[implementer]`: files
  `Packages/PlexKit/Sources/PlexKit/PlexArtWindow.swift` (a `source(for:)` answer per held key:
  `kept` | `seed` | `disk` | `server`, recorded when the bitmap is held), new
  `MMTVL/Plex/Shared/PlexArtTiming.swift`, `PlexModel.swift`, `PlexDetailModel.swift`,
  `PlexHomeModel.swift`, `LibraryModel.swift`, `PlexSearchModel.swift`; the frame meter moved
  from `MMTVL/Plex/Lab/PlexGridLabFrameMeter.swift` to `MMTVL/Plex/Shared/` (Debug and Dev
  builds only, as now). Findings 1–4. Notice-level lines in category `Plex`, one per event:
  - `Plex: item <key> backdrop after <ms> ms (<kept|ahead|seed|disk|server>)`: from `openItem`
    to the frame whose `backgroundImage` is non-nil (0 when it is there on the first frame).
  - `Plex: <home|library <section>|search|item <key>> posters after <ms> ms (kept <n>/<m>)`:
    on every uncover and every page shown: m = the keys the first `updateArt` wants that are
    on screen, n = those held at that moment, ms = until all m are held (capped at 10 s, then
    "(n/m after 10 s)").
  - `Plex: item <key> <extras|related|cast|seasons|episodes> first picture after <ms> ms, all
    after <ms> ms (<n> server, <n> disk)`, once per row per visit.
  - Debug / Dev only: `Plex: item <key> slow frames <n> of <total>, worst <ms> ms` when the
    page is left (a frame over 1.5 refresh intervals is slow), from the frame meter.
  - Done when: tests `PlexArtTimingTests` (each line's text from a fake clock and a fake window;
    no title, path or host in any line: a test feeds an item with a marker title and greps the
    lines), `PlexArtWindowTests` for `source(for:)`; the suite passes; on the dev Mac with
    `-plexDemo YES`, opening an item and pressing Back prints the first two lines.

- [ ] **D49. A covered page keeps its decoded art** `[implementer]`: files
  `Packages/PlexKit/Sources/PlexKit/PlexArtWindow.swift`, new
  `Packages/PlexKit/Sources/PlexKit/PlexArtLedger.swift`, `MMTVL/Plex/PlexSession.swift`,
  `PlexModel.swift` (`syncPages`, `syncDetailPages`), `PlexHomeModel.setCovered`,
  `LibraryModel.setCovered` and `setTab`, `PlexSearchModel.setCovered`,
  `PlexDetailModel.setActive`. Finding 1. Amends D62 (4).
  - `PlexArtWindow.park()`: cancels loads and decodes in flight, **keeps every held bitmap**
    and the wanted list's order; `setWanted` un-parks. `close()` is unchanged.
  - `PlexArtLedger` (one per session, made in `PlexSession` beside `makeArtWindow()`, handed to
    every window): the sum of held bytes over all windows against
    `PlexSession.artSessionByteBudget = 1 << 30`. When a `hold` takes the sum over the limit,
    **parked** windows give up bitmaps, the window parked longest first, within a window the
    farthest-ranked first, backgrounds (anything over 8 MiB) before cards; the active window
    never gives up a bitmap for a parked one and keeps its own 192 MiB rule. Main-actor, no
    locks; a window reports `held(bytes)` / `released(bytes)`.
  - Every "covered" call site parks instead of `setWanted([])`: Home, the library page (grid
    and Recommended; `setTab` parks the tab left), Search, an item page under another. Covered
    pages still stop their timers, dwell tasks and disk warming as now.
  - Emptied, as now: a popped page (`close()`), sign-out, a user switch, Clear Plex Cache, a
    401, leaving the Plex client (the session's windows close). **While the player covers the
    client (E2) every parked window is emptied** (4K video needs the memory); E2 decodes the
    top page again before the player closes: add that sentence to E2's step text.
  - Tests to change, not delete: the four "a covered page wants / holds no art" tests named in
    finding 1 become "a covered page keeps its pictures and starts no load". New
    `PlexArtLedgerTests`: the order of giving up; the active window untouched; a parked window
    un-parked with everything held shows `kept n/n`; bytes return to zero after `close()`.
  - Done when: those tests and the suite pass; dev Mac, `-plexDemo YES`: item → Back prints
    `posters after 0 ms (kept n/n)`; Activity Monitor's memory for MMTVL after 10 pages opened
    and closed is within 100 MB of the start (a leak check, by the implementer, reported).

- [ ] **D50. Libraries stay open and are opened ahead** `[implementer]`: files `PlexModel.swift`
  (`syncLibraryPage`, the Search page's lifetime, `prewarmPlan`), `LibraryModel.swift`,
  `MMTVL/Plex/Shared/PlexLibraryPrewarmer.swift`. Finding 1. After D49.
  - `PlexModel` keeps library pages in `libraryPages: [sectionKey: PlexLibraryModel]`, at most
    `keptLibraryPages = 4`, least recently shown dropped (`close()`). Leaving a library (another
    library, Home, Search) **parks** it (`setCovered(true)`); returning un-parks it with its
    tab, scroll position and focus as left. A kept page refreshes like an uncovered one does
    today (cache first, then the server, in place). The Search page is kept the same way while
    the client is open (its text and results as left; decision 8's Back rules unchanged).
  - **Opened ahead:** when the prewarmer finishes a library's disk pass it asks `PlexModel` to
    build that library's page parked (if not kept already and fewer than 4 are kept), on the
    tab it would open on, and to decode its first screen through the page's own `updateArt`
    (one decode pass, then `park()`); never while a key is held or a glide moves (the
    prewarmer's own rest rule), never over the ledger's limit, cancelled like the prewarm.
  - Done when: tests in `PlexModelTests` (A → B → A returns the same model object with focus and
    scroll kept; the fifth library closes the least recent; Home → A after the prewarm finds a
    page whose first screen is held, `kept n/n`), `PlexLibraryPrewarmerTests` (the ahead-open is
    asked once per library and waits for rest); sign-out, user switch and Clear Plex Cache close
    every kept page (extend the existing tests); the suite passes.

- [ ] **D51. An item's background is decoded before it opens** `[implementer]`: files
  `MMTVL/Plex/Shared/PlexItemPrefetcher.swift`, `PlexModel.swift` (`openItem`,
  `seedFromTopPage`, `prefetchKeys`), `PlexDetailModel.swift` (the seed), tests
  `PlexArtReadyTests.swift`. Finding 2. After D49.
  - `PlexItemPrefetcher.dwell` 400 → **250 ms** (`PlexHomeModel.heroDwell`'s value; the
    prewarmer's `rest` keeps following it).
  - **The ahead slot** (D53 widens it to the neighbours and raises its budget): `PlexModel` owns one small `PlexArtWindow` (`aheadWindow`, budget 80 MiB:
    two 4K backgrounds, under the ledger). After the prefetcher's disk warm of the rested
    card's background (and Classic's hero poster) it sets those keys wanted there, so they are
    decoded. `openItem` seeds the new page from the ahead window when the rating key matches
    (source `ahead`), for every opener: Home rows, library grid, Recommended, Search, and an
    item page's Related / Seasons / Episodes cards (their dwell prefetch is the same object).
    The slot keeps the last two items; it is emptied with the session.
  - **Hand over, don't cancel:** `openItem` builds the page and lets its window ask for the
    background **before** `prefetcher?.cancel()`, so the store's shared fetch
    (`PlexArtStore.swift:244-298`) has a second caller and survives. Reverses D14's QA 4 choice;
    say so in *Deviations*.
  - The page's own crossfade stays for a background that arrives late; a seeded one shows on
    the first frame with no fade (as Home's seed does today).
  - Done when: tests: rest 250 ms on a grid card, open → the page's first `backgroundImage` is
    non-nil and D48's line says `0 ms (ahead)`; the same from Search and from a Related card;
    Select before the dwell → the fetch started by the prefetcher isn't started twice (the fake
    server counts one request); the suite passes.

- [ ] **D52. Trailers & Extras pictures** `[implementer]`: files `PlexDetailModel.swift`
  (`needsFallback`, `updateArt`, `warmRows`), `DetailViewParts.swift` (the extras card),
  `PlexItemPrefetcher.swift`, `PlexModel.prefetchKeys`. Finding 3. After D51.
  - **The stand-in at once:** `extraFallbackKey` is wanted with the row from the start (it is
    the page's background at card size: one small decode), and an extras card draws it (dimmed,
    with the glyph, as approval 62) **until its own picture is held**, then crossfades. A card
    never shows the plain fill.
  - **Warmed at the dwell:** the prefetcher's disk warm adds the first
    `PlexDetailModel.artColumnsAround + 1` extras' thumbs and the first Related posters at
    their card sizes, after the background and poster, from the metadata it has just read.
  - **The server's share, measured:** when an extras thumb takes over 2 s from request to bytes,
    one line per page: `Plex: item <key> extras slow: server (<n> of <m> over 2 s, worst <ms> ms)`.
    Nothing else changes for a slow server (fetch slots stay 8: the background keeps rank 0).
  - Done when: tests (a gated fake server: with thumbs held back, every extras card reports the
    stand-in on the first frame after the rows arrive; released, the cards' images replace it;
    the dwell's warm list holds the extras' keys); the suite passes. 👤 D63: Tenet on the mini,
    with the lines of D48 and this step copied into *Deviations* (this settles the
    **unverified** cloud-fetch cause).

- [ ] **D53. Home's hero changes with the row slide; read-ahead everywhere** `[implementer]`: files
  `MMTVL/Plex/Screens/Home/PlexHomeModel.swift` (`handle`, `focusMoved`, `updateArt`),
  `HomeViewParts.swift` (`PlexHomeMotion`), `NativeStyle/HomeNativeView.swift`,
  `PlexStyle/HomePlexView.swift`; for the read-ahead also `MMTVL/Plex/Shared/PlexItemPrefetcher.swift`,
  `PlexModel.swift` (`prefetchKeys`, the ahead window), `LibraryModel.swift`, `PlexSearchModel.swift`,
  `PlexDetailModel.swift`. Finding 5. After D51 (it widens D51's ahead slot). Amends D11. The hero
  parts apply to Home and to a library's Recommended (the same model), both styles; **the
  read-ahead applies to every screen with cards** (decision 41).
  - `PlexHomeModel.handle` already gets `isRepeat` from `PlexModel` (if it doesn't, pass it:
    `AppRouter.handle(_:isRepeat:)` has it). A move that **isn't a repeat** calls `setHero`
    at once; a repeat keeps `focusMoved()`'s 250 ms wait, and the release of a held key ends in
    the hero of the card it stopped on. Hover and wheel moves count as repeats.
  - The hero's crossfade takes the duration of the motion it accompanies: `rowSlideDuration`
    (0.4 s) for a row change, `plexFocusDuration` for a move along a row; Native's hero words
    (`heroInfo`) get the same crossfade instead of swapping; Classic's backdrop likewise.
  - **Read-ahead, one rule for every screen (decision 41).** Each page answers
    `readAheadItems(travel: MoveDirection?) -> [PlexHomeItem]`: from the focused card, the next
    **two** in the direction of the last move, then the **one** behind, then one on each side
    across it (a row's neighbours Left / Right; the rows above and below at their remembered
    columns; in a grid, Left / Right are index ∓ 1 and Up / Down index ∓ the column count); with
    no move yet, one in each direction. At most 5 items; items off the end are left out.
    Implemented by Home and Recommended (`PlexHomeModel`), the library grid, Search's results
    and an item page's card rows (Seasons, Episodes, Extras are left out: an extra has no
    page; Related, More in Season).
    - **What is read ahead for each:** its details (`library.metadata(id:)`, cache first: a
      cached answer costs nothing; this also gives D62 its chips and D52 its extras list), then
      its background at the hero's size (and Classic's hero poster) to disk, then **decoded**.
    - **Where the decoded pictures live:** on Home and Recommended, in the page's own window
      (they are the hero's next pictures): `updateArt` wants them after the focused card's
      background and the focused row's cards, travel direction first; Home's window budget
      rises to `PlexSession.homeArtWindowByteBudget = 320 << 20` (six 4K backgrounds and the
      cards). On the grid, Search and item-page rows, in D51's ahead window, whose budget rises
      from 80 to `PlexSession.aheadArtWindowByteBudget = 224 << 20` (the rested item and five
      more) and which now keeps the rested item plus the current read-ahead set, ranked in the
      order above; `openItem` seeds from it exactly as D51 says.
    - **When:** on a move that isn't a repeat, at once for the decodes of what is on disk, and
      after `readAheadRest = .milliseconds(150)` without a move for anything that needs the
      server; on the release of a held key or the end of a glide, the same from where it
      stopped. **Never while a key is held or a glide moves.** One `PlexItemPrefetcher` does it
      (its single rested target becomes an ordered list; the rested card stays first and keeps
      D51's 250 ms dwell for its own details).
    - **Bounds on the server:** at most 2 read-ahead fetches in flight, at a priority after
      everything the page itself wants and before the idle warmer's; a move cancels the ones
      for items no longer in the set (a fetch another caller shares survives, as the store
      does today); the prewarmer and the open of a page take precedence (`yieldToOpen`).
      Managed users: the items are the page's own, from the current user's token (the image
      rule holds without change).
    - One line per rest, debug level: `Plex: read-ahead <n> items (<n> decoded, <n> disk, <n>
      server) in <ms> ms`; D48's backdrop line then reads `(ahead)` for a neighbour too.
  - Tests to change: `nativesHeroFollowsTheFocusAfterTheDwell` and
    `classicsBackdropFollowsTheFocusAfterTheDwell` split into "a single press changes the hero
    at once" and "a held move changes it after the dwell"; `aHeldMoveNeverChangesTheHero` stays.
    New, per screen (Home, Recommended, grid, Search, an item page's Related row):
    `readAheadItems` for each direction and at the edges (`PlexReadAheadTests`: two ahead, one
    behind, the sides; a grid's column arithmetic; nothing past the ends); after one press and
    the rest, the ahead items' backgrounds are held and their details cached, in order; a held
    key starts no read-ahead request (the fake server counts none until release); a move
    cancels fetches for items that left the set; never more than 2 read-ahead fetches at once;
    opening an ahead item gives `backdrop after 0 ms (ahead)`.
  - Done when: those tests and the suite pass; dev Mac, real server or demo, Native Home: on
    one press the backdrop and words change during the slide (by eye; 👤 D63 on the TV).

- [ ] **D54. Back: the start of the row, the top of the grid, then the navigation**
  `[implementer]`: files `PlexHomeModel.swift`, `LibraryModel.swift` (`takesBack`,
  `handleGrid`, `recommendedOutcome`), `PlexModel.handle`, tests. Finding 6; decision 35
  (both styles, both navigation layouts); amends decision 8, whose other rules stay (Back
  never leaves the client; a page steps out one level first; Back on the open navigation
  closes it).
  - Home and Recommended rows: `PlexHomeModel.takesBack` is true when the focused row's column
    is > 0 (and no menu is open, which is handled first as now). Back then focuses column 0 of
    that row with the normal move (`RowsFocus.focus(row:column:)`, then `updateArt()` and the
    hero change of D53 as a single press); the slide uses `PlexHomeMotion.focus`.
  - Library grid: `takesBack` also when the focused index is not in the first row. Back then
    `GridScroller.jump(index: 0, at:)`-style to the first poster (the A–Z jump's path,
    `LibraryModel.jump(to:)`), sort / filter / tab focus untouched. In the first row but not
    the first column: Back goes to index 0 too.
  - A held Back (repeat) does the first step only once and never reaches the navigation on the
    same hold (as `aHeldBackStepsOutAndShowsTheNavigationButNeverClosesIt` treats holds).
  - Search is unchanged (it has its own steps back). Item pages are unchanged (Back pops).
  - Tests: `PlexHomeModelTests` (Back at column 5 → column 0, outcome handled; Back at column
    0 → not taken), `PlexLibraryModelTests` (grid row 7 → index 0; row 0 column 3 → index 0;
    index 0 → not taken; Recommended rows as Home), `PlexModelTests` (second Back shows the
    navigation; third closes it), both styles' focus models.
  - Done when: those tests and the suite pass; dev Mac `-plexDemo YES` in both styles and both
    Native navigation layouts, the sequence of *Manual verification* round 4 item 6.

- [ ] **D55. Item pages scroll without stutter** `[implementer]`: files
  `MMTVL/Plex/Screens/Detail/DetailContent.swift`, `PlexDetailModel.swift`,
  `DetailViewParts.swift`, `MMTVL/Plex/Screens/Home/HomeViewParts.swift` (`PlexHomeCardView`),
  `MMTVL/Plex/Screens/Shell/ShellViewParts.swift` (`plexShellShadow`). Finding 4. After D48:
  **measure first** (dev Mac, real server if the user's session is at hand, else demo with 40
  cast and 30 extras: the "slow frames" line for Seasons → Extras → Related → Cast and back,
  three times), write the numbers into *Deviations*, then fix in this order, measuring after
  each, and stop when the line reads 0 slow frames on the dev Mac:
  1. **Rows computed once:** `PlexDetailContent` builds `rows`, `extras`, `cast`, `blocks`,
     `buttons` and the menu rows once at init (stored `let`s); the model keeps per-row arrays
     of card keys so `cardImage`, `cardShowsFallback` and `personImage` are dictionary reads.
     `isHidden` is computed once per body.
  2. **Cast art asked ahead:** `wantedCastKeys` always returns the first
     `artColumnsAround + 1` portraits (after every row's window), not only near the cast; the
     window's rank keeps them last. The cast gets the late-picture fade rows have.
  3. **The zoomed re-request waits for stillness:** the focused card's zoomed key is asked
     only after `focusRest` **and** no move in the last 250 ms (it is today); it must not
     replace the base bitmap before the zoomed one is held (check; fix if it does).
  4. **Per-card drawing:** no shadow modifier at all on an unfocused card (not alpha 0); the
     `.compositingGroup()` only on the focused card and the one losing focus.
  5. Only if still slow: one row = one `drawingGroup` is **not** to be tried (it flattens text
     at the wrong scale, D24); record the numbers and stop for the orchestrator.
  - Done when: the before / after numbers are in *Deviations*; tests: `PlexDetailContentTests`
    (rows built once: a counting `cleanText` seam or identity of the arrays),
    `PlexDetailModelTests` (`castPicturesAreWantedOnlyNearTheCastAndOnlyGuarded` becomes "the
    first cast pictures are wanted from the start, guarded as before"); the suite passes; the
    pages render the same (the `PlexDetailViewTests` render tests unchanged).

- [ ] **D56. Native item page: the hero slides up and the title shrinks** `[designer]`: files
  `MMTVL/Plex/Screens/Detail/NativeStyle/DetailNativeView.swift`, `DetailViewParts.swift`
  (`PlexDetailCompactHeader`, `PlexDetailLogoTitle`, `PlexDetailLayout`, `PlexDetailMotion`),
  pen frames `P2Q9t` → `GRu7n` (movie), `ERH0g` (show), `HLi5N` (episode). Finding 7. After D55.
  - One scroll value drives everything: the hero block (`info`: metadata line, summary, chips,
    buttons) is offset by `-scroll` like the rows (it leaves through the top; it also fades
    over the first 60 % of the travel so it doesn't cross the header), with the same
    `PlexDetailMotion.scroll` animation, whose duration for this page becomes
    `PlexDetailMetrics.heroScrollDuration = 0.35` (ease-in-out) so the shrink can be seen;
    row-to-row moves below keep `plexFocusDuration`.
  - **One title view, two places:** the title (the clear logo image when there is one, else
    the words) is a single view whose frame is interpolated between its hero box (720 × 144 at
    its hero position; text at 120 / 76) and its header box (height 48 for a logo, aspect kept,
    leading-aligned at (`plexSafeSide`, `plexSafeTop`); text at `plexTitle3Size`) by
    `scaleEffect` + `offset` with a top-leading anchor (the logo is decoded at hero size, so
    shrinking is sharp; text is laid out at hero size and scaled down: at rest in the header
    it is swapped for the real 48-size text under a 0.1 s crossfade, so the header's text is
    never a scaled raster). `PlexDetailCompactHeader`'s own title goes; its other parts (the
    episode's "S2 · E4" line, if any) fade in as now. No `matchedGeometryEffect` (two views
    would exist during the fade: the same pop).
  - A season page never scrolls: unchanged. Classic: unchanged (not asked; its header fades).
  - Reduce Motion: no slide, no shrink: the present cross-fade.
  - Done when: `PlexDetailViewTests`: at scroll 0 the title's frame is the hero box, at the
    first row's scroll it is the header box, halfway it is between (the layout function is
    pure: test it); `reduceMotionStopsEveryItemPageAnimation` still passes; screenshots at
    rest match `P2Q9t` and `GRu7n` as before; dev Mac by eye with a logo title and a text title
    (👤 D63).

- [ ] **D57. Classic Home and Recommended: the backdrop dissolves into the page**
  `[designer]`: files `MMTVL/Plex/Screens/Home/PlexStyle/HomePlexView.swift`,
  `HomeViewParts.swift` (the Classic backdrop metrics), new
  `MMTVL/Plex/Shared/PlexEdgeFade.swift`; pen frame `VnB0C`. Finding 8; decision 35.
  - New shared helper `PlexEdgeFade`: `func plexEdgeFade(_ edges: Edge.Set, length: CGFloat)`
    (canvas units, converted inside) = a `.mask` of black with a linear clear → black ramp on
    each named edge (the pattern of `Settings/SettingsColumnView.swift:180-190`). D58 and D59
    use it too.
  - The backdrop's two colour scrims are replaced by a mask on the **art itself**: opaque at
    the top right, fading to clear over the left `classicBackdropScrimWidth` (700) and the
    bottom `classicBackdropScrimHeight` (320), the two ramps multiplied, so the art dissolves
    into whatever the page draws behind it (gradient, theme, Panels) with no colour of its own.
    Text contrast over the art's left part is kept by the art's `plexArtOpacity`, as now; if a
    Classic theme's contrast test (`PlexTokensTests`) fails for the details text, keep a
    scrim **under the text only**, itself masked to clear at its ends.
  - Done when: a render test in `PlexHomeViewTests`: for every Classic preset, the pixels of a
    column crossing y = 700 and of a row crossing the box's left edge (x = canvas − 1240),
    drawn with a white test picture, change by less than 2/255 per pixel (no step); screenshot
    against `VnB0C`; the suite passes. 👤 D63.

- [ ] **D58. Library Recommended: a shorter hero, the row higher, rows peeking**
  `[designer]`: files `design/plex.pen` (**Pencil MCP only**; four new frames: Recommended,
  Classic and Native, each with the first row focused and with the second row focused, named
  like the library frames; committed on `master`, decision 12), `M18-design-reference.md`
  (their ids), `MMTVL/Plex/Screens/Library/{LibraryRecommendedView,LibraryViewParts}.swift`,
  `Screens/Home/HomeViewParts.swift` (`PlexHomeGeometry`: the anchor and hero sizes become
  parameters of the scope), `NativeStyle/HomeNativeView.swift`, `PlexStyle/HomePlexView.swift`.
  Finding 9; decision 35. After D57. Home itself keeps its layout except the fades below.
  - **The arithmetic to meet (canvas 1080 high, `plexSafeBottom` 60):** with a poster row
    focused, the focused card's caption (both lines) ends at or above y = 1020, and the next
    row's title line and at least 40 of its posters' tops are on screen. Native today: caption
    from 1080.6. Write Y for the focused row's top on screen (its title line): the art starts
    at Y + 72, the caption ends at Y + 531.6, the next row's title is at Y + 563.6 … Y + 611.6
    and its art starts at Y + 635.6. Caption inside 1020 needs Y ≤ 488; 40 of the next posters
    needs Y ≤ 404: take **Y = 400** in Native Recommended (`nativeRowsAnchor` 328 for this
    scope + the header's 72; today 562 + 72 = 634): caption ends 931.6, next title
    963.6–1011.6, next art from 1035.6 (44 showing). That leaves the hero 400 − 72 = 328 high:
    the Recommended hero is the **compact** one: the title or logo (box 480 × 96), one
    metadata line with the chips (D62), no summary, no buttons (Select on a card opens it as
    now); the backdrop stays full screen. Classic Recommended (row height 482, gap 48: next
    art starts Y + 602, so Y ≤ 438): the details block shortened the same way and
    `classicRowsTop` 358 for this scope, **Y = 430** on screen (today 542 + 72 = 614): caption
    ends 912, next title 960–1008, next art from 1032 (48 showing).
    The designer may move these by ± 24 to suit the frame; the two conditions are the rule.
  - **Peeking, fading:** the rows container gets `plexEdgeFade(.bottom, length: 120)` and, when
    the focused row isn't the first, `plexEdgeFade(.top, …)` under the header; the row above
    rests at `PlexHomeMetrics.rowAbovePeekOpacity = 0.35` showing its last 96 (captions and the
    posters' bottoms) instead of opacity 0; rows that aren't focused draw at 0.6 opacity.
    Home (both styles) gets the same bottom fade and the same row-above peek, so the cue is one
    idea everywhere; Home's Native focused-poster caption (second line cut at 1061–1093 today)
    is brought inside 1020 by raising `nativeRowsAnchor` by the 74 it needs, taken from the
    hero's summary (one line fewer).
  - Tests: `PlexHomeViewTests`: for both styles and both scopes, with a poster row and with a
    landscape row focused: caption bottom ≤ 1020; next row's title fully on screen and ≥ 32 of
    its art; the row above's visible height and opacity; `nativesRowsOffsetPutsTheFocusedRowAtTheAnchor`
    and `theFadeAboveTheAnchorIsOneRowLong` updated to the new numbers.
  - Done when: the user has seen the four frames (a screenshot of each, sent by the
    orchestrator at the step's start: **a look, not a gate**; the run goes on with the
    recommended frame and records a pending approval); the tests and the suite pass;
    screenshots against the new frames.

- [ ] **D59. Search: room for the first card, even spacing, a fading right edge, the caret**
  `[designer]`: files `MMTVL/Plex/Screens/Search/{SearchViewParts,SearchLayout}.swift`,
  `NativeStyle/SearchNativeView.swift`, tests `PlexSearchViewTests.swift`,
  `PlexSearchModelTests.swift`; pen frames `chMan`, `JSAYy` (read the frames' right edge and
  caret `OO5Ht` first; where the code will differ from a frame, update the frame). Findings
  10, 11. Own worktree (decision 36).
  - **Left:** the results' clip moves `PlexSearchMetrics.resultsBleed = 24` left of the first
    card (the frame grows by 24 on the left and the bands are offset by 24), so the ring (≤ 6)
    and most of the shadow show; a card sliding out to the left fades under
    `plexEdgeFade(.leading, length: 24)`.
  - **Right:** the results frame runs to the **screen's** right edge (width + `plexSafeSide`),
    with `plexEdgeFade(.trailing, length: 120)`; `isCardVisible` still counts only cards wholly
    inside the old safe width, so reachability doesn't change.
  - **Spacing:** a poster's slot in Search is its art's width (160; the focused card grows
    into the gap, as landscape cards do with `growth`), so posters are `itemGap` apart and
    groups `groupGap` apart, measured art to art; a band's height is the **unfocused** height
    and the focused card grows over the gap below (bands are 40 apart; the growth is ≤ 24), so
    the gap under every band is the same whatever is focused.
  - **Caret:** the inner stack's spacing is `PlexSearchMetrics.caretGap = 3`; with nothing
    typed the caret stands **before** the placeholder (as Live TV's field), not 16 after it.
  - Tests: the pinned numbers in `groupsThatFitShareABand`, `aWideGroupHasItsOwnBandAndScrolls`,
    `thePageSitsWhereTheFramesDrawIt` updated; new: the first card's ring rect is inside the
    clip in every theme; the gap below a band is equal for poster and landscape bands, focused
    or not; the art-to-art gap between groups equals `groupGap`; the clip's right edge is the
    page's right edge; the caret's x is the text's trailing edge + 3.
  - Done when: those tests and the suite pass; screenshots of "the" results in both styles
    against the (updated) frames.

- [ ] **D60. Continue Watching shows posters** `[implementer]` `[designer]`: files
  `MMTVL/Plex/Screens/Home/{HomeContent,PlexHomeModel,HomeViewParts}.swift`,
  `MMTVL/Plex/Shared/PlexLibraryPrewarmer.swift`, `PlexModel.seed(for:)`, pen frames `VnB0C`,
  `pO3vM` and D58's Recommended frames (the Continue Watching row redrawn as posters).
  Finding 14. After D58. Reverses approval 53's "episode cards show the still".
  - `PlexHomeRow.shape` is `.poster` for Continue Watching (Home's `continueRowID` and the
    library's `libraryContinueRowID`). The poster rule that exists is used as is: an episode →
    `grandparentPosterPath ?? parentPosterPath ?? posterPath` (the **show's** poster), a season
    → its own, a movie → its own. One function decides it, used by `cardKey`, the prewarmer
    and the seed (the prewarmer's copy at `:297-313` goes; `recommendedKeysAreThePagesOwn`
    keeps them equal).
  - The progress bar is drawn on any card with progress, in each style's existing look
    (Native's inset bar 14 above the poster's bottom, Classic's flush track), at the poster's
    width. Captions stay `continueCaption` (the show, "S2 · E4 · Title"; a movie's time left)
    and, for this row, show under **every** card, not only the focused one (a poster alone
    doesn't say which episode).
  - Not changed: an item page's Episodes and "More in Season" rows, Search's Episodes (stills);
    MMTVL's own home-screen Plex carousel (`Launcher/`, full-screen art).
  - Tests: `PlexHomeContentTests` (the row's shape), `PlexHomeModelTests` (an episode's key is
    the show's poster, falling back in order; a movie's its poster), `PlexHomeViewTests` (a
    poster card with progress draws the bar; this row's captions always show; the row's height
    in D58's arithmetic), the prewarmer test.
  - Done when: those tests and the suite pass; screenshots against the redrawn frames.

- [ ] **D61. A Trailer button; File Info in the ⋯ menu** `[designer]` `[implementer]`
  `[security]`: files `design/plex.pen` (the Trailer button on `H35m9`, `P2Q9t`, `A1MirB`,
  `ERH0g`; two new File Info frames, Classic and Native), `M18-design-reference.md`,
  `Packages/PlexKit/Sources/PlexKit/Models/PlexMedia.swift`, new
  `Packages/PlexKit/Sources/PlexKit/Models/PlexFileInfo.swift`, `PlexLibrary.swift`,
  `MMTVL/Plex/Screens/Detail/{DetailContent,PlexDetailModel,DetailViewParts}.swift`, both
  styles' views and focus models, new `MMTVL/Plex/Screens/Detail/FileInfoPanel.swift`.
  Finding 12; decision 35 (owner only). After D56.
  - **Trailer:** `PlexDetailButton.trailer`, after Play / Play from Beginning and before
    Watched, in both styles, on movie and show pages (and a season or episode page when its
    own metadata has one), only when an extra's subtype is "trailer" (not "else the first
    extra": that fallback stays in the ⋯ row's place only until this step removes the row).
    Label "Trailer", symbol `film`. Select sends the same play request the menu row sends
    today (`isExtra: true`, from the beginning). The ⋯ menu's "Play Trailer" row goes.
    **Until E2 no player exists:** Select then shows a 2-second toast, "Playback arrives with
    the player" (Debug and Dev builds; phase E removes it with Play's own wiring). Native's
    season page keeps Play only.
  - **File Info, the data:** `PlexPart` gains `file: String?`, **decoded and never encoded**
    (a custom `encode(to:)` that leaves it out, or a `@Transient`-style wrapper whose `encode`
    writes nothing; the cache's encoded item therefore never carries it:
    `aPartsFilePathIsNeverStored` must pass unchanged, and gains a round-trip assertion that a
    decoded-then-encoded part has no `file`). Since the cached item has no path, opening File
    Info makes its own fresh `PlexLibrary.metadata(id:)` read **bypassing the cache** (a new
    `fileInfo(id:) async throws -> [PlexFileInfo]`), holds the result in the panel's model
    only, and drops it when the panel closes or the page is covered. `PlexFileInfo` (one per
    version / part): `path` (the full `file`), `fileName` (its last component, split on both
    `/` and `\`), container, size, duration, overall bitrate, and per stream the fields the
    model already decodes (video: codec, profile, resolution, frame rate, bit depth, colour
    primaries / transfer / space, Dolby Vision profile and level; audio: codec, profile,
    channels and layout, language, title, default; subtitles: codec, language, forced, title),
    plus stream `width`, `height`, `samplingRate`, `level` (new decoded keys).
  - **Owner only:** the row exists only when the session's server is `owned` **and** the
    current user is the Home's admin (the rule D45 uses for Change Background…; reuse its
    predicate, or write it here if D45 isn't built: `PlexSession` knows both). A managed or
    shared user's menu has no row and `fileInfo(id:)` is never called for them. The server
    sends the path to any token, so this is a display rule, not a security boundary: say so in
    the step's notes.
  - **File Info, the view:** `PlexDetailMenuAction.fileInfo` ("File Info", symbol
    `doc.text.magnifyingglass`), the **first** row of the ⋯ menu. It opens a full-height panel
    (the `PlexDetailSheetOverlay` family): at the top, large, the file name
    (`plexTitle3Size`), under it the full path in a monospaced face, wrapping by path
    component, never truncated (a long path scrolls with the panel); then sections Video,
    Audio (every track), Subtitles, File (container, size, bitrate, duration, added date);
    with several versions, Left / Right pages them ("Version 1 of 2"). Up / Down scroll; Back
    closes. While it loads: the name row shows a spinner (`CanvasScaledControl`); on an error
    "Couldn't read the file's details", Back closes.
  - **Never logged, never cached, never in a crash-prone description:** `PlexFileInfo` and
    `PlexPart` get `CustomStringConvertible` / `CustomDebugStringConvertible` that print
    `<redacted>` for `path` and `fileName`; no log line anywhere takes them.
  - Tests: `PlexModelsTests` (decode `file` from the fixture; encode drops it),
    `PlexCacheStoreTests` (unchanged test passes; a cached-then-read item has `file == nil`),
    `PlexDetailContentTests` (the Trailer button's presence rules; the menu's rows for owner /
    adult / managed), `PlexDetailModelTests` (File Info fetches uncached, drops on close and on
    cover; `moreOffersTheTrailerAndExtrasPlayFromTheirStart` becomes the button's test), a
    source test that no `Logger` call in `MMTVL/Plex` or `PlexKit` mentions `.path`,
    `.fileName` or `.file` of these types, `PlexDetailViewTests` (the panel shows the whole
    path; a 300-character path isn't truncated).
  - Done when: those tests and the suite pass; **security review** of the diff (the path's
    life: memory only; the logs; the owner rule; the `debugDescription`s; the Release build
    has the toast string compiled out); screenshots against the frames.

- [ ] **D62. Every hero shows the media chips** `[implementer]`: files
  `MMTVL/Plex/Screens/Detail/DetailContent.swift` (the chips move to a shared
  `MMTVL/Plex/Shared/PlexMediaChips.swift`: `static func chips(for item: PlexItem) -> [PlexMediaChip]`,
  the item page calls it), `Screens/Home/{PlexHomeModel,HomeViewParts}.swift`, both Home
  views, `MMTVL/Plex/Shared/PlexItemPrefetcher.swift`, `PlexModel.swift`. Finding 13. After D60.
  - One function, one look: the item page's `PlexDetailBadge` (Native's filled chips, Classic's
    outlined badges) is used by Home's and Recommended's hero in both styles; Home's own
    `resolutionText` (`HomeViewParts.swift:165-172`) and the resolution word in `nativeMeta` go.
  - **The data:** the chips need the item's full metadata (Streams). `PlexHomeModel` asks the
    library for the hero item's metadata **cache first** when the hero changes (a show: its
    on-deck episode's, as the item page's `streamItem` does); a cached answer gives the chips
    on the same frame; otherwise they fade in (`plexFocusDuration`) when the read returns, and
    the read is the prefetcher's own (its result is handed back through a callback instead of
    being dropped: one request, not two). The chips' row keeps its height while empty, so
    nothing moves when they arrive. A held key asks nothing (the hero doesn't change, D53).
  - Search and the library grid have no hero: nothing to do. The player's info (phase E) will
    use the same function: note it in E3.
  - Tests: `PlexMediaChipsTests` (the cases `PlexDetailContentTests` has for badges, moved),
    `PlexHomeModelTests` (a cached item's chips are there with the hero; an uncached one's
    arrive after the read; one metadata request for a rested hero, counted by the fake),
    `PlexHomeViewTests` (the row's height with and without chips is equal),
    `PlexDetailBadgeFitTests` unchanged.
  - Done when: those tests and the suite pass; dev Mac, real server: Home's hero and the
    item's page show the same chips for a 4K Dolby Vision Atmos title and for an SD one.

- [ ] **D63. Dev build and TV sitting** `[human]` `[release]` (ask; decision 38): after the
  range's final QA (`qa`, D48–D62: the suite twice, Debug, Staging and unsigned Release, the
  scripts' tests) and the security review of D61's diff: merge `master` into `m18-plex`,
  gitleaks (the branch's commits and the `docs`, `scripts`, `MMTVLTests` folders); the user
  runs `scripts/release.sh --dev` in Terminal; `scripts/deploy-mm.sh --dev` only on the
  user's yes. Then the user's sitting: *Manual verification*, "Round 4, D48–D63", with round
  3's carried checks. The orchestrator copies the sitting's log lines (D48's, D52's) into
  *Deviations*. Receiver at −75 dB during the test; TV and receiver off when done.
  - Done when: the user's notes for each of the 13 checks are in *Deviations*.

### Phase E: the player

- [ ] **E1. `PlexPlayer`** `[implementer]` `[security]`: files `Plex/Player/{PlexPlayer,PlexPlayerOptions,PlexPlayerLog,PlexAudioDevice}.swift`;
  changed `IPTV/Player/MPVHandle.swift` (observation and `node`, L26), `MPVOptions.swift`
  (`MPVLoadCommand.make(url:options:)`); tests `PlexPlayerOptionsTests`, `PlexPlayerTests` (a stub
  core), `PlexPlayerLoopbackTests` (ported: a real core with `vo=null` against loopback listeners
  proves no redirect is followed with the header and that the token isn't in any log line),
  `MPVHandleObservationTests`, `PlexAudioDeviceTests`.
  - **Approved 2026-12-10 (approval 17):** this step also builds `Plex/Player/PlexTranscodeRelay.swift`
    (tests `PlexTranscodeRelayTests`): a loopback relay in the style of `IPTV/Relay/HLSRelay.swift`
    that holds the token, fetches every transcode playlist and reload, runs
    `PlexTranscode.checkedPlaylist` on each, caps sizes, rewrites URIs to itself, serves only
    registered URLs and follows no redirect. mpv loads a transcode from the relay with no token.
    Requirements 14–20 under *Security requirements for phases C–F* apply.
  - As L25, L26, L31, L32. State: `idle | loading | playing | paused | buffering | ended |
  failed(text)`, `position`, `duration`, `tracks`. The sleep assertion is held while loading and
  playing and released on pause.
  - Done when: the suite passes; Demo plays the demo server's bundled 10 s test clip (generated,
    in `Plex/Demo/`) with `-plexDemoCommands` reaching Play, and the `PlexPlayer` log shows
    "Playing after N ms" and "audio out <transport> N ch".
- [ ] **E2. The playback session** `[implementer]` `[security]` (D49's addition: while the player covers the client every parked art window is emptied, `session.emptyParkedArt()` / `PlexArtLedger.emptyParked()`, since 4K video needs the memory; before the player closes the page on top is decoded again, its window un-parked with `setWanted`, so it shows its art when the player goes; Home's kept hero copy `heroHeld` is dropped there too): files `Plex/Player/{PlexPlaybackSession,PlexTimelineReporter}.swift`;
  changed `PlexModel.swift`, `AppRouter.swift`, `AppDelegate.swift` (Power-off, the idle gate,
  app volume, terminate), `ScreenVideoLayout` / the root view (the player's video at window size);
  tests `PlexPlaybackSessionTests`, `PlexTimelineReporterTests`, `AppRouterPlexTests` cases.
  - As L27–L29: plan, stream selection, decision, load, resume, sidecars, timelines, stop on every
    exit (Home, Back, Power-off, the receiver turning off, wake, quit, a failure), termination.
  - Tests: the order of requests for direct play and for a transcode; a `stopped` timeline on each
    exit path, exactly once; 10 s cadence (injected clock); a transcode's stop request on each
    exit; resume offsets; a 401 mid-playback ends with "Sign in again"; nothing is reported for
    the demo server's clip when `-plexDemo` (so screenshots never touch a server).
  - **Round 4 additions (2026-12-16):** while the player covers the client, every parked art
    window is emptied (D49), and the page on top is decoded again before the player closes, so
    coming back shows no fills; the Trailer button's and Play's "Playback arrives with the
    player" toast (D61) is removed here.
- [ ] **E3. Player controls** `[implementer]`: files `Plex/Player/{PlexPlayerControlsModel,PlexSeekModel,PlexPlayerMenus}.swift`;
  tests `PlexPlayerControlsModelTests`, `PlexSeekModelTests`.
  - As L30, L33's Advanced Picture, and: Select shows or hides the controls; Play/Pause; Back hides
    the controls, then asks nothing and returns to the page; Menu opens Audio, Subtitles, Quality,
    Chapters, Advanced; overlays fade (L18); a failed load shows the error panel with Try Again.
- [ ] **E4. Skip, Up Next, next episode** `[implementer]`: files `Plex/Player/{PlexMarkersModel,PlexUpNextModel}.swift`;
  tests `PlexMarkersModelTests`, `PlexUpNextModelTests` (L33: each marker window; the countdown;
  Back cancels; three unattended episodes; a season's last episode; a movie's end).
- [ ] **E5. Player controls: views** `[designer]`: both styles, over video with the banner glass
  role or the theme's equivalent; the seek thumbnail; menus; Skip; Up Next; the error panel.
  - **A7. Frames** (Classic / Native): controls `cvtYO` / `FCEOK`, paused `QrpCt` / `F3D1T`,
    seeking with a thumbnail `w6NSg` / `dy1V3`, buffering `w2Tu6Q` / `CTPDK`, loading with the
    sound toast `mxzCc` / `R9ftJ1`, the can't-skip toast `XT40X` / `c9AGYK`; menus: Playback
    `Xt6Qd` / `lZ6Rn`, Audio `O8Cy8R` / `Nr4hf`, Subtitles `oebE8` / `Bhoro`, Quality for a 4K HDR
    file `l0CFI` / `ObONi` and a 1080p file `A8Ggz` / `ccNMe`, Advanced Picture `iQ1FZ` / `PcvWF`,
    Chapters `A3ivz` / `t8YQet`; Skip Intro `vgv4e` / `PeOWt`, Skip Credits `XwEy5` / `gH9vX`, Up
    Next `nlPoC` / `DuuxK`, Still watching? `ZF2q6` / `QNFoI`, the error panel `aIRWd` / `dV4T5`,
    signed out `akU6G` / `agUIl`. **Focus models differ:** Classic has a centred transport row and
    a right-hand settings row, its menus a full-height side sheet and its chapters a list; Native
    has trailing glass controls above the bar, glass popovers and a chapter strip of thumbnails.
    Shared (E3 / E4's models): Still watching, the error panels, Up Next's Play Now. The control
    that opened a menu shows the selected tint, not focus. Native's progress track is dark and
    near-opaque (pending approval 2: faint over dark video; judged at C5). Tokens: the
    reference's "Player" lines.
- [ ] **E6. The home shelf** `[implementer]`: changed `Launcher/TopShelf.swift`
  (`ShelfCard.Action.playPlex(ratingKey:)` when `plexClient == native`), `AppRouter.activateShelfCard`,
  `ShelfCarouselView.swift` (the hint: "Select: Resume" / "Select: Resume in Plex"),
  `PlexAccount.card`; tests `TopShelfModelTests`, `AppRouterTests` cases (a card opens the picker,
  then the item's page with Resume focused; with `htpc` nothing changed).

### Phase F: measure, review, ship

- [ ] **F1. Art warming and D62's numbers** `[implementer]`: wire `PlexArtWarmer` (idle rules of
  L9); a Dev-only "Plex Measure" script (`-plexMeasure YES`, reusing the frame meter): a held
  scroll through the largest library in each style at each poster size, the home screen's rows,
  and opening 20 pages, recording frame intervals, blank cells, decoded bytes, memory and
  time-to-art per screen to `plex-measure.jsonl`. Tests `PlexMeasureTests` (the record's schema).
  - **Round 4 addition (2026-12-16):** D48's lines are F1's time-to-art source (the measure
    script reads them rather than timing again); the warmer's list also takes every library
    item's background at the hero's size, so D51's "never seen before" case shrinks to items
    added since the last idle hour (re-size the disk budget as the F1 addition above says).
- [ ] **F2. Security review of the branch** `[security]` (`security-reviewer`, over
  `master...m18-plex`): tokens (Keychain, memory, logs, mpv options, redirects), the PIN path, the
  per-user cache scope, files in Caches (links, permissions), paths built from server data, the
  playlist origin rule, the new package and its release, the demo and Dev-only tools not reachable
  in a Release build. Mediums and above are fixed before F3.
- [ ] **F3. Dev build 2 and TV sitting 2** `[human]` `[release]` (ask; `release.sh --dev`,
  `deploy-mm.sh --dev`). A third build only if fixes need the TV again.
  1. **Both styles, every screen**, against the frames; each theme once; the custom options.
  2. **Nothing loads visibly** (D62): home, each library at each poster size, held scrolling, 10
     pages; then `plex-measure.jsonl` is read: blank-cell samples 0 after warming, p99 frame
     interval under 25 ms, memory under the budget.
  3. **Kids account:** restricted items absent from home, library, search and a shelf card; the
     home shelf shows the kids' Continue Watching after picking kids.
  4. **Playback matrix** (M17's classes plus what it couldn't test): 1080p SDR, 2160p HDR10,
     Dolby Vision 7 and 8.1, TrueHD 7.1 and DTS-HD MA (the receiver's display says PCM 7.1), a
     1080i file (no combing), MPEG-2, VC-1, AV1, PGS / SRT / ASS, **a sidecar subtitle**, a second
     audio track, resume, Skip Intro and Credits, Up Next through two episodes, a transcode by
     choice (1080p SDR to 8 Mb/s), the remux that can't seek (the toast, playback goes on),
     watched state and progress seen from another Plex app, Power during playback (stops, reports,
     home), the display's wake (sound stays on HDMI).
     `ssh mm "/usr/bin/log show --last 2h --predicate 'subsystem == \"dev.mmtvl.launcher\" AND (category == \"Plex\" OR category == \"PlexPlayer\")' --info"`
     and `… | grep -ci 'plex.direct\|X-Plex-Token'` printing 0.
  5. Burn-in: paused overlays gone after 15 s; a browse screen dims after 5 min.
  - Done when: each line is marked by the user; fixes done and re-checked.
- [ ] **F4. Docs** `[doc]`: `CLAUDE.md` (Commands: the new log lines and arguments; Project setup:
  `mmtvl-mpv`, arm64, `PlexKit` and how its tests run, the libmpv update and release steps;
  Conventions: `plexClient`, `plexAudioOutput`, the picture keys, `plex.json` `currentUserID`,
  `plex-users.json`, the Caches folders, the two Keychain accounts, categories `PlexPlayer`, the
  user and PIN rules, the never-log list; a "Plex client (M18)" paragraph), `README.md` (the Plex
  client, the server's "allowed without auth" warning, Plex Pass for Skip), `Licenses/`,
  `App/DevSync.swift` + `DevSyncTests` (`plex-users.json` joins the allow-list), the master plan
  (§5, §6, D12's Plex line, questions).
- [ ] **F5. PR, merge, release 1.5.0, the tile switches** `[human]` `[release]` (each asked):
  gitleaks scans; PR `m18-plex` → `master`, CI watched, squash-merge; `MARKETING_VERSION` 1.5.0;
  `scripts/release.sh`; the release checklist in `CLAUDE.md`; on the mini: Live TV re-checked on
  production (sitting 1's list, item 1), then Settings → Plex → Open Plex With → MMTVL.
  - Done when: `gh release view v1.5.0` and the feed read back; the user confirms the tile opens
    MMTVL's client on production.

## Tests

Named in each step. Totals expected: about 45 new suites, most in `PlexKitTests`. Fixtures use
made-up titles, `.example` hosts and no real ids. Commands: the suite and Staging build above;
`zsh scripts/test_variant.sh && zsh scripts/test_release_checks.sh` after B3 and F4.

## Manual verification

- **D2, the shell (dev Mac, then the TV), with the Demo command lists in D2's entry under
  *Deviations*:** Classic: rail collapsed (`QHEFF`), Back over a library (`bWsMX`), Back on Home
  (`xcXWC`), Switch User focused (`h4lyWF`), a kids profile (`Jfo5H`). Native Side: closed
  (`V0XEK8`), over Home (`qlgHJ`), over a library (`e6Kcv`), kids (`XNMa7`). Native Top: over
  Home (`qA7tp`), over a library (`NIbwY`), the profile menu (`mZrSQ`). Also: the glass blur
  and rim on the sidebar, tab bar and menu; solid panels with Reduce Transparency; no
  animation with Reduce Motion; the slide-in at 60 Hz and above; the mouse (hover focuses,
  a click opens, hovering the collapsed rail expands it); the real user's avatar in the rail,
  sidebar and tab bar; Switch User from each form and its picker's Back; Back never leaves
  Plex, only Home does; an empty show section isn't listed.
- **D4, Home (dev Mac, then the TV).** Demo (`-windowed YES -plexDemo YES -plexDemoStyle <style>
  -plexDemoCommands "<list>"`; the log's "Plex demo: done (…)" line names the focus): Classic, a
  Continue Watching card focused (`VnB0C`): `select,select,right`; its item menu (`KLenZ`):
  `select,select,right,menu`; a poster row: `select,select,down`. Native, the hero's Play:
  `select,select,right,left`; a Continue Watching card (`pO3vM`): `select,select,down`; its item
  menu (`XVVt2`): `select,select,down,menu`; a poster row: `select,select,down,down`. Also: real
  art fading in over the blur placeholders; glass on the hero's buttons, the cards and the menu
  (Clear, Dark Frosted, Reduce Transparency); the row scroll and the card's growth, and none of
  it with Reduce Motion (the backdrop switches without a fade); hover (does a card sliding
  under a still pointer take the focus?); the 40-point sliver of the previous card at the left
  edge of a scrolled row; long titles in the details and the hero; the theme strips
  (`O4e37o`, `r1O7NO`).
- **D6, the library (dev Mac, then the TV).** Demo, from `select,select,back,down,select` (the
  first library): the grid (`XrWVY` / `vvB6x`); Sort: add `up,select` (`xzyX4` / `KH5MA`);
  Filter with Genre's values: add `up,right,select,down,select` (`CrUxL` / `y5cfq`); the jump
  list: add `up,right,right,select` (`B67l5U` / `ibc0s`); empty: add
  `up,right,select,down,select,down,select,up,select,down,down,down,down,select,down,down,select`
  (`Pi7cF` / `cw9WC`). Small and Large posters (`LOFd9` / `ipv5r`, `RZw5c` / `PO7It`) once
  Appearance exists (D10). Also: a held Down glides smoothly at the display's rate, 120 Hz
  included, and the zoom and scroll are one motion (no bounce); Reduce Motion: no glide, no
  zoom easing; a parked pointer over the grid doesn't stop a glide or take the focus; a wheel
  notch is one row, and over an open menu one menu row; hover and click on posters, header
  buttons and menu rows; Try Again with the network down; Native's header buttons with Reduce
  Transparency in Light and the dark themes; the chevrons on a long values menu; the jump
  list's hint isn't clipped; real art over the placeholders.
- **D8, the item pages (dev Mac, then the TV).** Demo command lists, Classic
  (`-plexDemoStyle plex`): audio picker `select,select,select,down,right,select` (`ww1XQ`);
  subtitles `select,select,select,down,right,right,select,up` (`aswXX`); version
  `select,select,select,down,select,up` (`NxuzF`); scrolled `select,select,select,down,down,right`
  (`X6BxIe`); show `select,select,down,down,down,select,down` (`A1MirB`); season with an
  episode's menu `select,select,down,down,down,select,down,down,select,menu` (`MKDKT`, `rFNa9`);
  episode `select,select,down,down,down,select,down,down,select,down,select,right` (`B0Tk8`).
  Native (`-plexDemoStyle native`): audio `select,select,down,select,down,right,select` (`Hy1AP`);
  subtitles `select,select,down,select,down,right,right,select,up` (`q2wpr`); version
  `select,select,down,select,down,select,up` (`P7dfM`); scrolled
  `select,select,down,select,down,down,right` (`GRu7n`); show
  `select,select,down,down,down,down,select,down` (`ERH0g`); season after a tab
  `select,select,down,down,down,down,select,down,down,select,up,up,right,select,down` (`ENu6H`);
  episode menu `select,select,down,down,down,down,select,down,down,select,down,menu` (`rRNNq`);
  episode `select,select,down,down,down,down,select,down,down,select,down,select,right` (`HLi5N`).
  Also: glass and Native's popover over real art; the scroll and backdrop cross-fade, and both
  stopping with Reduce Motion; legibility with Panels → Solid and Reduce Transparency in each
  Native theme; hover and click on buttons, pickers, tabs, cards and picker rows, and that a
  scrolled page's hidden controls take no mouse; a click on the navigation with a picker open
  only closes it; real posters, art and a long title on a real server; an audio or subtitle
  choice is still there after leaving and reopening the item (the server PUT, unverified).
- **D9, Search (dev Mac, then the TV).** Demo lists: `pre` is `select,select,back,up,select`
  (Classic, Native Side) or `select,select,up,left,select` (Native Top,
  `-plexDemoNavigation top`); keyboard: `pre,down,down,right,right,right,right,menu`
  (`DwO0Q` / `oLHFJ`); results: `pre,down,down,right,right,right,right,select,right,right,right,menu`
  (`chMan` / `JSAYy`); no results:
  `pre,down,down,right,right,select,down,right,right,select,left,left,select,down,right,menu`
  (`SxQjU` / `J70QT1`). Also: Native's glass keys and field over art, and their legibility
  with Panels → Solid and Reduce Transparency; no animation with Reduce Motion; hover and
  click on keys, cards and Try Again, and a card cut off at the edge takes no mouse; a
  40-character query; from a real phone on the mini: text types on Search, opens Search from
  Home, and does nothing on a library or an item page; Return opens the first result; a
  real server's results fall into Movies, Shows and Episodes.
- **D10, Appearance and Settings → Plex (dev Mac, then the TV).** Demo lists, Classic
  (`-plexDemoStyle plex`), prefix C = `select,select,back,down,down,down,select`: the list
  `C,down,menu` (`Pj8ud`); the theme grid `C,down,select,down,right,right,menu` (`lTsny`); the
  accent grid `C,down,down,select,right,right,menu` (`QdhN3`). Native Side (`-plexDemoStyle
  native -plexDemoNavigation side`), prefix N =
  `select,select,back,down,down,down,down,down,down,select`: `N,down,menu` (`T1u4d`);
  `N,down,select,down,down,menu` (`LJPjf`); `N,down,down,select,right,select,select,right,menu`
  (`vPt9s`); `N,channelDown,select,menu` (`X7rBKE`). Native Top (`-plexDemoNavigation top`;
  Appearance is in the profile menu), prefix T =
  `select,select,back,right,select,back,left,left,left,select,down,select`, then the same
  tails. Also: walk all 17 presets with Panels → Solid and Reduce Transparency: no glass,
  every text readable, also over real art with Background → Art Behind; the preview's tint
  strength; Reduce Motion: focus jumps; with a grid open, rows take no mouse and a click
  outside closes it; two Home users keep their own Appearance across Switch User; Poster
  Size Small / Large in a real library (`LOFd9` / `ipv5r`, `RZw5c` / `PO7It`). Settings →
  Plex: every row reads right; Home shows a count and a position, no name; **Clear Plex
  Cache on the dev Mac first**: the size is plausible, Cancel is focused first, after the
  clear the client asks who's watching, art loads again, the sign-in and each user's
  Appearance are kept, and `~/Library/Caches/<bundle id>/Plex/` holds no old files.
- **Dev Mac (the user, when a step asks):** A2 (Plex Check); B3's Live TV line when the screen was
  locked for the agent; every `[designer]` step's Demo states against its frames, in both styles
  (one pass at the end of phases C, D and E is enough: three short sessions).
- **The mini and the TV:** two sittings (C5, F3) on two Dev builds, a third build only for fixes;
  then production 1.5.0 (F5). Four notarized builds in all, five at most.
- **Never claimed by an agent:** anything on the TV, the receiver's display, sound, or how a frame
  looks.

- **Feedback round 2, D20–D24 (dev Mac, real server; then the TV at the next Dev build).**
  Full screen from the green button and in the `-windowed` window. **D20:** Native Home's hero
  and an item page's backdrop are sharp for items whose art is good (an item with poor source
  art stays soft: the server upscales it). **D21:** a movie with trailers and extras shows a
  picture on every extras card within a few seconds (its own, or the movie's art dimmed);
  Down to Related shows posters at once; a movie from an older agent shows cast pictures;
  `log show … category == "Plex"` has the `art:` line with its counts. **D22:** open Plex,
  wait five seconds on Home, open a library not visited since Clear Plex Cache: Recommended's
  rows and posters are there at once, and the Library tab's first rows too. **D23:** the chip
  on a 4K Atmos film, a DTS-HD MA film, a Dolby Digital episode and a stereo AAC item; the
  version picker's detail line says the same. **D24:** text full screen with and without
  `-canvasNativeText YES` (as built: off by default, and no difference is expected: the fix didn't work) (Plex Home, an item page, Search, MMTVL's Settings); nothing looks
  different in the 1280 × 720 window; art is as sharp as before, never sharper-and-slower
  (the Art folder's file sizes for a background stay at the screen's pixels).
- **Round 3, D25–D43 (dev Mac first; then the TV at the next Dev build).**
  1. Dev Mac, full screen and the 1280 × 720 `-windowed` window, every screen at real size:
     Settings, the power menu, tile menu and PIN, toasts, YouTube's failure page, the home screen,
     top shelf, carousel and onboarding; Live TV's banner, menus, search, guide and Multiview; Plex
     shell, Who's watching, Home, Search, Library, Grid Lab, item pages, Appearance, Plex Check.
     Look for: sharp text and symbols, nothing clipped or newly truncated, hairlines and rims
     visible, glass and blur as before, the dim behind menus covering the window. Odd window
     sizes (1281 × 721; 1366 × 768 in Multiview: a seam?) and a window mid-resize are unverified.
     (`-canvasRealSize NO` in older entries no longer exists: D42 removed it.)
  2. The TV: everything exactly as before; Settings and Live TV's video and overlay placement.
  3. D25: an item page's Related row with focus on Play shows posters, not fills.
  4. D26: the heroes that were soft, after a relaunch; the log's "removed N files of an older
     cache version".
  5. D43: the real-server art audit (steps in "D43 as built"), as owner and as a managed user.
- **Round 4, D48–D63 (dev Mac first, real server; then the TV at D63's Dev build).** Each line
  names its step. The timing lines: `ssh mm "/usr/bin/log show --last 30m --predicate 'subsystem == \"dev.mmtvl.launcher\" AND category == \"Plex\"' --info" | grep -E 'backdrop after|posters after|first picture|slow frames'`.
  1. D49: open a movie from Home, from a library grid and from Search, press Back: no card on
     the page you return to shows a fill, even for a frame. Go three pages deep (movie → Related
     → Related) and back out. The log's "posters after 0 ms (kept n/n)" for each Back.
  2. D50: Movies → TV Shows → Movies → Home → Movies, on both tabs: no poster appears late. A
     library never visited since launch (wait a minute on Home first) opens with posters there.
  3. D51: rest on a poster for a second in a grid, Select: the background is there as the page
     appears ("backdrop after 0 ms (ahead)"). Select at once on landing: colours, then a fade
     (the accepted case; the line says "(server)" or "(disk)").
  4. D52: Tenet (4K): the Trailers & Extras cards show the dimmed backdrop with the play glyph
     at once, then their own pictures; note the line "extras first picture after N ms" and the
     "extras slow: server" line if it comes.
  5. D53: Native Home, one press Down, one press Right: the hero starts changing as the row
     starts sliding and ends with it. Hold Right: the hero waits until the key is released.
     Read-ahead: in a library grid, in Search and along an item page's Related row, move one
     card at a time and open the second card after the one you paused on without resting on
     it: its background is there at once ("backdrop after 0 ms (ahead)"); arriving on Home
     cards two presses on, the hero's picture and chips are there with no fade-in.
  6. D54: both styles, side and top navigation: along a row, Back returns to its first card,
     Back again shows the navigation, Back again closes it. In a library grid scrolled down:
     Back goes to the top, Back again shows the navigation. On the first card / top: one Back.
  7. D55, D56: Breaking Bad: Seasons → Trailers & Extras → Related → Cast and back up, no
     stutter ("slow frames 0" in the page's line). Native: the title, summary and buttons slide
     up with the rows and the title (logo or words) shrinks into the header; back down it grows.
  8. D57: Classic Home and a Classic library's Recommended, every Classic theme: no line under
     or left of the backdrop.
  9. D58: a library's Recommended, both styles: a focused poster's caption is whole; the next
     row's title and poster tops show dimmed at the bottom; one row down, the row above shows
     dimmed at the top.
  10. D59: Search "the": the first card's ring and shadow are whole; the gaps between groups look
     even; the row runs to the screen's right edge and fades; the caret sits right after the
     last letter (type a space: it moves by one space).
  11. D60: Continue Watching on Home and in Recommended: posters (the show's for an episode)
     with a progress bar and "S2 · E4" captions; a season page's episodes are still stills.
  12. D61: a movie with a trailer has a Trailer button (nothing plays until phase E: a toast
     says so); ⋯ → File Info as the owner shows the path and file name first; a managed user
     and a non-owner have no File Info row. `log show` for the sitting has no path or file name.
  13. D62: Home's and Recommended's hero in both styles show the same chips as the item's page
     (resolution, HDR, audio, CC), after at most a short fade on a title never focused before.

## Risks & fallbacks

| Risk | Signal | Fallback |
|---|---|---|
| The server doesn't enforce a managed user's restrictions everywhere (Q44) | A2 check 4 shows `allowed` | Stop and ask: no Home users in M18, or a client-side block list for the leaking endpoints, stated as weaker than D64 |
| plex.tv's switch behaves differently from the secondary sources (PIN errors, tokens) | A2 checks 2–3 | B6 is written from A2's answers; the picker hides until they are known |
| Two full sets of screens double the UI work and its checks | Phase D runs long | The user can ship one style first (the other greyed out in Appearance); recorded as a deviation, their call |
| mpv master and an unmerged libplacebo patch in production | A playback or Live TV fault in sitting 1 or 2 | Re-pin (`mmtvl-mpv` release 2); Live TV can fall back to its `gpu` renderer (already so, L3); last resort mpv v0.42.0 + `gpu` for everything |
| Publishing binaries with this Mac's paths or a GPL part | B1's `check.sh` | Nothing is published until it passes |
| The held-key scroll can't hold the frame rate in SwiftUI | C5's records | Fewer live effects while moving (mode 3); then an `NSCollectionView` grid for the library only (M17's grid C as reference) |
| The long-lived branch drifts from `master` | Merge conflicts before a Dev build | Merge `master` weekly and before every build; plan and doc commits only on `master` |
| DevSync (in production 1.4.1) overwrites Dev's Plex settings | `plexClient` back to default after a deploy | By design the Dev default is `native` (L19); other Plex state lives in files and accounts the sync never touches |
| `PlexKit`'s tests don't run from the app's scheme | B4 | Host them in `MMTVLTests/PlexKit/` |
| Deinterlacing with VideoToolbox frames fails | E1's log line "no deinterlace filter available" | `hwdec=no` for interlaced files |
| Plex's branding rules | A design that reads as a copy | The *Plex* style follows structure only; own colours, icons (SF Symbols) and type; the app is never named after Plex |

## Decisions needed from the user

All answered 2026-12-09 unless marked.

| # | Question | Answer |
|---|---|---|
| 1 | Where the plan is committed | On `master` |
| 2 | Which user Plex opens as (D64) | The picker every time Plex opens; the main account keeps its PIN protection; kids' accounts need no PIN; leaving Plex and coming back inside 60 s asks nothing (L10, L11; the planner's reading, to confirm at C5) |
| 3 | Leaving a kids account when an adult has no Plex PIN | MMTVL's launcher PIN as the backstop (L11) |
| 4 | How deep the two styles differ (Q48) | Two full sets of screens (L14); confirmed again at A4 |
| 5 | Which mpv ships (Q47) | Our own LGPL build in a dedicated public repo (L2); creating it and publishing are asked at B2 |
| 6 | When production moves to the new mpv | Only with the Plex client (L1) |
| 7 | Plex Companion (Q43) | Not in M18 |
| 8 | The two styles, the default style, theme options | **Answered 2026-12-09 (A4; default style and the added themes confirmed at A6).** Both styles approved as revised (`d306280`). On-screen names **Classic** (the Plex-like style) and **Native**. Default style: **Classic** (the user is open to changing it; asked again at A6). Two full sets of screens confirmed (Q48). The presets and custom options are a go, Panels included; **more colour themes wanted**: the nine read as pastel, so A5 adds bolder, more saturated presets to both styles. *Native* follows `glassStyle`. **Native navigation is a per-user option, Side (default) or Top**; **Back never leaves the client, only Home does**: on Home or a library's top level Back shows the navigation in place at any scroll position (sidebar slides in; tab bar drops in as an overlay), focus on the current entry; Back again closes it and returns to the same item; inside a page Back steps out one level first. Classic: Back moves focus to its side rail. Not given: the Plex HTPC comparison (findings F's unverified points); asked again at A6 |
| 9 | The held-key scroll and its speed | **Open: step C5** |
| 10 | Run of 2026-12-09 (section A): push `master` (1 ahead, the plan) before cutting `m18-plex` | Yes, after the gitleaks scan; later plan commits of the run stay local until asked |
| 11 | Run of 2026-12-09: the human steps A2, A4, A6 | The run stops at each gate: A1 and A3 first, then A2 + A4 handed over together, then A5, A6, A7 |
| 13 | Run of 2026-12-10 (section B): may the run do B2 once B1 passes `check.sh` twice, its security review and gitleaks | Yes: create the public repo `dwolcot1/mmtvl-mpv` and publish `v0.43.0-dev.1` in this run (both of B2's asks, for this run only) |
| 14 | Run of 2026-12-10: parallel groups | B1 (outside the repo) beside the chain B4 → B5 → B7 → B8 → B9 in the worktree `m18-plex`; **B6 in its own worktree beside B5** (its own files; merged back after B5, then rebuilt and re-tested); B3 after B2, between chain steps (it and B4 both edit `project.pbxproj`) |
| 15 | Run of 2026-12-10: push `master` (21 ahead) | Yes, now, after the gitleaks scans; the run's later plan commits stay local until asked |
| 16 | Run of 2026-12-10: the known `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()` failure on a 2x screen | Accepted as known for this run: QA expects exactly that one failure and fails a step on any other; the fix is placed elsewhere |
| 17 | Run of 2026-12-10 (phase C): parallel groups | **C1 ∥ C2, then C3, then C4.** C2 only adds `MMTVL/Plex/Theme/` and its tests, so it is built in a worktree cut by hand from `m18-plex` (`m18-c2`; the Agent tool's own isolation cuts from `master`) and merged back after C1 is committed, then rebuilt and re-tested. C3 needs C1's session and C2's tokens; C4 needs C1's `GridFocus` and demo and shares `PlexModel`, `AppDelegate` and Settings with C3: in order |
| 18 | Run of 2026-12-10 (phase C): what the run does at C5 | **Prepare and deploy:** after C4, the range's QA and security review, the run merges `master` into `m18-plex` and runs the gitleaks scans; the user runs `scripts/release.sh --dev` in Terminal; then the release agent runs `scripts/deploy-mm.sh --dev` (approved for this run only). The TV checks stay the user's; `--switch prod` is asked again |
| 19 | Run of 2026-12-10 (phase C): where the plan is kept current (the session runs in the worktree `m18-plex`) | On `master`, as before (L1): edited in the main checkout by path and committed there; `master` is merged into `m18-plex` at the run's start and before the Dev build |
| 20 | Run of 2026-12-10 (phase C): push `master` (9 ahead, plan commits) | Yes, now, after the gitleaks scan; the run's later plan commits stay local until asked. Decision 16 (the one known `TileArtTests` failure) is carried into this run unchanged (the orchestrator's assumption, not asked again) |
| 21 | Run of 2026-12-11 (phase D): parallel groups | **D1 → D2, then (D3 → D4) ∥ (D5 → D6), then D7 → D8 → D9 → D10.** D1 and D2 (the shell) come first: every other screen sits in it. Home (D3, D4) stays in the worktree `m18-plex`; Library (D5, D6) is built in a worktree cut by hand from `m18-plex` (`m18-d-library`; the Agent tool's own isolation cuts from `master`), with its own `build/`, and merged back after D4 is committed, then rebuilt and re-tested. Detail is opened from both, and Search and Appearance / Settings share `AppDelegate` and Settings: in order |
| 22 | Run of 2026-12-11 (phase D): push `master` (3 ahead, plan commits) | Yes, now, after the gitleaks scan; the run's later plan commits stay local until asked. Decisions 16 (the one known `TileArtTests` failure on a 2x screen) and 19 (the plan is kept on `master` in the main checkout) are carried into this run unchanged (the orchestrator's assumption, not asked again) |
| 23 | Run of 2026-12-11 (phase D): a Dev build at the end | **Prepare only:** after D10, the range's QA and security review, the run merges `master` into `m18-plex` and runs the gitleaks scans, then ends with the checklist. The user runs `scripts/release.sh --dev` when they want a build; the deploy to the mini is asked then |
| 24 | Run of 2026-12-11 (phase D): the Lab-first look at the grid's bounce fix and the larger focus scale (sitting 1) | **Build both, judge later:** D5 changes `GridFocus` and the Lab (scale and scroll as one motion, a larger focus scale), D6 builds the library grid on the same rule; the user judges both at the next Dev build or on the dev Mac. Recorded as a pending approval when D5 is done |
| 12 | Run of 2026-12-09: parallel groups, and where `design/plex.pen` is committed | A1 (worktree `.claude/worktrees/m18-plex`, branch `m18-plex`) and A3 run in parallel: no shared files, A3 builds nothing. `design/plex.pen` is committed on `master` in the main checkout (one stable copy for Pencil); the branch gets it with each merge of `master`. A5 after A4, A7 after A6, in order |

| 25 | Run of feedback round 2 (D20–D24): parallel groups | **Recommended: D20 → D21 in the worktree `m18-plex`; D22, D23, D24 each in a worktree cut by hand from `m18-plex`** (`m18-d22`…), merged back in the order D23, D22, D24 with the full suite after each merge (D21 and D23 both edit `DetailContent.swift`, in different functions; D22 and D24 touch `PlexModel` / `AppRouter` / `PlexRootView`). ~~Open: asked at the run's start~~ **Answered 2026-12-14: the recommended groups** |
| 26 | Run of feedback round 2: push `master` (plan commits ahead of `origin/master`) | **Recommended: yes, after the gitleaks scan**, as in decisions 15, 20, 22; later plan commits stay local. ~~Open~~ **Answered 2026-12-14: yes, push after the gitleaks scan** |
| 27 | Run of feedback round 2: a Dev build at the end | **Recommended: prepare only** (range QA, merge `master`, gitleaks), as decision 23; the user looks on the dev Mac first (`open build/Build/Products/Debug/MMTVL.app --args -windowed YES`), and runs `scripts/release.sh --dev` when they want it on the mini. ~~Open~~ **Answered 2026-12-14: prepare only** |
| 28 | Run of feedback round 2: the known `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()` failure on a 2x screen, and the plan kept on `master` | **Recommended: carried unchanged** (decisions 16, 19). ~~Open~~ **Answered 2026-12-14: both carried** |
| 29 | The audio chip's wording (D23) | **Answered 2026-12-14: one chip, format + layout** ("Dolby Atmos 7.1", "DTS-HD MA 5.1"); Atmos and DTS:X replace the carrier's name; it follows the selected audio track |
| 30 | Soft text in full screen on the dev Mac (D24) | **Answered 2026-12-14:** text should be rendered at the display's resolution, not scaled: D24 tries it app-wide, with an argument to compare |
| 31 | The transcoder's `upscale` for small backgrounds (2026-12-14, after the hero finding) | **Answered 2026-12-14: leave `upscale=1`**; do the cache fix (D26) |
| 32 | Low-resolution backgrounds on the server | **Answered 2026-12-14: A then B.** A: an audit that measures and lists them (D43). B: MMTVL shows the server's alternatives with sizes and the user picks, owner account only (D44). Not C (fetching from TMDB in the client: it breaks the image rule) |
| 33 | Soft text: the real fix (2026-12-14) | **Answered 2026-12-14: real-size layout** (views lay out at the window's size; the 1920 × 1080 canvas stays the design unit), **inside M18, before phase E**, the Plex screens included; **a spike first** (D27); **the full migration is built whatever the spike says** about counter-scaled text (D28–D42). The planner's recommendation was its own milestone after M18; the user chose M18 |
| 34 | Better backgrounds after D43's answers (2026-12-16) | **Answered 2026-12-16:** a per-item picker and restore in the item menu, Restore All in Settings, and an opt-in idle task that may write as the owner with nobody present once the setting is on; the write is first proven by a Dev-only test on one item; restore = the exact previous entry, else the server's default; movies, shows, seasons and collections; the managed-user audit run is dropped. | – | D44–D47 |
| 35 | Feedback round 4 (2026-12-16, asked while planning) | **Answered 2026-12-16.** (a) The Classic hard edge was seen on **Home / library Recommended** (D57). (b) **File Info is for the server's owner only** (D61). (c) The new Back rule (start of the row or top of the grid first, then the navigation) applies to **both styles**; it replaces decision 8's "Back shows the navigation in place at any scroll position" (D54). (d) Library Recommended gets a **shorter hero with the rows above and below peeking**, dimmed and fading into the screen's edges (D58). | – | D54, D57, D58, D61 |
| 41 | Read-ahead (2026-12-16, after the plan was written) | **Answered 2026-12-16:** the user asked for adjacent items to be preloaded "anticipating the scroll", then for D53's neighbour rule to apply **everywhere**, not only Home and Recommended. D53 now reads ahead the next two items in the direction of travel, the one behind and one on each side, on every screen with cards: details cached, background decoded. Two ahead and the details are the planner's reading of "the next 1 or 2 artwork/content". | – | D53 |
| 36 | Run of feedback round 4 (D48–D63): order and parallel groups | **Recommended:** in the worktree `m18-plex`, in order: D48 → D49 → D50 → D51 → D52 → D53 → D54 → D57 → D58 → D60 → D62 (they share `PlexModel`, `PlexHomeModel`, `HomeViewParts`); beside them, in a worktree cut by hand from `m18-plex` after D49 is committed (`m18-r4-detail`): D55 → D56 → D61 (the item page's files); and in a second one (`m18-r4-search`): D59. Each is merged back with the full suite run after the merge. ~~**Open: asked at the run's start**~~ **Answered 2026-12-16: as recommended** |
| 37 | Run of feedback round 4: push `master` (27 ahead of `origin/master`: plan commits and "Build 59 (Dev)") | **Recommended: yes, after the gitleaks scan**, as decisions 15, 20, 22, 26; later plan commits stay local. ~~**Open**~~ **Answered 2026-12-16: yes, push after the gitleaks scan** |
| 38 | Run of feedback round 4: a Dev build at the end (D63) | **Recommended: prepare only** (range QA, security review of D61, merge `master`, gitleaks), as decisions 23 and 27; the user runs `scripts/release.sh --dev` in Terminal, and the deploy to the mini (`scripts/deploy-mm.sh --dev`) is asked then. ~~**Open**~~ **Answered 2026-12-16: prepare only** |
| 39 | Run of feedback round 4: the known `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()` failure on a 2x screen, and the plan kept on `master` | **Recommended: both carried unchanged** (decisions 16, 19). ~~**Open**~~ **Answered 2026-12-16: both carried** |
| 40 | Round 4 before or after D44–D47 (better backgrounds) | **Recommended: round 4 first** (it is what the user sees at every press; D44 still waits for its own go). ~~**Open**~~ **Answered 2026-12-16: round 4 first; this run covers D48–D62 only (D63 is the user's sitting; D44–D47 and phases E, F are not in scope)** |

## Deviations & questions

*(Executors append here: date, step, what happened, what they need.)*

- **2026-12-09, A3 (done, `aad6109`).** `design/plex.pen`: 7 frames (ids: Plex Home `VnB0C`, Plex Movie
  page `H35m9`, Native Home `pO3vM`, Native Movie page `P2Q9t`, theme strips `O4e37o` and `r1O7NO`,
  options `aSBga`), 111 variables on one axis `plexTheme` with the nine modes. QA round 1: PASS with
  one major (type sizes, spacing, some radii literal), fixed; round 2: PASS.
  - Mechanical: Pencil can't create a file, so an empty skeleton was written and opened in Pen; all
    content went through the Pencil MCP.
  - The user's `mmtvl.pen` is empty (no variables): the `plex…` names follow the plan instead.
  - **For C2's token list:** Pencil can't bind width or height to a variable (the frames use literals
    equal to the size tokens), and an opacity variable is a percentage (`plexArtOpacity` is 0–100:
    Swift uses value / 100). Lettering and insets inside the made-up art stay literal.
  - Added beyond the step: a spacing scale (`plexSpace0`…`plexSpace120`), glass-step and glass-rim
    tokens, and a "Panels" (five glass steps) section on the options frame. Asked at A4.
  - QA minors left for A5: the options frame's node name still ends "(L16)"; its Background note
    says "UltraBlurColors" (an API term); Native Home's page dots sit ~10 px under the buttons;
    Native Light tertiary text is 4.0:1 at the dark end of the gradient (passes large text only).
  - The designer's suggestions for A4: call the *Plex* style "Classic" on screen; *Native* follows
    `glassStyle` by default; drop Panels from the *Plex* style.

- **2026-12-09, A1 (done, `cecc052` on `m18-plex`).** QA round 1 PASS with minors, security review: no
  confirmed medium or above, one plausible medium; all fixed in one round; QA round 2 PASS (2270
  tests, Staging builds, the Release binary holds no Plex Check code).
  - Beyond the step, from the security review: every switch action re-checks the admin's token and
    writes `admin.tokenStillValid` (whether a switch under MMTVL's device identity disturbs the
    admin's token is **unverified** until A2); `-plexCheck YES` goes through the launcher PIN when
    one is set (`PINPurpose.openPlexCheck`); the stream `PUT` is skipped unless an audio stream is
    already selected and never sends `allParts`.
  - `plex-check.json` is JSON Lines. Known small sets (restriction profiles, marker types, image
    types, part indexes, content types) are allow-listed, anything else is `other` plus a count;
    hub identifiers and sort key names stay open (masked parts) because A2 has to learn them.
  - **Run A2 on the dev Mac's Debug build, not the mini's Dev build** (Dev shares production's
    `clientIdentifier` through DevSync).
  - Check 6's timeline post may move the item in Continue Watching (last-viewed time); the PIN
    goes to plex.tv as a `pin` query field (python-plexapi's form; whether a form body works is
    unverified: try it first for the production picker, C3).
  - QA minors left: a one-word hub identifier part (≤ 24 lowercase letters) is written as is (a
    custom hub's one-word name could reach the file: read the file before sharing it);
    `openPlexCheckAskingPIN` called while Settings is open skips `settings.screenDidClose()` (same
    shape as `.openSettings`; the argument fires 2 s after launch). Not verified: the screen's
    look, the PIN path in the running app (no launcher PIN on the dev Mac).

- **2026-12-09, A4 (in progress; the user's first answers, frames revised).** Answered: the *Plex*
  style is called **Classic** on screen, *Native* keeps its name; *Native* follows `glassStyle`;
  both focus states stay. Changes made in `design/plex.pen`: Classic takes Native's rounded cards
  (`plexPosterCornerRadius`, `plexCardCornerRadius` 6 → 16) and larger titles (`plexRowTitleSize`
  31 → 38, new `plexItemTitleSize` 31 / 29, item titles at `plexTitle1Size`); the Native movie
  page loses its right-hand information column, gets Video / Audio / Subtitles dropdowns below
  Resume and a position bar with the time left; picker values no longer repeat the badges (both
  styles). Two Native navigation candidates drawn for the user's pick: tab bar (`qA7tp`) and
  hidden sidebar (`qlgHJ`); the designer recommends the sidebar (Back on Home opens it, never
  leaves the client: a rule for A5's shell). Frames are now named `Classic / …`; the theme
  **mode values still read "Plex Dark" …** (renaming is a pass over all variables: decide at A7).
  A3's QA minors are cleared. Not re-run through QA: checked by the orchestrator by eye; A5's QA
  covers the whole file. **Still open at A4:** Native's navigation, the default style, the
  presets and custom options (Panels), Q48's confirmation, the findings-F points against Plex HTPC.

- **2026-12-09, A5 (done, `79cc92f`).** 122 frames, every A5 state and every C–E state in both styles;
  124 variables; `plexTheme` has 17 modes: Classic Dark, Light, High Contrast, Moonlight, Crimson,
  Cobalt, Emerald, Violet; Native MMTVL Glass, Dark, Light, High Contrast, Moonlight, Crimson,
  Cobalt, Emerald, Violet (the modes were renamed from "Plex …"; 723 nodes resolved the same
  before and after). QA: round 1 PASS with 3 majors (Classic buttons without padding, from
  bindings to variables that don't exist, which Pencil drops silently; repeated facts; stale
  exports), round 2 PASS with 2 majors (content reading through Classic menus and sheets), round
  3 PASS, no majors.
  - New tokens of note: `plexMenuFill` (opaque in Classic, dark-frosted glass in Native),
    `plexRailFill`, `plexAvatarFocusRing` / `…Width`, the tab bar and sidebar sizes, per-style
    poster sizes (Classic 8/7/6 columns beside its rail; Classic Home's poster row is now 200×300).
  - Design choices made in A5, for the user at A6: Classic's stream and player menus are a
    right-hand side sheet, Native's are glass popovers (the movie pickers open beside the picker
    row); Classic chapters are a list, Native's a strip of thumbnails; the season page has a
    Resume row and no stream pickers (the show page carries them for its on-deck episode);
    on Native Top, Switch User and Appearance are in a profile menu, on Native Side they are
    sidebar entries (the approved `qlgHJ` has no Appearance entry: align in A7 or at A6); the item
    menus leave out "Remove from Continue Watching" and "Resume from…".
  - **Focus graphs (for A7).** Shared: library grid, Who's Watching, PIN, search, item menu,
    Appearance list (Native has one more row), Still watching, error panels, Up Next. Different:
    the shell, show / episode / movie pages, season page, player controls, player and stream
    menus, chapters, the Appearance preset grid (9 against 8).
  - QA minors left: the Classic jump hint (`B67l5U`) is still ~95 % alpha; Native theme presets
    (`LJPjf`) third row a few px off; sample captions disagree ("48 min left" against 31 / 43).
    Not drawn (outside A5's list): D10's Settings → Plex pages, E6's shelf hint. About 20 of the
    122 PNGs were checked by node data only, never opened as images.
  - Exports: `/private/tmp/claude-501/s/423375494300/scratchpad/m18-a5/` (the scratchpad doesn't
    survive a restart; re-export from the pen).

- **2026-12-09, A6 (the user's answers).** The full design is **approved with one change**: Native
  uses more of the accent colour for selections, as Classic does (being applied; the step closes
  when that passes QA). The eight bolder themes are approved. Default style: **Classic**
  (confirmed). A5's design choices (side sheet against popovers, chapters list against strip, the
  season page without pickers, the profile menu on Native Top, the shorter item menus) are
  approved. Not answered: the Plex HTPC comparison (findings F's unverified points stay
  unverified; Classic follows the approved frames).

- **2026-12-09, A6 (the change, done, `e3f12de`).** Native, every mode but High Contrast: a focused
  row, button, tab or key is filled with the accent (`plexFocusFill`), a focused card or poster has
  an outer accent ring (`plexFocusRing`, 4 pt) with a dark inner separator (`plexFocusSeparator`);
  selected-not-focused is a soft accent tint (`plexTabSelectedFill`; Native Light adds an accent
  outline, `plexSelectedStroke`) or an accent mark (`plexSelectedMark`); one accent-filled element
  per frame. Progress bars use the accent (user, 2026-12-09) on a near-opaque dark track with a
  2-pt outline; the scrub thumb follows `plexProgressFill`; buffered is `plexProgressBuffered`.
  New `plexError` (both styles). Kept neutral: the avatar focus ring and the chosen accent
  swatch's ring (white), watched badges. QA round 1 FAIL (two contrast pairs), round 2 PASS.
  Minors left: `LJPjf`'s focused preset label touches its ring; Crimson's error colour is close to
  its accent; the strip's "43 min left" against the hero's 48; the Classic jump hint ~95 % alpha.
  Not checked by eye: Native Light as a full frame (only the 0.25× strip exists).

- **2026-12-09, A7 (done).** Each UI step of C–E (C2, C3, D2, D4, D6, D8, D9, D10, E5) carries an
  "A7" entry: frames by id in both styles, whether the styles share a focus model, the rules from
  A4–A6. Deviation: the token list is a separate file, [M18-design-reference.md](M18-design-reference.md)
  (tokens, the frame index, which variables each screen binds; 600 lines), instead of an appendix
  inside this file. Found while generating it: 26 of the 133 variables are bound by no node (sizes
  Pencil can't bind, the durations, `plexOnAccent`): they are still tokens; and no full-size frame
  is drawn in 15 of the 17 themes (only the strips and the preset grids), so those themes are
  first seen whole in the app (C5's sitting).

- **2026-12-09, the user's answers after A7.** Pending approvals 1 and 2: approved. **Q43's phone
  check:** the Plex app on the user's phone does **not** list Plex HTPC as a player (as far as
  they can see; a setting that would enable it is unverified). **Classic against Plex HTPC:**
  approved as drawn, for now; findings F's layout points stay unverified and can be raised at C5.
  A2 (Plex Check) is still the user's to run.

- **2026-12-09, A2 (first run by the user; `plex-check.json`, 6 lines; findings E not yet rewritten).**
  - **Check 1:** v1 (XML) and v2 (JSON) both 200; 4 users: 1 admin (the only PIN-protected one), 3
    managed, no guest; every user has a `uuid`; `restrictionProfile` is empty on all (the
    restrictions are per-library sharing and label / rating filters, the user says).
  - **Check 2:** v1 switch to a managed user without a PIN: 201, a token in `authToken` /
    `authenticationToken` (XML). v2 switch to the admin with the PIN: 201, `authToken` (JSON). The
    admin's token still works after each (`admin.tokenStillValid` true): the security review's
    plausible medium is answered. **Not run:** v2 on a managed user, Switch Twice, the wrong PIN
    (the error's shape and status are still unverified for C3).
  - **Check 3:** `/api/v2/resources` as the managed user lists the server with its own
    `accessToken` (differs from the user token and from the admin's server token); sections 200.
  - **Check 4 (Q44): the blocked item is `absent` or `denied` on all eight routes** (metadata 404,
    photo 404, related 404, part file 403, section listing denied, search, both hubs absent); the
    managed user sees 2 of the admin's 9 sections. **But the control failed:** the "allowed" item
    gave the same answers, so both picked items sit in libraries the managed user isn't given.
    Proven: the server enforces **library sharing** on every route tried, by direct id too. **Not
    proven: a label or rating filter inside a shared library** (the case D64 leans on for the
    users' TV filters). Needs a second run with a blocked item that is inside one of the two
    shared libraries and an allowed item the managed user really sees; the picker lists only the
    newest items by rating, so it may need a small change to list from the managed user's own
    sections (a fix for the A1 implementer).
  - **Check 5:** hub identifiers, sorts (movie 9, show 8), filters (28 / 15), `firstCharacter`,
    paging with `totalSize`, the image paths (`/library/metadata/#/thumb|art|clearLogo|squareArt/#`),
    `Image` types `background`, `backgroundSquare`, `clearLogo`, `coverPoster`, `UltraBlurColors`
    (four corners), `includeExtras` → `Extras`, `includeMarkers` → `Marker` are answered.
    **Unanswered (the sample had none):** episodes 0, markers on episodes 0, chapters 0 and their
    thumbs, BIF part indexes 0, sidecar subtitles 0, show `firstCharacter` 0. The stream `PUT` 200.
  - **Check 6:** not run: Continue Watching was empty for the admin. Needs one item in progress.

- **2026-12-09, A2 (second run by the user; lines 6–11).**
  - **Check 6:** the stopped timeline at the item's own offset: 200; the answer's fields are
    `playbackState`, `size`, `skipCount`, `viewCount`, `viewOffset`; no `terminationCode`.
  - **Wrong PIN (v1, the admin):** HTTP **401**, an XML body with `code` and `status` (code 401),
    no token; the admin's token still valid afterwards. C3's `.wrongPIN` = 401 on the switch.
    `.rateLimited`'s shape is still unverified (never provoked, on purpose).
  - **Switch Twice (v1, the admin, PIN):** both 201, **the two tokens are equal**: a switch under
    one client identifier returns the same token, it doesn't mint a new one each time.
  - **v2 on a managed user without a PIN:** 201, JSON, `authToken`.
  - **Check 4 was tried twice and didn't run** (`failure:prerequisite`): the switches before it
    cleared the server token, and check 3 wasn't run again. Still open with the control problem
    above. **Usability note for the fix:** check 4 should do check 3's exchange itself.

- **2026-12-10, A2: Plex Check reworked for check 4 and 5 (uncommitted in the worktree `m18-plex`,
  on top of `cecc052`; 2290 tests pass, Staging builds, Release holds no Plex Check code).** Check 4
  now exchanges the server token itself, picks its blocked item from what a filter hides inside
  the managed user's own libraries (admin's listing against the user's, by key) and a same-type
  control the user sees, probes 18 routes with both tokens, and writes `route.<name>` = `proven` |
  `leak` | `failed` | `noControl` (proven = the admin's identical request serves the blocked item,
  the user's doesn't, the user's request for the control does), counts, and alerts LEAK / CONTROL
  FAILED / NOTHING PROVEN. Check 5 samples wider. Security review: one medium (the summary read
  as all clear), fixed. QA: round 1 PASS, then four FAILs (`qa` twice, `qa-deep` twice), each a
  route that could read `proven` without evidence; five fix rounds. **Still open after round 5:**
  `route.hubsPromoted` and `route.hubsSection` accept evidence from hubs that are personal or
  rotating but not on the deny-list (Rediscover, Start Watching, genre hubs; identifiers
  unverified), and `route.related` reads a 200 with an empty list as withheld. No missed leak, no
  private value in the file or log, was found in any round. The run stopped here: pending
  approval 3.
  - How to read a result meanwhile: only `proven` is evidence; `noControl` and `failed` are no
    evidence either way; `blocked.kind = unshared` tests sharing, not filters; any `leak` is real.
    Not probed: playlists, collections, post-play, `firstCharacter`, starting playback.

- **2026-12-10, A2: the Plex Check rework is committed (`f6de612` on `m18-plex`).** The user chose
  pending approval 3's option 1: `hubsPromoted`, `hubsSection` and `related` join
  `hubsContinueWatching` and `onDeck` as routes that can show a leak but never prove. Routes that
  can prove: metadata, search, recentlyAdded, sectionAll, sectionAllByID (only when the server
  honours `id=`), photo, partFile, and for shows children, allLeaves, seasonChildren,
  episodeMetadata, episodePartFile, episodePhoto. `qa-deep` round 6: PASS (2291 tests, Staging
  builds, a clean Release build holds no Plex Check text). Minors left: a misplaced doc comment
  above `leakAlert`; a `route.related = leak` needs `blocked.related.count` read before acting on
  it (a non-empty list of other titles counts as a leak, the safe direction). Unverified until
  the rerun: the server's answers to `id=`, `sort=titleSort` on a show section, the recently
  added and on-deck lists' shapes, content types. **Next: the user reruns checks 1, 2, 4 and 5.**

- **2026-12-10, A2: check 4 rerun twice on `f6de612` (lines 14 and 16), a filtered show against a
  visible show, `control` passed, `typesMatch` true, `idHonoured` true.** The managed user's two
  libraries: 609 items for the admin, 304 for the user; **305 shows hidden by the filter**, no
  movie hidden.
  - **Run 1: 12 routes proven, 0 leaks.** Withheld from the managed user while the admin's
    identical request is served: metadata (404), search, both section listings, related (404),
    the poster through the transcoder (404), the show's part route (403), children, allLeaves and
    a season's children (404), an episode's metadata (404), **its file (403)** and its thumb (404).
    No control: the hub routes, On Deck, Recently Added.
  - **Run 2, 83 s later: `route.photo` and `route.episodePhoto` = `leak` (200); the other 10 still
    proven.** The stop-and-ask case, raised with the user.
  - **Orchestrator's reading (inferred, unverified):** the photo transcoder answers from its
    cache without checking the item. In run 1 the user's request came first (404), then the
    admin's identical request filled the cache; in run 2 the user's request hit it. That holds
    only if the same show was picked both times (asked). If so: a managed user's token can fetch
    a hidden item's **artwork** when it knows the item's internal thumb path and size and someone
    allowed has already asked for it; titles, listings, search, episodes and files stay withheld.
    How to check: run 4 twice on a show never tested (clean, then leak), or once with a different
    size.
  - **Check 5 (line 15):** episodes come from the hubs (12, 10 shows); markers `intro` and
    `credits` with `startTimeOffset` / `endTimeOffset` / `final`; chapters on 8 of 12 movies, thumbs
    at `/library/media/#/chapterImages/#`; a sidecar subtitle at `/library/streams/#`; **no BIF
    indexes on any part read**; the first show section still lists 0 shows and 0 jump letters for
    the admin (an empty library first in the order, most likely: the check should pick a show
    section that has items); the show sorts' extra key is `episode.*`.

- **2026-12-10, Q44 answered by the user: Home users go ahead (D64 stands).** The server enforces
  a managed user's label / rating filter on metadata, listings, search, seasons, episodes and
  files. Known limit: the photo transcoder can serve a hidden item's artwork from its cache to a
  token that asks with the item's own thumb path. Rules for B5–B9, C3 and the image pipeline: an
  image request is built only from metadata the **current user's** token returned; the artwork
  cache is scoped per user; the limit goes into D64's text and the README at F4. The user is
  "pretty sure" the same show was picked in both runs, which fits the cache explanation (still
  inferred: not tested with a second, untouched show).
  The user also says video preview thumbnails are on for the libraries, though check 5 found no
  `indexes` on any part: the check's reading of BIF indexes is suspect (being fixed with the
  empty-first-show-section problem).

- **2026-12-10, A2: check 5 fixed (`490d566` on `m18-plex`; `qa-deep` PASS, four minors).** It used the
  first show section, which lists nothing for the admin, and skipped its episode forms once the
  hubs had filled the sample. It now uses the first show section that lists shows, counts
  sections by type, reads one item as XML for a part's `indexes`, and probes the BIF endpoints
  (`/library/parts/#/indexes/sd` with a 16-byte Range, and one frame). Sources (python-plexapi,
  the community OpenAPI spec) name no flag that adds `indexes`; whether the server's JSON omits
  it is unverified until the rerun. Minors left: a BIF over 16 MiB from a server that ignores
  Range reads as `tooLarge`; three untested paths; a case-sensitive section type compare.
  **Next: the user reruns check 5.**
- **2026-12-10, found outside M18: `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()` fails on
  a 2x main screen** (`TileArtTests.swift:160`: 1024 against 512). `TileArt.glyph(of:key:)`
  (`MMTVL/Launcher/TileArt.swift:116-122`) rasterizes with no context or hints, so the size is
  512 points × the main screen's scale; `Theme.glyphArtIconPixels` and its comment say pixels.
  It began at 01:16 on 2026-12-10 when a Screen Sharing session replaced this Mac's 1x display
  with a 2x virtual one (`qa-deep`, WindowServer log); the full suite is 2292 of 2293 on this
  Mac until the 1x display is back or the code pins the scale (`hints: [.ctm: identity]`). On
  the mini's HiDPI TV each glyph icon is therefore 1024², about 4 MB instead of 1 MB. Not fixed
  here (another milestone's code): for the user to place.

- **2026-12-10, A2 done.** Check 5's last run (line 17) answered the show section, the episode
  listings and the jump list; preview thumbnails stay unverified (no `indexes`, the BIF endpoints
  404). Everything is written into findings E under "A2's answers", with the fallbacks for what
  is still unverified.

- **2026-12-10, B4 (done, `d64509f` on `m18-plex`).** QA round 1 PASS; security review: nothing at
  medium or above, three lows, all fixed in one round (a cancellation race that could leave
  `send` hanging; no total-time limit, now `PlexTransport.resourceTimeout` = 120 s; `PlexAPI.PIN`
  and `Resource` printed their tokens, now redacted in description and Mirror); QA round 2 PASS
  (2308 tests, Staging and Release build).
  - **The plan's fallback was used: the app's scheme can't run a local package's test target**
    (`-only-testing:PlexKitTests` → "isn't a member of the specified test plan or scheme"; a full
    run skips them silently). PlexKit has no `testTarget`; its tests are
    `MMTVLTests/PlexKit/*.swift` with `import PlexKit`, public API only (one `@_spi(Testing)`
    seam on the transport). **B5–B9's `Tests/PlexKitTests/…` paths, fixtures included, read
    `MMTVLTests/PlexKit/…`.** `CLAUDE.md`'s "tests never import packages" line gets PlexKit as an
    exception at F4.
  - Differences from the outline: `PlexTransport.send` is a `let` (the https and cap guards
    can't be swapped out); `PlexResponse` carries `contentType`; `PlexClientInfo` has `product`;
    no GRDB dependency yet (B7 adds it); `PlexConfig`'s pure parts stay in the app (not in B4's
    file list; move when a step needs them). `PlexAccount` and the shelf images now refuse
    redirects and plain http and are size-capped (L5's intent); the live session has no URL cache.
  - Left: Plex Check's own transport copy keeps the theoretical cancellation race (Debug / Dev
    only). Minors: `live(configuration:)` makes a session per call (tests only today); two
    timing-based tests (generous margins, 5 of 5 runs). **Unverified:** plex.tv's resources answer
    staying under 1 MiB for a large account; a real sign-in, Continue Watching and shelf images
    through the new transport (look at the next Dev build, C5).
- **2026-12-10, B1 (built; QA and security review running).** `~/Developer/mmtvl-mpv`: `build.sh`,
  `check.sh`, `pins.sh`, `Package.swift` (29 binary targets, tag `v0.43.0-dev.1`), `dist/` (29
  zips, 27 MB; 10 source tarballs, 40 MB). Two clean runs exit 0 (about 5.5 min each); the render
  test creates a context with `gpu-next` and `gpu`. Pins: mpv `fada47d1`, FFmpeg n9.1 `74e43935`,
  libplacebo `172aff82` (**MR 962 still open** on 2026-12-10: M17's pin kept). FFmpeg reports
  "LGPL version 3 or later". 9 frameworks are built here (Libmpv, the seven Libav* / Libsw*,
  Libplacebo); the other 20 are MPVKit's prebuilds thinned to arm64 and stripped. Source tarballs
  beyond the plan's four: GnuTLS, Nettle, GMP, libbluray, uchardet, the build scripts. `sources/`
  is `source-info/` (it collides with `Sources/` on a case-insensitive disk); the Swift package
  is named `mmtvl-mpv`, product `MPVKit` and the module names unchanged. Four choices taken as
  recommended: pending approvals 5–8.

- **2026-12-10, B5 (done, `3033e67` on `m18-plex`).** QA PASS (2355 tests, Staging builds), one minor.
  `PlexServer` (a failable init: https, origin only), `PlexKeys` (`isPlainKey`, the origin rule,
  the image allow-list: exactly `/library/metadata/#/{thumb|art|clearLogo|squareArt}/#` and
  `/library/media/#/chapterImages/#`), `PlexQuery`, `PlexBrowseAPI`, the models, 15 fixtures
  (`MMTVLTests/PlexKit/Fixtures/plex-*.json`). Beyond the list: `allLeaves`, `PlexItemPage`,
  `PlexHub.Family`, Encodable models (for B7), `PlexDecision`'s model and decoder (the request is
  B9's). No `includeOnDeck` (A2). `/extras`, `/related` and post-play are built from the spec,
  not run. **QA minor, a rule for B8:** the models keep the server's raw image strings
  (`PlexItem.thumb`, `PlexImageRef.url`, `PlexRole.thumb`) beside the allow-listed accessors: the
  art request builder takes only `*Path` accessors / `PlexKeys.imagePath`, with a test.
- **2026-12-10, B1: QA PASS, security review.** QA's own sweep of all 931 unpacked files and the
  tarballs found no path or identity of this Mac; `check.sh` held against seven planted faults but
  missed a string appended after the arm64 slice of a fat wrapper (minor), and the README /
  BUILD-INFO don't say "modified" per patched component (minor). Security: **medium**, `check.sh`'s
  tarball section could never report a match (`grep -q` + `pipefail`; the current tarballs are
  clean by the reviewer's own grep); **medium**, the repo would commit with the global, personal
  email (the orchestrator sets the noreply address before the first commit and reads it back);
  **medium (trust, pending approval 9)**, 20 of 29 frameworks are MPVKit CI's binaries, pinned by
  checksum, not rebuilt. Lows sent for fixing: mpv's config dir and FFmpeg's data dir pointed
  into the build folder (unreachable with `config=no`: **the Plex player, E1, must keep
  `config=no`**), an unpinned Homebrew Python for glslang, `uv` without `--no-build`, `--resume`
  not tied to its inputs, no email / LAN pattern in `check.sh`, dangling symlinks in the gnutls
  tarball. Noted: GMP 6.2.1 has CVE-2021-43618 (reachability unverified); **B2's gitleaks pass
  will flag about 30 upstream strings in the zips** (GnuTLS's self-test keys, nettle headers):
  allow those exact files only; tag protection / immutable releases on the new repo is a repo
  setting for the user. Fix round running (it rebuilds twice).
- **2026-12-10, B6 (built in the worktree `m18-b6`; QA PASS; security fix round running).** v2 JSON
  throughout (pending approval 10); `PlexCredentials` = `userID`, `userToken`, `serverToken`
  (pending approval 11); `PlexHomeError` adds `.failed(status:)`, `.badAnswer`, `.network`;
  `retryAfter` is always nil (`PlexResponse` has no headers). Security review: two mediums in the
  step (a switch's answer wasn't tied to the requested user; an unexpected 200 read as an empty
  Home, which with L10's one-user rule would open Plex as the admin), both being fixed, and two
  for C3 (written into C3). Not taken: refusing a server marked `owned` for a non-admin
  (**unverified** whether plex.tv marks it so for a managed Home user; it is logged instead:
  read the first real run's log at C5). **Unverified:** 403 / 404 on the user list as "no Home";
  a 401 without a PIN for a protected user as `.wrongPIN`; whether the v2 switch answer carries
  `uuid` / `id`.
- **2026-12-10, the run:** the Agent tool's `isolation: "worktree"` cuts its worktree from `master`,
  not from the session's branch: B6's first agent found no `PlexKit` and stopped, unchanged. B6
  runs in a worktree made by hand from `d64509f` instead.
- **2026-12-10, B1 (fix round) and B2:** every QA and security finding of B1 was fixed (`check.sh`
  could not report a hit in a tarball or past a fat wrapper's slice; "modified" wording and
  libudfread; the prebuilt-trust statement; config and data folders under `/nonexistent`; pinned
  Python and git; wheels only; `--resume` tied to an inputs stamp; email and LAN checks; a
  self-test that plants each and expects FAIL), then two clean runs (only Libavcodec differs) and
  a second QA pass. Committed with the noreply address (`b075442`), gitleaks clean on the commit.
  gitleaks over the zips' files and the tarballs' files under neutral names: hits only in upstream
  test material (GnuTLS and Nettle self-test keys, mpv's AES test vectors, MPVKit's demo stream
  URL, identifier names). **The tarball scan finished after the release agent had started**; it
  found nothing of ours. B2: repo and release created by the release agent and read back (40
  assets, 39 sums OK, 29 zips equal to `Package.swift`'s checksums at the tag). No repo setting
  was changed: **tag protection for `v*` is the user's to add.** `build.sh` has no lock against a
  second copy running (they share one work folder): noted, not fixed.
- **2026-12-10, B7:** QA passed. The 50 ms bound for 5,000 items is met on a quiet machine in a
  Debug build (~37 ms), so the test measures again for up to 30 s (accepted); `PlexFields`'s
  readers check the key is present first (B5's file, behaviour unchanged). Security review: two
  mediums, in the fix round: no total-bytes or page cap while paging, and a 403 / 404 on hubs or
  sections kept the cached copy (and a revoked show's cached seasons and episodes stayed).
  **Open question for C3 / E6 (not decided here):** which user's Continue Watching the home
  screen's Plex shelf shows before anyone has picked a user; L13 says the last user picked, which
  shows an adult's items to a child at the TV. **Unverified:** whether the server honours
  `sort=addedAt:desc` on a `type=4` listing (the probe; a wrong answer only delays a refresh to
  6 h): run Plex Check with that query and a container size of 1.
- **2026-12-10, B3 / B1 / B2:** B3's build failed on the published package: `ld: 9 duplicate symbols`,
  all in `Libdovi`. B1's `strip -S` cut the `.llvm.<hash>` suffixes off 1,524 Rust symbol names in
  MPVKit's prebuilt Libdovi; B1's render test never pulled those members, and neither QA pass nor
  the security review linked every member. **`v0.43.0-dev.1` is published and doesn't link.** Fix
  (local, not published): an archive whose linker-visible names `strip -S` would change ships
  unstripped (only Libdovi; it is byte-identical to MPVKit's arm64 slice), `check.sh` section 7
  fails on a symbol defined in two members, `test/link-test.sh` force-loads every member of all 29
  archives over three links (it fails on dev.1), tag strings say dev.2. QA round 3 passed and found
  the new check missed same-named members (round 4). Publishing dev.2 was not covered by decision
  13 (dev.1 only): pending approvals 12 and 13. The rest of B3 is built (see its row).
- **2026-12-10, B7 (fix round) and B8:** B7's security mediums and lows fixed (byte and page caps,
  text capped at decode, refusals evict and cascade, a 401 latches the library, `credentials:` in
  place of a user id and a token); QA round 2 passed. B8: QA passed; the security review's medium
  (an image path limited shape, not origin: user A's item could be asked for with user B's token)
  fixed by scoping `PlexImagePath` to the (server, user) it was decoded for, with a token only
  PlexKit can make; stores answer `.wrongScope` without a request. `PlexCacheStore`'s save
  functions became `@_spi(Testing)`. For C / F: invalidate every art store at sign-out or a user
  switch, rebuild views on a switch (`==` ignores provenance), retire `PlexAPI.imageURL` when the
  shelf moves to the art store. **Unverified:** whether the transcoder honours `format=jpg` for a
  clear logo with transparency (a PNG is dropped): check on the real server in C / D.
  `TeamMatcherTests/aHugeGameEntryNameIsCheap()` (a 5 ms bound, outside M18) failed once under
  machine load and passed twice after.
- **2026-12-10, B1 (rounds 4 and 5):** round 4 fixed the duplicate check for same-named members;
  its QA verified that only Libdovi is unstripped and asked for a guard, since a mid-round build
  had left ten archives unstripped unnoticed. Round 5 (no rebuild; release files byte-identical,
  `Package.swift` `d6cfe8ce…`): `check.sh` section 8 "stripped as declared" (BUILD-INFO's list;
  no debug info, `strip -S` removes nothing from the others; a listed archive must be one that
  stripping would damage and must hold no work-folder path), three self-test plants, and section
  2's CI-path allow-list narrowed from 7 frameworks to the 5 with hits. The orchestrator re-ran
  the hashes, `check.sh` (sections 0–8 OK) and the self-test, and committed `2bf2d25` locally
  (noreply address, gitleaks clean). **Not pushed, tagged or published** (pending approval 12).
- **2026-12-10, B9:** QA passed with one major (`selectStreams` sent `allParts=1`; A2 and Plex
  Check verified the form without it: removed). Security review: **high**, the playlist origin
  check searched for `URI=` instead of parsing attributes, so a decoy (`KEYFORMAT="URI=",URI="…"`)
  hid an off-server URI (fixed: a parser that reads lines and attribute lists as FFmpeg's
  `ff_parse_key_value` does; leading whitespace, lines over 4,000 bytes, a stray BOM and anything
  unreadable are refused; QA's 43 hostile playlists held); **high (design, open until E1)**, mpv
  fetches every playlist again itself, so PlexKit's check can't bind what mpv loads: E1 must
  route transcodes through a loopback relay that holds the token and runs
  `PlexTranscode.checkedPlaylist` on every fetch (pending approval 17); mediums fixed (a trap on
  `duration: Int.max` in `skipWindows` and `minutesLeft`; sidecar bodies are sniffed per format,
  an HLS body is refused, UTF-16 becomes UTF-8). Also: termination text strips Cf / Zl / Zp;
  `PlexPlaybackAPI.playerToken` refuses a token outside `[A-Za-z0-9_~.-]{1,256}`; an external
  image subtitle is reported as `unavailableSubtitle`. Extra file `PlexPlaybackClient.swift` (the
  actor, sidecar check and files). For E2: after a 401 no stop can be sent (the server's
  transcode runs to its idle timeout); stop a start in flight by cancelling its task; the
  timeline policy holds a change inside its 1 s gap until the next ask, so the reporter asks
  again within a second; when `start.m3u8` is itself a media playlist, loading it again starts
  the session twice (check). **Unverified (no live request was made):** the decision request
  from the new code path, `start.m3u8` / stop parameters and `offset` in seconds, the 720p
  limits, the termination answer's form, scrobble as PUT, the sidecar URL, preview thumbnails,
  that real part keys match `/library/parts/{id}[/{digits}]/{name}`, `ff-index` = stream index:
  all at E1 / E2's first real play.
- **2026-12-10, section B's final QA and security review (`accde52...bf6620d`):** QA PASS (Debug,
  Staging, Release build; 2551 tests three times; the three script tests; `gitleaks dir` clean).
  `gitleaks git` over the range reports one hit: a made-up test token in B4's commit `d64509f`
  (`MMTVLTests/PlexKit/PlexAPITests.swift:206`), renamed in B7; the files are clean, **the F5
  pre-push scan will flag it** (a squash-merge leaves it out of `master`). Security review: no
  critical or high; **one medium for C3**: a scope's user id isn't bound to its tokens. L12 keeps
  `currentUserID` in `plex.json` and the tokens in the Keychain; `DevSync` copies `plex.json` but
  not those accounts, so Dev could start with one user's id over another's tokens (the admin's
  cached rows and posters shown to a kids profile); a crash between the two writes does the same
  (pending approval 18). A hardening commit followed (below). Minors left open: static builders
  take `token: String` while the stateful types take `PlexCredentials`; `PlexCredentials`,
  `PlexCacheScope` and `PlexHomeUser` have public inits and `PlexCacheStore`'s reads are public;
  non-text fields (`thumb`, `key`, `guid`) have no per-field cap; the admin's art warming fills
  the server's photo-transcoder cache, widening Q44's limit (say so in D64's text at F4).
- **2026-12-10, the hardening commit (`ca17eea`):** from the range review and the final QA.
  `PlexHome.switchTo` takes the user's id and flags from the last `users()` list PlexKit decoded
  (by uuid; a caller value that disagrees, or a user absent after one refetch, is
  `.userNotListed`, nothing sent); the live session keeps no cookies or credentials;
  `PlexArtRequest.request` answers nil outside the key's scope; a `PlexArtWindow` drops every
  bitmap once its store is invalidated; `PlexHome`, `PlexLibrary`, `PlexPlaybackClient` and
  `PlexArtStore` show no token in a mirror or dump; a Home user's title is capped and cleaned;
  `isServersOrigin` refuses a `%` in the host; `PlexKitBoundaryTests` fails if any file under
  `MMTVL/` contains `@_spi(` (QA planted one: it failed); `PlexSnapshot.isFresh` removed. QA
  PASS (2567 tests three times; four mutations each caught). Minor left: the cookie test doesn't
  assert the accept policy.
- **2026-12-10, the user's answers:** "approve all" for pending approvals 5–18. dev.2 was then
  published by the release agent (push of `master`, tag `v0.43.0-dev.2` at `2bf2d25`, 40 assets,
  prerelease) and read back by the orchestrator (all 40 assets downloaded, 39 checksums OK,
  `Package.swift` at the tag is the local one); only Libdovi's and Libavcodec's zips differ from
  dev.1's, and their contents were scanned under neutral names first. dev.1's notes now open with
  a "superseded, doesn't link" line; its tag and assets are untouched.
- **2026-12-10, B3:** re-pinned to `0.43.0-dev.2` (`Package.resolved` revision `2bf2d257…`), built
  from a clean `build/`. QA PASS: resolve, then Debug, Staging and Release with
  `-disableAutomaticPackageResolution`; 2391 tests three times in its worktree; arm64 only; no
  GPL-only symbols; the notices match the package's `BUILD-INFO.md` and every named tarball is a
  release asset. Merged into `m18-plex` (`git apply --3way`, clean), rebuilt there (2570 tests),
  `ed4c120`. Security review: no critical or high. **Medium, for F5 (pending approval 19):** the
  app is now arm64 only, the repo is public, macOS 26 still runs on Intel, and the Sparkle feed
  carries no hardware requirement: an Intel Mac with automatic updates would install 1.5.0 and
  not launch. Lows: `mmtvl-mpv` has no tag rule and its releases are editable (the pins hold: a
  replaced asset fails its checksum, `release.sh` refuses a changed `Package.resolved`; turning
  on immutable releases and a `v*` tag rule is the user's); Live TV now decodes with unreleased
  mpv and libplacebo code (D66 accepts it: track FFmpeg 9.1.x and mpv fixes and rebuild); the
  prebuilt LGPL libraries' sources can't be proven to match (as with MPVKit 1.0.0); OpenSSL is
  linked but unused. **Not verified (the user's check):** Live TV playing on the new core; QA
  launched the app but couldn't press keys. **Unverified:** that SwiftPM refuses a moved tag
  against a recorded revision; BUILD-INFO says uavs3d 1.0 where `ThirdPartyLicenses.swift` says
  1.2 (inferred): settle at F4. More for E1, added to requirements 14–20: set `tls-verify=yes`
  explicitly and read it back, with a test that a self-signed or mismatched certificate fails;
  `protocol_whitelist=https,tls,tcp,crypto` on `demuxer-lavf-o` and `stream-lavf-o`; reuse
  `MPVOptions.scriptsOff` and the config-off options with the read-back test; confirm `gpu-next`
  writes no shader or ICC cache outside MMTVL's folders; decide `embeddedfonts`.
- **2026-12-10, the user's answers after phase B:** (1) the home shelf always shows the account's
  primary user's Continue Watching, never the last user picked; restricted titles and art
  showing there are accepted (L13 rewritten; the open question from B7 is closed). (2) On
  `dwolcot1/mmtvl-mpv`, at the user's request: immutable releases turned on and a tag ruleset
  "Protect v* tags" (`refs/tags/v*`: no deletion, no update, no non-fast-forward; no bypass),
  both read back. Releases published before the setting (dev.1, dev.2) are **unverified** as
  immutable: `gh api repos/dwolcot1/mmtvl-mpv/releases/tags/v0.43.0-dev.2 -q .immutable`. (3)
  The user's B3 check: Live TV plays on the new core but **channels start and change more slowly
  than production** (this Mac, Debug: 210–1456 ms and one 5260 ms after three 404s, frame drops
  on a 59.94 fps channel; production's last day: 233–768 ms). Not like for like; `qa-deep` is
  measuring both cores on this Mac. **B3 is reopened until that is settled.** Worktree and
  branch `m18-b3` removed (its work is `ed4c120`).
- **2026-12-10, B3's slow starts (`qa-deep`): not reproduced in the core.** A harness linked once
  against MPVKit 1.0.0 (mpv 0.41, FFmpeg 8.1.2) and once against dev.2, with Live TV's exact
  options, the render API (`gpu`), a 120 Hz override and a local live HLS stream: cold load
  median 72 ms old / 70 ms new; zap 285 / 101; with 150 ms per request, load 534 / 390 and zap
  752 / 401 (the old core fetched the master playlist twice: mpv's `no_stream` hack became
  `nested_network`). The 5260 ms start and its 404s reproduce on both cores from a playlist 20
  segments stale (the Relay log shows the CDN answering 404); "Immediate exit requested" is in
  both FFmpegs (a cancelled request at a zap). The 1.2–1.5 s starts coincided with 515–554 ms
  stream resolves, and the frame drops with guide activity (2 minutes of full-screen play had
  none). **Inferred, not seen:** that those came from network and main-thread load on the dev
  Mac. **Not verified:** a real display, Release, the mini. So the check moves to C5: zap the
  same 10 channels in Dev and in production on the mini and compare "Playing after" medians and
  the Stats lines' drops. Worth adding before then (small, not done): a notice-level Relay line
  with each upstream fetch's time and status (hosts only), so a slow start can be attributed.
  Noted: FFmpeg 9.1 logs "Disabling http_persistent due to custom io_open" on every load (no
  cost behind the relay, which closes each connection anyway).
- **2026-12-10, C1 (done, `7ae724d` on `m18-plex`).** QA PASS (2647 tests, the one known failure;
  Debug, Staging and an unsigned Release build; the Release binary has no demo strings; the demo
  run logged "Plex: opened (demo)" and "Plex: closed"). Every seam of findings B is covered.
  Added beyond the step: `ShelfCard.plexRatingKey` (`Launcher/TopShelf.swift`), `router.plexClientOverride`
  (`-plexDemo` forces `native` for the run, never saved), `AppRouter.isPlayingVideo`. Decided by
  the code, for the user to see: native opens even when Plex HTPC isn't installed; Back at the
  root lands on the start tile; a held Back never leaves; phone text from any page opens Search;
  "Open Plex With" shows in production Settings with "Still being built" (L19: default `htpc`).
  QA minors, not fixed: `.plex` uses `Theme.backgroundGradient` as its screen background (set
  from the tokens in C3 / D2); `RowsFocus.setRowCounts` forgets an emptied row's column;
  `GridFocus.focus(index:)` accepts any index where `MenuModel`'s accepts only shown rows (make D
  consistent); the byte-identical `launch-items.json` test is weak (the router never writes the
  file; the real proof is that `LaunchItem` is unchanged). **A shelf card on a PIN-protected Plex
  tile** opens the client's home after the PIN, not the item (pending approval 23). **Back at the
  client's root:** the code follows L20 and the step (a fresh Back leaves), but decision 8 (A4)
  says Back never leaves the client, only Home does: **D1 must follow decision 8** and change
  `PlexModel.handle(.back)` and its tests (pending approval 24).
- **2026-12-10, C2 (done, `15214c6` on `m18-plex`; built in the worktree `m18-c2`, merged back
  after C1: 2674 tests, the one known failure; Staging builds).** QA PASS: all 680 per-mode and
  68 one-value token values equal the design reference. 122 Swift tokens of 133 pen variables:
  the reference's rules leave out 10 (annotation, sample, hero-logo, the five glass-step
  pictures) and the implementer also left out `plexGlassRim` (pending approval 22). Extra files
  `PlexTokenValues.swift` (generated from the reference) and `PlexColor.swift`. **24 contrast
  exceptions** (approved pen values under the step's floor, kept as drawn, each pinned in
  `PlexTokensTests.knownContrastExceptions` with its measured ratio; pending approval 20).
  Choices the plan didn't state (pending approval 21). Left for C3: nothing sets `\.plexTokens`
  on the root view or the toast window yet and no `PlexUserPrefsStore` is created. For D10: in
  the Light themes the bright swatches (lime 1.38:1, mint 1.39:1, teal 1.95:1) are far under 3:1
  as rings and fills. QA minors, not fixed: text on `plexButtonFill`, `plexTabBarFill` and
  `plexTextOnArt` isn't in the contrast test; `PlexUserPrefs.theme` set directly isn't validated
  (`make` falls back). One run in the worktree also failed
  `ReceiverTCPTransportTests/probeOverLoopbackAnswers()` (passed alone and on rerun, and in the
  merged run; two suites were running at once).
- **2026-12-11, C3 (done, `cc7614d` on `m18-plex`).** Built in three parts: an implementer
  (models, the real `PlexSession`, `PlexStoredUser` in the one Keychain account
  `plex-current-user`, `PlexPINLockouts` in `plex-pin-lockouts.json`, `PlexAvatarLoader`, the
  wiring of `\.plexTokens` and `PlexUserPrefsStore` C2 left), a designer (both styles' picker
  and PIN views from the A7 frames, one shared layout in `Plex/Users/PlexWhoView.swift` with a
  per-style look), then the security review's fix round. QA PASS: 2749 tests, the one known
  failure; Debug and Staging build; `test_variant.sh` 143, `test_release_checks.sh` 72; the demo
  logged a wrong PIN refused, "0000" entering as user 2, the kids user entering without a PIN,
  and a reopen inside the grace without the picker; no real Keychain item or Plex lockout file
  was touched by the demo. **The step's file list says "`PlexAccount.swift` (Continue Watching
  with the session's token)": not done, on purpose (L13 as rewritten: the shelf stays the
  primary user's).**
  - **Security review (one pass, no critical or high).** Medium 1, fixed: a 403 / 404 on the
    Home's user list (`PlexHome` reads them as `.notInHome`) entered as the admin with no picker;
    now that path also needs plex.tv's `/api/v2/user` to say there is no Home (`home == false`,
    or `homeSize` 0…1 when `home` is absent), else "Can't load who's watching." and no session.
    **`home` / `homeSize` are unverified field names** (secondary sources): check with a
    signed-in `GET /api/v2/user` at C5 (pending approval 25). Medium 2, fixed: MMTVL's launcher
    PIN, now the boundary for leaving a kids account, could be guessed at 5 per 60 s on any
    launcher PIN screen; there is now **one launcher-PIN lockout for every PIN screen and the
    backstop** (`MMTVL/PIN/LauncherPINLockout.swift`, `pin-lockout.json`, 0600: 5 wrong → 60 s,
    doubling per further run of 5, at most 24 h, kept across a relaunch; cleared by a right
    PIN, by turning the PIN off, and at launch when no PIN item exists) (pending approval 26).
    Lows fixed: a wrong-PIN or rate-limit answer arriving after Home still counts; a launcher
    PIN that can't be read refuses the backstop; lockout files are created 0600
    (`JSONConfigFile.ownerOnly`); save errors log a domain and code only. Lows recorded, not
    changed: Plex left open through the screen saver or a wake stays on its user (pending
    approval 28); a child can lock a protected adult's profile here for up to 24 h and nothing
    at the TV clears it; a restricted user switches to another restricted user without a PIN
    (L11 as written); tokens stay in memory after `end()` until the next open; the power
    menu's PIN screen replaces `.plex` without `close()` (fails closed); `PINStore.load()` for
    the router's own PIN screens still reads a Keychain error as "no PIN" (older than M18).
  - **Requirements 1–13:** 1–9, 12, 13 hold. **10 partly** (teardown invalidates the art store,
    closes windows, stops the warmer, drops the library; library stream tasks stop only when the
    views keyed on `generation` stop reading) and **11 partly** (`PlexSession.sawUnauthorized`
    has no reader; a 401 reaches the controller only through `report(_:)`): **both carried to
    phase D's screens** (each D model reports its `PlexLibraryError`s and art 401s).
  - **Decided by the code** (pending approval 27 unless listed elsewhere): avatars only from
    `plex.tv` and names under it (a redirect or Gravatar shows initials); a one-user Home skips
    the picker only when that user is the admin; a no-Home account enters with the account's
    tokens and an empty title; the picker's first focus is the stored user, else the hint, else
    the admin (a shelf card: the admin); titles are capped at 24 characters; a 401 ends the
    session and shows the picker; the page stack comes back inside the grace; a clock that
    moved backwards refuses the resume; phone text is ignored while the picker or PIN shows;
    lock lengths 60 s × 2^runs up to 24 h for Plex PINs too. A launcher PIN changed by hand in
    the Keychain (not deleted, not through MMTVL) doesn't clear the lockout. Dev keeps its own
    lockout files (not in DevSync's list); `plex.json`'s `currentUserID` hint does sync.
  - **The views against the frames** (the designer rendered every state offscreen and compared;
    nobody has seen them on a screen): the messages are the model's sentences, not the pen's
    ("Wrong PIN" without the tries left; "Locked for 48 s", not "0:48"; no "Other profiles
    still work"); initials are two letters; the pen's artwork-colour layer isn't drawn behind
    the picker; SF Symbols stand in for the pen's icons; 16 sizes with no pen variable are
    named constants in `PlexWhoMetrics` (avatar 220, dial 300, …); from 7 users the row slides
    to keep the focused user centred (no frame shows it); Native's keypad glass is unchecked
    (pending approval 29).
  - **QA minors, not fixed:** production (`htpc`) now seeds `pin-lockout.json`,
    `plex-pin-lockouts.json` and `plex-users.json` at launch (empty defaults; no plex.tv call
    until Plex opens) (pending approval 30); `theViewsUseTokensOnly` doesn't catch `Color.white`,
    `.font(.title)` or `NSColor` (none found by hand; widen it with D2's views); the pick's
    generation isn't pinned apart from task cancellation; the toast window's Plex tokens don't
    follow a Reduce Transparency change made while running; the stored item's tokens have no
    reader (approval 18 keeps them; they could go once D/E are built).
- **2026-12-11, C4 (done, `9ee2a74` on `m18-plex`).** QA PASS (2778 tests, none failing; Debug,
  Staging and an unsigned Release build with no Lab string in it; two demo runs wrote records
  of numbers only), then a fix round (2784 tests), checked by the range's final QA.
  `Plex/Shared/GridFocus.swift` now holds what D5 uses unchanged: `GridScrollMode`
  (`.springPerRow`, `.constantSpeed(rowsPerSecond:)`, `.constantSpeedNoZoom(…)`; speeds 4 / 6 /
  9; **`standard = .springPerRow` is the default C5 sets**) and `GridScroller`. The Lab
  (`Plex/Lab/`, Debug and Dev only) gets its library and art only from the current session,
  after Who's watching. **Starting it on the mini:** Settings → System → Testing → Plex Grid
  Lab, then pick a user. **Buttons:** Menu cycles 7 entries (mode 1; mode 2 at 4, 6, 9 rows/s;
  mode 3 at 4, 6, 9); Play/Pause margin 1 → 2 → 4; Select the scripted run (30 s of Down, then
  30 s of Channel Down); Back stops a run or leaves; Home leaves. **Records:**
  `~/Library/Application Support/MMTVL Dev/plex-grid-lab.jsonl` on the mini, **two lines per
  run, one per held key** (the plan said one), 18 numeric / enum fields, 0600, never synced.
  Poster size is the user's Appearance value (default Medium, 7 columns); the Lab has no key
  for it. `-plexGridLabSeconds <n>` shortens the holds (Debug / Dev).
  - **The held key (pending approval 31).** Screens get no key-up, so a release is inferred:
    no repeat for 2.5 × the longer of the hold's last two repeat intervals (at least 0.2 s, at
    most 1.25 s; 0.75 s after a single repeat). QA found the first rule (a fixed 0.2 s)
    stuttered for devices repeating slower than that (a keyboard on a slow repeat setting); the
    remote and controllers repeat every 0.12 s. The cost: the ease-out starts late — at the
    remote's rate by 0.18–0.3 s (1.2 / 1.8 / 2.7 rows at 4 / 6 / 9 rows/s), and **a hold
    released just after its first repeat glides 0.75 s** (3 / 4.5 / 6.75 rows). A fresh press
    in modes 2 and 3 moves one row with the spring; gliding starts at the first repeat. A held
    Channel key glides a page per step (8 / 12 / 18 rows/s at Medium). To judge at C5.
  - Fixed in the round: a Lab request left armed after Back at the picker; the Lab not closing
    when the session ends under it; the run state; the demo's art folder under `$TMPDIR` (new:
    `PlexDemoServer.storage`) is now removed at each demo launch.
  - This Mac's numbers (windowed Debug, demo art, 120 Hz) are a smoke test, not the
    measurement: p50 8.33 ms, p99 about 17 ms, 0 blank cells.
- **2026-12-11, phase C's final QA and security review (`7893a0c...9ee2a74`).** QA PASS, no
  majors (numbers in the Status table); it confirmed C4's fix round. **What a production user
  would notice from this range** (with `plexClient` = `htpc`): the launcher-PIN lockout
  persists and escalates; Settings → Plex has an "Open Plex With" row ("Still being built");
  Plex Sign Out also removes the client's cache folder and the `plex-current-user` item;
  `settings.json` gains `"plexClient": "htpc"` at its next save; two read-only Keychain reads
  at launch (`launcher-pin`, `plex-current-user`); the three seeded files. **A Dev-sync trap
  for F4 / F5:** once a production build with this code saves `settings.json` it writes
  `"plexClient": "htpc"`, and the sync copies that into Dev, so Dev would open Plex HTPC (L19
  assumed production never writes the key). Not a problem while the mini's production is
  1.4.1; to decide before 1.5.0 (e.g. the sync leaves `plexClient` out, as it does
  `castDeviceID`). QA minors, not fixed: each Lab open arms a new session observation (weak,
  bounded, ends at the next session change); a repeat arriving during an ease-out snaps up to
  one row; `PlexRootView`'s placeholder pages use `Theme.` colours on a Plex-token background
  (may be hard to read in a Light theme; replaced in D2); `plex-users.json` is 0644.
  **Security review: nothing critical, high or medium;** both earlier mediums hold as fixed;
  requirements 1–9, 12, 13 hold, 10 and 11 partly (phase D). Lows, not fixed (for D / F):
  L1 `JSONConfigFile.writeOwnerOnly` renames without an fsync (a power cut seconds after the
  5th wrong PIN could clear the lock); L2 hostile values in a lockout file crash or lock for
  good (`Int.max` counts, a `lockedUntil` of 1e300): clamp at decode; L3 production 1.4.x
  still has the old in-memory lockout for the same launcher PIN the sync copies to Dev, so the
  PIN could be guessed in production and used at Dev's backstop until F5 ships the new lockout;
  L4 = pending approval 25's unverified fields (also: if `home` is absent and `homeSize` counts
  only managed users, a Home of admin + 1 kid would read as no Home); L5 Dev's forgotten-PIN
  escape differs (service `dev.mmtvl.launcher.dev`; the sync copies production's PIN back):
  with Dev quit, delete `~/Library/Application Support/MMTVL Dev/pin-lockout.json`, for
  `CLAUDE.md` at F4; L6 a Dev deploy with `--no-sync` has no launcher PIN, so Settings is open
  and the backstop is off; L7 inside the grace a shelf card opens on the resumed user without
  L13's item check (D: check whenever the session's user isn't the primary); L8 the Lab
  doesn't report library or art 401s (requirement 11); L9 `PlexUserPrefsStore.set` logs
  `localizedDescription`.
- **2026-12-11, C5 prepared.** `master` merged into `m18-plex` (`c7f1f21`, then once more for
  this note); the build number is 55 on the branch, `master` and `origin/master`; the tree is
  clean. gitleaks: the files as they are (`MMTVL`, `MMTVLTests`, `docs`, `scripts`, `Packages`)
  are clean; the branch's history (`origin/master..m18-plex`, 19 commits) has **one finding,
  a false positive**: rule `plex-token` on `MMTVLTests/PlexKit/PlexAPITests.swift:206` in B4's
  commit `d64509f`, a made-up fixture value for a resource's access token in
  `tokensNeverReachADescription()` (the line has since changed, so the directory scan doesn't
  see it). This note first quoted that value and so tripped the same rule itself in plan
  commit `2cf2ef6` on `master`: a second false positive, in the range of `master`'s next push. Nothing is pushed in this
  run; **F5's push will meet it**: allow-list that commit's finding in `scripts/gitleaks.toml`
  (by fingerprint) then, after the user has looked at it.
- **2026-12-11, C5: the first `release.sh --dev` run failed at notarization; build 56 is
  spent.** The user's run at 00:43 bumped 55 → 56, archived and exported, then
  `notarytool` answered "No Keychain password item found for profile: mmtvl-notary"
  (`build/release/dev/notary.err`); no zip was made. The second run refused the dirty tree.
  The bump is committed as "Build 56 (Dev)" (`6d3afb8` on `m18-plex`, cherry-picked to
  `master` as `d20c178`, `master` merged back). **Before the next run:** `master` must be
  pushed (the script needs the branch's number to equal `origin/master`'s: 56), and the
  notary profile must be visible in the shell that runs it (check:
  `xcrun notarytool history --keychain-profile mmtvl-notary`; if it is gone:
  `xcrun notarytool store-credentials mmtvl-notary --apple-id <Apple ID> --team-id H846CY8RB4`).
  The next build is 57.
- **2026-12-11, C5: Dev build 57 is on the mini.** After `master` was pushed with "Build 56
  (Dev)" (`605507a`, the user's yes; the one known gitleaks false positive in `2cf2ef6`), the
  user's second run made `build/release/MMTVL-Dev-1.4.1-build57.zip` (SHA-256 `20e52495…48f56`;
  notarization Accepted; read back: stapled, Gatekeeper "Notarized Developer ID", bundle id
  `dev.mmtvl.launcher.dev`, build 57, branch `m18-plex`, commit `dfc0c60`). "Build 57 (Dev)"
  is committed on the branch and on `master` (**local: push `master` before the next build of
  either kind**). `scripts/deploy-mm.sh --dev` (release agent, decision 18) exited 0: Dev 57
  installed and running, production 52 untouched and stopped, the sync `ok: true` from
  production 1.4.1 build 52 (11 files, 6 Keychain accounts copied, the launcher PIN among
  them; nothing failed), Dev logged "Connected to Plex server" with no error. **Not
  verified:** anything on the TV; Dev's Accessibility, Local Network and folder grants.
- **2026-12-11, TV sitting 1 (Dev build 57), the user's answers.**
  - **Live TV works; channel starts are still slower than production.** "Playing after" on the
    mini, last 36 h: production playlist channels n=17, median 472 ms, p90 679, max 768; Dev
    n=23, median 1091 ms, p90 1876, max 8518 (the first playlist channel after an antenna one;
    the user: "very slow"). Antenna: production n=2, 3.7–4.0 s; Dev n=11, median 2082 ms. So
    B3's "not reproduced in the core" doesn't hold on the mini: `qa-deep` is on it.
  - **Captions show by themselves on antenna channels** (5.1, then 2.1); production never
    showed any and MMTVL has no captions feature. `qa-deep` is on it.
  - **Dev's Settings asked for the launcher PIN** (the sync brought it).
  - **Who's watching lists the right names; the kids account opened without a PIN. No
    avatars, only initials** (`qa-deep` is on it). **The user couldn't get back to the picker**
    to try the main account: every return in the log was inside the 60 s grace ("same user
    (within the grace)"), and phase C has no Switch User (it comes with the client's menu in
    phase D). Still to do at a later sitting: the main account's PIN, a wrong PIN, back after
    60 s, the launcher-PIN backstop. **For D:** Switch User must be reachable early.
  - **Grid Lab: mode 2 at 4 rows/s, margin 2 (Medium, 7 columns) felt best; mode 2 at 6 rows/s
    second.** Its records (build 57, 278 items, 59.99 Hz): Down 30 s p50/p95/p99 16.67 ms, 11
    frames over 1.5×, 120 blank-cell samples; Channel Down 30 s the same percentiles, 1 over
    1.5×, 224 blank-cell samples; 12 MB decoded at most, 316 MB resident. By eye the user saw
    empty posters **only in mode 1**, none in modes 2 and 3, so mode 2's counted samples were
    too brief to notice; D still checks the warmer's window against the glide, and mode 1's
    empties are one more reason not to pick it.
  - **Up/Down has a bounce in every mode**, held or single presses; Left/Right looks fine.
    The user's guess: the focused poster's enlargement. **And the focused poster should be
    larger**: now the enlargement is barely noticeable. For D's grid step: animate the focus
    scale and the scroll offset as one motion (or hold the scale during a glide), and raise
    the focus scale; show it again in the Lab before the real grid is built on it.
- **2026-12-11, the user: high refresh rates are a target** (master plan §1). The Grid Lab
  already follows the screen (its display link, a time-based scroller, slow frames judged
  against the refresh interval), and Live TV gives mpv the screen's rate; **nothing has run at
  120/144 Hz** (the mini's TV is 60 Hz). Not needed now. For D: no step may assume 60 Hz,
  and the grid step's dev-Mac check runs the Lab on a 120 Hz screen and reads the same
  record lines (unverified until then).
- **2026-12-11, sitting 1's causes (`qa-deep`), captions and avatars.**
  - **Captions: reproduced in a libmpv harness, new core against old.** mpv makes a CC track
    when the first A53 caption packet leaves the video decoder, flagged default, in 0.41 too.
    New in the pinned master: mpv commit `816eca1fef` ("auto-select default tracks added
    after initial open", refined by `74a125a496`) selects a track that appears after playback
    started when its slot is empty, so the CC track turns itself on. Live TV never set `sid`.
    Every Live TV core is affected (full screen, Multiview, the home preview), antenna and
    very likely playlist channels with caption SEI (same decoder path; not run on HLS).
    **Fix: `sid=no` in `MPVOptions.all`** (mpv's new pass skips a slot set to no), pinned by an
    option test, a real-core read-back and a small caption fixture. Not `sub-visibility=no`
    (the track would still be selected and decoded). **For the Plex player (L25, phase E):**
    `sub-auto=no` doesn't cover this: start the core with `sid=no`, select subtitles only by
    explicit id, set `sid=no` again for None; a late CC track has no `ff-index` (L28).
  - **Avatars: plex.tv answers a user's `thumb` with a 302** to another plex.tv path (seen
    without credentials on a made-up id: 302, then 200 `image/png`, no token needed), and
    PlexKit's transport refuses every redirect, so `PlexAvatarLoader.fetch` got a non-200 for
    all four users (the mini logged four "an avatar didn't load", none "not on plex.tv"). The
    test's fake answered 200 directly. **Fix:** the response carries `Location` on a 3xx and
    the loader follows at most 2 hops, each through the same rule (https, `plex.tv` or
    `*.plex.tv`, port 443, no token or Plex header), with host-and-status-only log lines.
    **Unverified:** where an uploaded picture redirects; if the log shows a host outside
    plex.tv, allowing it is a separate security decision, asked, never widened silently.
- **2026-12-11, both fixed on `m18-plex`** (implementer; `qa` PASS, the full suite twice; the
  security review of the redirect change found nothing at medium or above): captions
  `af8e49e` (`sid=no`, an option test, a real-core read-back, and a 40 KB synthetic caption
  fixture with a control that proves it bites); avatars `1839d8d` (the loader's own 2 hops, a
  percent-encoded host refused, an empty `Location` treated as missing, the hostile
  `Location` cases pinned). Full suite: "Test run with 2797 tests in 230 suites passed".
  Not in a build yet: **the next Dev build** shows both; at the TV: captions stay off
  (antenna and a playlist news channel), avatars show, and the log's "avatar redirected
  to" lines name plex.tv hosts only. The mini is back on production (build 52) since
  `--switch prod` (the user's request); Dev 57 stays installed.
- **2026-12-11, the slow starts (`qa-deep`): reproduced, and it is the captions again.**
  - **(A) Ordinary zaps.** On the mini, production fetches the playlist and one segment
    through the relay, then plays 23–78 ms after the first data; Dev 57 fetches 8–10
    segments one after another first (350–1800 ms after the first data). Chain, each step
    seen in a harness with Live TV's options and a local live HLS stream with captions:
    the new mpv selects the caption track by itself → selecting a track runs a refresh seek
    → FFmpeg 9.1 reports a live playlist as seekable (8.1 marked it unseekable, so mpv 0.41
    never sought) → the seek aborts the read in flight (the log's "Immediate exit
    requested") and restarts at the start of the playlist window, reading forward segment
    by segment. Harness, first load: old core 475–608 ms (2 segments), new core
    2109–2154 ms (10–11 segments), **new core with `sid=no` 307–394 ms (2 segments)**. B3's
    earlier investigation used a stream without captions, which is why it saw nothing.
    **So `af8e49e` is the fix; unverified on the mini** until a Dev build has it: zap the same
    10 channels in Dev and production and compare "Playing after". That the provider's
    video carries captions is inferred from the matching pattern.
  - **Still open in the core (minor, unverified):** any other track selected after demuxing
    began would seek a live playlist the same way; a guard in mmtvl-mpv (no refresh seek on
    an unfinished HLS playlist) would cover it. For the next mmtvl-mpv build, not now.
  - **(B) Antenna → playlist channel, 8.5 s: not the core.** The resolver's HTTP/3
    connection to the provider's redirect host had been idle 64 s (the antenna needs no
    resolve); the next resolves stalled on it ("data_stall", "attempting fallback") for
    about 6.2 s until URLSession fell back to a new TCP connection; the other 2.2 s was
    (A). `StreamResolver`'s session is the same in production, so 1.4.1 can hit it too
    (inferred, not seen). Fix: bound the resolve.
  - **(C) The antenna's error lines aren't a regression**: production logs the same audio
    decode errors and software MPEG-2 decoding, and starts antenna channels slower (3.7–4.0 s
    against Dev's median 2.1 s). The "Invalid frame dimensions" lines were on two loads
    zapped past before they played.
- **2026-12-11, the resolver's stall fixed on `m18-plex`** (`b9479d4`; implementer, `qa` PASS twice,
  the security review found nothing at medium or above): a load waits at most 1.5 s
  (`StreamResolver.loadBound`) for the resolve, then loads the entry through the relay,
  whose own guard judges the redirect; the slow answer is still checked and remembered; a
  stream error also drops a fetch in flight; a cancelled load stops waiting at once.
  `6e930c1` adds the regression test for (A): a real core on a captioned live playlist asks
  for segments 7–9 with `sid=no` and re-reads the window without it. Full suite: "Test run
  with 2809 tests in 230 suites passed" (three runs). **Taken without asking (pending
  approval 33):** this changes production's Live TV path (1.5.0), not only Dev's.
  **Unverified until a Dev build is on the mini:** an antenna channel for over a minute,
  then a playlist channel: the log says "Resolve of <host> is slow: loading unresolved"
  and "Playing after" is under about 2 s. Left as they are (minors): `droppedThrough`
  is never pruned (one number per stream URL), the test `Gate` shares one `AsyncStream`
  among several waiters, a stalled fetch runs on to URLSession's 10 s timeout.
- **2026-12-11, Dev build 58 is on the mini** (from `3124853`: the captions, avatars and
  resolver fixes). `master` was pushed first (`941ab44`, the user's yes; gitleaks clean), the
  user ran `release.sh --dev` (notarization Accepted; read back: stapled, Notarized
  Developer ID, build 58), "Build 58 (Dev)" is on the branch and on `master` (**local: push
  before the next build**), and `deploy-mm.sh --dev` (the user's yes) installed it with the
  sync `ok: true`; Dev 58 runs, production 52 is stopped. **Sitting 2's checks:** captions
  stay off (antenna, a playlist news channel, Multiview, the home preview); the same 10
  playlist channels in Dev and production, "Playing after" compared; antenna for over a
  minute, then a playlist channel (about 2 s, and the "Resolve of … is slow" line);
  avatars show ("avatar redirected to" names plex.tv hosts only); back to Who's watching
  after 60 s for the main account's PIN, a wrong PIN and the launcher-PIN backstop.
- **2026-12-11, TV sitting 2 (Dev build 58), the user's answers and the mini's log.**
  - **Captions: good. Speed: good** (Dev playlist starts n=11, median 411 ms, p90 454, max
    1117; production's 36 h before: median 472). **Antenna → playlist: good** (607 ms; the
    antenna itself about 2.1 s as before). So `sid=no` is verified on the mini. The
    resolver's bound didn't have to act (no "is slow" line): still unverified on a real stall.
  - **Avatars: three of four show.** All four redirect to `assets.plex.tv` (a plex.tv host:
    the rule holds). The fourth fails about 280 ms later with no reason line, so the
    transport threw (the loader's `try?`): most likely the 1 MiB cap on an uploaded picture,
    unverified. Fix: log the reason (too large / no answer), then decide the cap.
  - **PIN: the right PIN enters. A wrong PIN is refused, but it isn't counted:** plex.tv
    answers a wrong PIN with **403** ("Home switch: HTTP 403"), and `PlexHome.switchTo`
    treats only 401 as `.wrongPIN`; 403 became `.notInHome` → "switch failed", no shake, **no
    count toward the lockout** (plex.tv's own rate limit still applies). A security bug in
    C3 (requirement: wrong PINs count): 403 on a switch that carries a PIN, or for a
    protected user, must be `.wrongPIN`. The fake Home in the tests answered 401.
  - Not tried yet: the launcher-PIN backstop; the picker after 60 s was reached.
- **2026-12-11, sitting 2's two fixes on `m18-plex`** (implementer; `qa` PASS; the security
  review found nothing at medium or above). `f84025b`: on a Home switch a 401 or 403 is
  `.wrongPIN` when a PIN was sent or the listed user is protected (shake, clear, counted,
  locked at 5); the tests' fake Home now answers 403. `6076fca`: the avatar cap is 4 MiB
  (PlexKit's own image cap; requirement 7 fixes no size) and a failed avatar logs "too
  large" or "didn't answer" with the host only. Full suite, twice: 2820 tests, 1 issue,
  the known screen-scale case `TileArtTests/plainIconsGetGlyphArtOnTheirBackground()` only
  (this Mac's screen is at 2x again). **Security lows, recorded, not fixed:** (1) a wrong PIN
  answered with a status other than 401/403 (400, 422, a 200) or lost to a network error
  still isn't counted (only 403 has been seen); (2) a 403 that means something else reads
  as a wrong PIN; (3) anyone at the TV can now lock a protected user, the admin included
  (by design; at most 24 h; `plex-pin-lockouts.json` resets it: worth a README line at F);
  (4) the lock is enforced by the PIN screen, not in `switchTo`, so a guess in flight
  still goes out (and is counted); (5) no pixel-size check before the thumbnail decode
  (a decompression bomb would have to come from plex.tv). **For D/F:** (1) and (4) are
  cheap hardenings. `gitleaks dir Packages` flags SQLite's sources in the ignored
  `Packages/PlexKit/.build/` (a local index checkout): scan `Packages/PlexKit/Sources`.
  **At the TV with the next Dev build:** a wrong PIN shakes and the log says "wrong PIN
  (user N of M)"; all four avatars show, or the fourth's reason line appears; the
  launcher-PIN backstop.
- **2026-12-11, C5 closed.** `master` was pushed (`66e6e73`, the user's yes) for a Dev build 59,
  which the user then cancelled before it started ("I don't think this needs manual
  testing… we can move on"): no build number was spent, nothing was deployed, the mini ran
  Dev 58 until `--switch prod` (the user's yes, 16:51): **production 52 runs, Dev 58 is
  installed and stopped.** The macOS screen saver was up at the switch (started by Dev on a
  still screen), so production's launch couldn't come to the front ("every rung failed;
  front app now com.apple.loginwindow"): expected under the saver; the first press ends it,
  and Home brings MMTVL forward if the desktop shows. Not seen on the TV.
- **2026-12-11, D1 (done, `138dd18` on `m18-plex`).** QA PASS (2856 tests twice, only the known
  `TileArtTests` case; Staging builds), three minors. Built: `Plex/Screens/Shell/` (`ShellContent`,
  `PlexNavFocus`, `PlexShellModel` owning the route stack, `PlexStyle/ShellPlexModel` for
  Classic's rail, `NativeStyle/ShellNativeModel` for the sidebar, the tab bar and its profile
  menu), routes `.library(sectionKey:)` and `.appearance`, and decision 8's Back rule in
  `PlexModel` (approval 24): the only Back that still leaves is on the picker or an error shown
  when the client opens. Switch User works in all three forms; its picker's Back returns to the
  client as the same user. A new user gets a new shell (requirement 10); a 401 on the sections
  or a count ends the session (11). **Beyond the step:** PlexKit gained
  `PlexLibrary.sectionSize(section:type:)` (a one-item page per section, uncached; key and count
  logged only), since nothing could tell an empty section without its whole listing; the stack
  moved from `PlexModel` into the shell; `PlexRootView` lists the navigation's entries as
  placeholders until D2; launch arguments `-plexDemoStyle plex|native` and
  `-plexDemoNavigation side|top` (Debug and Dev, `-plexDemo` only). **Minors, open:** Left at
  the Search keyboard's left edge doesn't open the rail or sidebar (for D9); an unused tuple
  element in `PlexModelTests.makeEntered`; `sectionSize` returns `totalSize` unclamped (only
  compared with 0). **Not verified:** the demo launch's log lines (QA's `log show` found none
  from the demo run). `MPVCaptionsTests/withoutSidNoALiveStreamWithCaptionsSeeksBackToTheWindowStart`
  failed once under load in the implementer's first full run and passed in every other run
  (three alone, three full): watch it.
- **2026-12-11, D2 (done, `351996e` on `m18-plex`).** QA PASS (2857 tests, only the known
  case; Staging builds; nine Demo command lists ran to "demo: done"), two minors. Built:
  `Shell/PlexStyle/ShellPlexView.swift` (the rail, 120 collapsed, 420 expanded over
  `plexNavDim`), `Shell/NativeStyle/ShellNativeView.swift` (glass sidebar, capsule tab bar, the
  profile menu), `Shell/ShellViewParts.swift`; the profile menu takes the mouse (a model
  addition, tested). **The frames confirm D1's rail order** (pending approval 34: nothing to
  change; the avatar is the Switch User entry, last). Compared by rendering `PlexRootView`
  off screen against the 12 Pencil renders (no screen capture is possible from an agent's
  shell; glass blur can't be rendered that way). **Differences left in:** SF Symbols for the
  frames' Lucide icons (no "baby" icon on a kids library); two-letter initials (the picker's
  rule; frames show one); Native Side's focused profile row is 8 pt taller than drawn; Native
  Top shows the frames' 220-high scrim on every root but Home, not `plexNavDim`; slide-ins use
  `plexFocusDuration` (no token of their own); `plexSidebarItemHeight` (72) also sizes Classic's
  rail entries and the menu rows. **Sizes with no token** are collected in `PlexShellMetrics` /
  `PlexShellShadow` (icon boxes 36 / 32 / 28 / 30, avatars 60 and 72, the Switch User entry 84,
  the menu 440 wide and 26 below the bar, the scrim 220, the shadows): pen variables for them
  would be a designer pass (pending approval 37). **QA's minors, given to D3:** hover on the
  shell isn't gated while the Switch User picker shows; the Top scrim's condition is in the
  view. Also for D3: the demo's kids user gets one library, so `Jfo5H` / `XNMa7` open in Demo.
  **Demo command lists** (after `-windowed YES -plexDemo YES`; each begins `select,select`):
  Classic (`-plexDemoStyle plex`): `QHEFF` `…,back,down,select`; `bWsMX` `…,back,down,select,back`;
  `xcXWC` `…,back`; `h4lyWF` `…,back,down,select,back,down,down,down`. Native Side
  (`-plexDemoStyle native -plexDemoNavigation side`): `V0XEK8` `…,back,down,select`; `qlgHJ`
  `…,back,down`; `e6Kcv` `…,back,down,select,back`. Native Top (`… -plexDemoNavigation top`):
  `qA7tp` `…,back,right`; `NIbwY` `…,back,right,select,back`; `mZrSQ`
  `…,back,right,select,back,left,left,left,select`. Kids: `select,right,right,select,back`.
- **2026-12-11, D3 (done, `3941807` on `m18-plex`).** QA PASS, one major and four minors; the
  fix round passed a second QA (2894 tests, only the known case; Staging builds; the Demo ran in
  both styles: "home: 4 rows, 80 items [home.continue, home.ondeck, movie.recentlyadded.1,
  tv.recentlyadded.2]"). Built: `Screens/Home/` (`HomeContent`, `PlexHomeModel` the page
  controller, `PlexStyle/HomePlexModel` rows only, `NativeStyle/HomeNativeModel` a hero with
  Play and More Info above the rows), `Shared/PlexItemIntent.swift`, one `PlexPlaybackClient`
  per session (requirement 21; Mark as Watched uses it), the demo's On Deck hub, scrobble
  answers and a kids user with Movies only. **The major, fixed:** the "open this item" and
  "play this" requests were never cleared; they are now bound to the session generation,
  answered only for their rating key (`itemOpenRequest(for:)`), taken once
  (`takePlayRequest()`), and cleared at close, a new home and a 401. Home is dropped at
  sign-out, when the grace ends and on a 401; the mouse is ignored under the picker.
  **For D7:** build the `.item(ratingKey:)` page from `PlexModel.itemOpenRequest(for:)` (Play
  focused for an episode chosen on Home); clear the request when its page is popped or read
  (QA minor: the same episode opened later from Search would get the old `focusPlay`); drop
  `home` and the requests also on a 401 from the shell's libraries or the item check, and in
  `open()` when the grace ran out by the clock (QA minors); `a401OnTheHubsEndsTheSession`
  should assert `home == nil`. **For E2:** `PlexModel.takePlayRequest()` where `applyHome`
  handles `.play`; resolve a show or season to its episode; `session.playback`; then
  `library.notePlaybackEnded`. **Decided by the code** (pending approval 38): Native's second
  hero button is More Info (the frame's Watchlist is out of scope); the hero features the
  first 5 of the first Recently Added row; Play from Beginning shows only for an item with a
  position, and an item in progress offers both Mark as Watched and Mark as Unwatched; the
  demo keeps no watch state. **Run note:** a QA agent's `pkill -x MMTVL` in one worktree killed
  the other worktree's test host mid-suite (about 100 unrelated failures, clean on the
  re-run): agents no longer launch or kill the app while two suites run side by side.
- **2026-12-11, D5 (done, `e20798d` on the worktree branch `m18-d-library`).** QA PASS, two
  majors and four minors; the fix round passed a second QA (2898 tests in 234 suites, only the
  known case; Staging builds). Built: `Screens/Library/` (`LibraryContent`, `LibraryLayout`,
  `LibraryModel`: one focus model for both styles, a header with Sort, Filter and A–Z, overlays
  on `MenuModel`), `PlexModel.libraryPage`, `PlexUserPrefs.libraries` (sort and filters per
  section, keys only, read leniently, capped), four uncached `PlexLibrary` reads (`sorts`,
  `filters`, `filterValues`, `firstCharacters`; refused after a 401, a foreign key refused with
  no request), the demo server's answers for them. **The grid rule from sitting 1:**
  `GridScrollMode.standard` is constant speed at 4 rows/s, `standardMargin` 2 (provisional
  until F1); `GridFocusMotion` makes the focus zoom and the scroll offset one eased,
  time-based motion read from the model (`drawnRow`, `drawnColumn`, `zoom`), with no SwiftUI
  animation on either (the Up/Down bounce); `focusScale` 1.15, candidates 1.1 / 1.15 / 1.2 on
  Fast Forward in the Lab; the Lab opens in the standard mode, its record has 20 fields
  (`blankCellSeconds`, `focusScale` added) and `springPerRow` now uses the eased step too.
  **Majors, fixed:** a mouse-wheel notch started a glide of 3–4 rows (now exactly its rows,
  `GridScroller.move(rows:at:)`); the PlexKit reads had no tests of their own
  (`PlexLibraryBrowseTests`). Also fixed: a fresh listing no longer cancels a glide; a 401
  reports once and drops the page at once; `saveChoice` is bound to the session generation.
  **Left, minor (round 2):** no test of `saveChoice`'s own generation guard on a page still
  open; `hover`, `click(header:)` and `scroll` aren't guarded by `isClosed` (no request, no
  write); a fresh listing with a different count still settles a glide; `scroll` caps a call at
  10 rows, untested. **Not run:** the Demo and Lab launches (a launch that kills a running
  MMTVL was refused while two suites ran side by side); the Lab's scripted run is covered by
  `PlexGridLabTests.aScriptedRunWritesOneLinePerHold` only: launch both after the merge-back.
  **For E2:** the library's Play goes through the same play request as Home's after the merge
  (one path, `takePlayRequest()`); Mark as Watched scrobbles directly in
  `PlexLibraryModel.setWatched` until E2 owns it.
- **2026-12-11, D4 (done, `53df5fc` on `m18-plex`).** QA PASS, one major (the backdrop's
  cross-fade ignored Reduce Motion; fixed: every Home animation comes from `PlexHomeMotion`),
  then a second QA PASS: "Test run with 2911 tests in 234 suites passed" (the known TileArt
  case passed on this run; it depends on the main screen), Staging builds, and the Demo logged
  the expected focus for three states in both styles. Built: `Home/PlexStyle/HomePlexView`,
  `Home/NativeStyle/HomeNativeView`, `Home/HomeViewParts` (`PlexHomeMetrics` with each
  untokened size and its frame node, `PlexHomeGeometry`, the card, row and state views),
  **`Screens/Shared/PlexMenuView.swift`** (a `MenuModel` view for both styles: D6's merge, D7
  and D8 use it) and **`Plex/Shared/PlexArtView.swift`** (the bitmap, else the item's blur
  colours as a gradient, else the tile fill). Checked by off-screen renders against the Pencil
  exports of `VnB0C`, `pO3vM`, `KLenZ`, `XVVt2`; not comparable that way: materials, real art,
  animation, hover, the theme strips. The edge tests found one gap, fixed: a remembered column
  past the end of a row that shrank. Small model additions: `featuredRow`, a gated
  `clickHomeState()` (Try Again), and the demo's "done" line naming the focus (indices and hub
  ids). **Differences from the frames left in** (pending approval 42). **Not wired:** the mouse
  wheel on Home's rows (L21); no clock in the shell (the Classic frame draws 9:41).
- **2026-12-11, D6 (done, `06100fe`) and the merge of the Library chain (`4386db6`).** D6's
  first QA failed on four majors, all fixed, then PASS: hover had no parked-pointer guard (a
  poster sliding under a still pointer could take the focus, stop a glide or run the grid
  away); Native's header buttons were unreadable with Solid panels (a tint raised to alpha 1);
  the wheel never reached the library; a failed listing had no Try Again. Built:
  `Library/LibraryViewParts` (`PlexLibraryMetrics`, the windowed grid B: at most 6 rows built
  of 625–834 for 5,000 items; the cell, the menus, the jump list, `PlexLibraryFrameDriver`, an
  NSView display link that runs only while the page moves), `PlexStyle/LibraryPlexView`,
  `NativeStyle/LibraryNativeView`. The grid's offset and zoom are read per frame from the
  model; the only SwiftUI animation is Native's backdrop cross-fade (nil with Reduce Motion).
  **The Demo wrote the user's real prefs:** under `-plexDemo`, `plex-users.json` in Application
  Support took every sort, filter and Appearance choice under the demo user's id, and the
  designer removed that user's `libraries` key by hand between runs (the file now holds the
  demo user's appearance keys only; whether it held saved library choices before isn't
  known). Fixed: a demo session's prefs store is in memory (`PlexUserPrefsStore.forSession`),
  tested; QA traced every store a demo session gets (prefs, current-user item, lockouts and
  the library cache in memory; art in a temp folder; `plex.json` unused). Agents never edit
  Application Support. **The merge** (three conflicts: `PlexModel`, `PlexRootView`, the demo
  server) added, each with a test: one teardown (`dropUserPages()`) for Home, the library
  page and pending requests; the library's open and Play go through Home's requests
  (`takePlayRequest()` is all E2 consumes; `PlexLibraryModel.playIntent` is only a record);
  every Plex hover wrapper needs a moved pointer (`hoverAllowed`; the shell's views call
  `PlexModel.hoverNavigation` / `hoverProfileMenu`); the wheel moves a row on Home; the demo's
  kids user gets 404 on every route of a section it can't see. QA of the merge: PASS, "Test
  run with 2972 tests in 239 suites passed", Staging builds, four Demo runs (Home's item
  menu, a library re-sorted, an item opened from Native's Home, the Grid Lab opens), and
  `plex-users.json` untouched. **Left, minor:** the Who's-watching picker's own hover has no
  moved-pointer rule; a library page isn't kept through the 60 s grace (pending approval 41);
  Art Behind and Tinted draw the same blur colours on a library (no background art is
  requested there); `PlexLibraryMenuView` and `Screens/Shared/PlexMenuView` are two menu
  views (unifying needs marks, values, chevrons, a footer and a non-interactive mode in the
  shared one).
- **2026-12-11, D7 (done, `9e549e4` on `m18-plex`).** QA PASS with two majors and four
  minors, all fixed, then a second PASS: "Test run with 3028 tests in 242 suites passed",
  Staging builds, the Demo opened a movie, a show and a season page in both styles. Built:
  `Screens/Detail/` (`DetailContent`, `DetailFocus`, `PlexDetailModel`, the two style models),
  `PlexModel.detailPages` by stack index (built from `itemOpenRequest(for:)`, which the page
  reads and clears; closed when popped; kept inactive within the grace; part of
  `dropUserPages()`), `PlexLibrary.related(id:count:)`, `PlexPlayRequest.mediaIndex` /
  `isExtra`, the demo's detailed metadata (two versions, four audio and four subtitle
  streams, cast, extras, related, the stream PUT). Caps: cast 40, extras 30, related 40,
  seasons 100, episodes 500 on a season page, versions 8, tracks 40. **Majors, fixed:**
  (1) server text was trimmed but not cleaned: one rule now, `PlexFields.screenText` in
  PlexKit (control and separator characters become spaces, format characters such as bidi
  overrides and zero-width marks are removed), in front of every server string on Home, the
  library, the navigation and item pages; side effect: a joined emoji shows as its parts and
  Persian ZWNJ is lost (cosmetic, accepted); (2) an item the server refuses (403 / 404) after
  a cached answer stayed on screen with Play offered: the page now clears to "This item isn't
  available." and a waiting play request for it is dropped. Also: a held Back that closed a
  menu pops nothing until a fresh press; audio and subtitle saves no longer cancel each
  other; a show's on-deck choice skips Specials unless one is in progress; Home and the
  library want no art while covered. Also from D3's QA: a 401 from the libraries' load or
  the item check drops the user's pages, and an open after the grace ran out keeps nothing.
  **Left, minor:** Settings → Plex shows the server's name raw (`SettingsModel+Pages.swift`
  ~1306, ~1349: for D10); the picker's `cleanTitle` duplicates the cleaner; choosing another
  audio track and then the original quickly keeps the first choice; no `PlexModel`-level
  test of the dropped play request; the library's `sections()` loop ignores a refusal
  (nothing stale shows). **For E2:** `takePlayRequest()` → `PlexPlayRequest(ratingKey,
  fromBeginning, mediaIndex, isExtra)`: from an item page always a movie, an episode (a
  show's or season's Play is already its on-deck episode) or a clip; `mediaIndex` only when
  the item has several versions; the audio and subtitle choices are already on the server,
  so the player reads them from fresh metadata; from Home and library cards a show or season
  is still E2's to resolve. **For D9:** open an item with `openItem(PlexItemOpen(…))`.
  **Unverified:** the stream-selection PUT and the Specials order against a real server.
- **2026-12-11, D8 (done, `6d764b5` on `m18-plex`).** First QA pass FAIL on one major, fixed,
  second pass PASS: "Test run with 3042 tests in 243 suites passed", Staging builds, the Demo
  reached every frame's state in both styles, no SwiftUI faults in the log. Built:
  `Screens/Detail/DetailViewParts.swift` (`PlexDetailMetrics`, `PlexDetailText`,
  `PlexDetailLayout`, `PlexDetailMotion`, the controls, cast row, card rows on Home's
  `PlexHomeCardView`, `PlexDetailPickerPanel`, sheet / popover / menu overlays, states),
  `PlexStyle/DetailPlexView.swift`, `NativeStyle/DetailNativeView.swift`,
  `Screens/Shared/PlexCardMark.swift`; the picker has its own panel (two-line rows, a mark, a
  footer), not `PlexMenuView`. Compared: off-screen renders against all 18 frames; after the
  fix round Classic sits within 1–4 pt of `H35m9` and `X6BxIe` (the frames' 1.42 line boxes,
  `classicLine`), Native's popover bottom is on the picker row (`q2wpr`). **Major, fixed:**
  blocks a scrolled page fades out still took hover and clicks (Play could run unseen): one
  pure visibility rule in `DetailFocus.swift` now feeds the layout, `allowsHitTesting` and
  `PlexDetailModel.hover` / `click`. Also: `PlexModel.isPageOverlayOpen`: while Home's menu,
  a library menu or an item page's menu or picker is open, a navigation click only closes
  it and navigation hover does nothing. **Left, minor:** the Home case of the navigation
  gate's test can skip silently and the library case has no test (handed to D9); a
  three-line Classic summary puts the progress row ~6 pt high (SF's line spacing). **Not
  comparable off-screen:** glass, animation, hover, real art, real font rendering on the TV.
- **2026-12-11, D9 (done, `8d4fe72` on `m18-plex`).** The model's QA: PASS with one major,
  fixed; the views and the fix round: PASS: "Test run with 3107 tests in 245 suites passed",
  Staging builds, the Demo reached the keyboard, results and no-results states in Classic,
  Native Side and Native Top; the typed letters appear in the log only as counts. Built:
  `Screens/Search/` (`SearchContent`, `PlexSearchModel`, `SearchLayout`, `SearchViewParts`,
  the two style views), `PlexLibrary.search(text:limit:)` (uncached, latches on a 401; the
  query trimmed, cut to 40 characters by the keyboard and 100 by PlexKit, percent-encoded by
  the kit), the demo's `/hubs/search`, `OnScreenKeyboard.focus/click(row:key:)` for the
  mouse, `PlexHosting.acceptsText`, `AppRouter`'s `plexAcceptsPhoneText` /
  `typePlexPhoneText` / `submitPlexPhoneText`. **Search is a root page** (stack `[.search]`),
  part of `dropUserPages()`; an item page stacks over it and Back restores query, results
  and focus with no request; it isn't kept through the close grace (reopening shows an empty
  Search). **Results are bands, as the frames draw them** (`chMan`, `JSAYy`): groups that
  fit sit side by side (Movies, Shows), a wider group gets its own band and scrolls; focus
  runs over bands; only wholly visible cards take the mouse (one rule for model and views).
  **Major, fixed (pending approval 46):** phone text anywhere but Search replaced the whole
  stack with an empty Search; now it types on Search, opens Search from a bare Home, and is
  dropped elsewhere (the phone says there is nothing to type into; never synthetic keys at
  MMTVL). Play/Pause on a result plays it; Menu on a result does nothing (no item menu on
  Search); Back: results → keyboard → clears the text → the navigation. **Left, minor
  (handed to D10):** the Shows heading says "Shows" (frames: "TV Shows"); the page keeps its
  layout if the style changes while it is open (not reachable until D10); a new answer puts
  the results' focus back on the first card. **Unverified:** a real server's hub types
  (assumed movie / show / episode by `type` or `hubIdentifier`); phone text from a real
  phone; Native's glass keys and field in a live window (`ImageRenderer` draws no material).
- **2026-12-11, D10 (done, `7703410` on `m18-plex`).** The model and Settings halves' QA:
  PASS with one major (Clear Plex Cache untested), fixed; the views and the fix round: PASS,
  three last minors fixed after it (the suite then: "Test run with 3154 tests in 249 suites
  passed", Staging builds; those three are re-checked by the range QA). Built:
  `Screens/Appearance/` (`AppearanceContent`, `PlexAppearanceModel`, `AppearanceViewParts`,
  the two style views): one list model (Style, Theme, Accent, Background, Panels, Poster
  Size, Titles; Native adds Navigation); **Theme and Accent preview while their grid has
  focus and save on Select** (Back, a click outside, Switch User or the page closing revert);
  the stepping rows apply and save on each fresh Select; Navigation applies on Select; saves
  go to the user and session generation the page was built for; the picker and PIN screens
  draw saved prefs only. A style change stays on Appearance and rebuilds the shell, Home and
  the pages (Search re-lays out; D9's minor). **Settings → Plex:** Open Plex With, Home
  ("N users", the current user's position, never a name), Audio Output (`plexAudioOutput`
  `hdmi` | `system`), Advanced Picture (`plexRenderer` `gpu-next` | `gpu`, `plexTargetPeak`
  `auto` | `100` | `203`, `plexToneMapping` `auto` or an mpv name from a closed list), Clear
  Plex Cache (a confirm page, Cancel first, the size or "Unknown"); the four keys are stored
  only: **phase E reads them**; the tone-mapping list is **unverified** against mmtvl-mpv
  (E1: `--tone-mapping=help`). The server's name in Settings goes through `screenText`.
  **Clear Plex Cache** closes the client, drops every page, ends the grace, tears the
  session down, then removes only `<Caches>/<AppVariant folder>/Plex/{Art, Subtitles,
  library.sqlite, -wal, -shm, -journal}` by one rule (`PlexKit/PlexCacheFolder.swift`: the
  folder opened once with `O_NOFOLLOW`, owner checked, `fstatat` / `unlinkat`; only the
  user's regular files and links under cache names; links unlinked, never followed;
  directories and other names left); the account, the Keychain items, `plex.json`,
  `plex-users.json` and the hint are kept; the next open asks who's watching. **Sign-out
  uses the same rule now**: it no longer deletes stray directories or other users' files
  under cache names, and it now also removes `-journal`. Tests use temporary folders only.
  Poster sizes Small and Large match `LOFd9` / `ipv5r` / `RZw5c` / `PO7It` in columns and
  cell sizes (8 / 6 columns); rows start at 200 against the frames' 190 (D6's deviation 43).
  **Left, minor:** the contrast tests measure against the page background, not over art or
  material; CLAUDE.md doesn't document M18's settings or `plex-users.json` yet (close-out
  of the milestone, F-phase doc step).
- **2026-12-12, phase D's range QA and security review (fixes: `bc10bcf` on `m18-plex`).**
  **Range QA** (`60f378f...7703410`): PASS; Staging and an unsigned Release build; `strings`
  finds no demo, lab or demo-command code in Release; one end-to-end Demo run per style
  (Classic, Native Side, Native Top: Home → item → library → Sort → Search → Appearance →
  Home) with no SwiftUI fault and no title, name or query in the log. The full suite ran
  three times: 3154 passed twice, and once `PlexArtWarmerTests/
  stopsOnActivityAndCarriesOnAtTheNextIdleSpell()` (B8's, wall-clock waits) failed in a run
  that took 69 s. **Security review** (medium and above, one pass): **one medium**: a
  hostile server could crash MMTVL through a library's jump list (`jumpEntries` summed the
  server's `firstCharacter` sizes; `[Int.max, 1]` traps, in Release too, on every try), and
  the jump key had no length cap; lows: `LibraryModel.click(index:)` didn't refuse under an
  open menu (the view's dim layer did), the shown total was unclamped, Search's text now
  rides the 60 s grace with the user's other pages (the approved grace design). Found
  sound: every new PlexKit call's request building (fixed paths, plain-key ids, allow-listed
  field names, values encoded by the kit, host / scheme / port re-checked, the token only
  in headers, the 401 latch), scrobble / stream selection (own server only, a fresh press
  only), per-user isolation, Clear Plex Cache, phone text, server text (no Markdown or
  links: every `Text` takes a `String`), art (the transcoder only), the demo (never the real
  account, prefs or caches), the new settings (closed enums), logging. **Fixed in
  `bc10bcf`, QA PASS** ("Test run with 3168 tests in 250 suites passed", twice; the warmer
  test 30 runs in a loop, 30 passes): server numbers are bounded at decode
  (`PlexFields.maxCount` 10,000,000, `maxIndex` 100,000, `maxMilliseconds` 7 days,
  `maxFileBytes` 1 PiB, `maxBitrate`, `maxDimension` 100,000, channels 64; a year outside
  1…9999, an index over 100,000 and marker times outside 0…7 days read as none; a negative
  `viewOffset` as 0; pending approval 50), jump keys cut to 8 UTF-16 units and at most 64
  entries, `jumpEntries` adds with an overflow check and falls back to the items' own
  letters, a version's part-size sum saturates; the two lows; `PlexArtWarmer.idleWait` is
  injected (default `Task.sleep`) so its test is gate-driven; `dropUserPages()` also resets
  the shell's content (the last user's library names stayed in memory until the next
  open); **the C1 placeholder page is removed** (a route without its page shows the loading
  skeleton; `homeButtonFocused` and its Select-opens-Search are gone); Home's menu and the
  navigation's hover take their siblings' gates; three log tests can't pass on an empty
  log; held Select / Play-Pause repeating on Search's keyboard is pinned as intended.
  **Left as decided:** a held Back with no menu open may pop several pages (D1's rule).
  **Left, minor:** the legacy `PlexAPI.Metadata` (the home shelf) reads its numbers
  unbounded (its one sum clamps first); `-test-iterations` does nothing for Swift Testing
  (loop `test-without-building` instead). **Noted, outside the phase:** `PlexAccount.swift`
  ~261 logs "Connected to Plex server at <host>" where a `plex.direct` host embeds the
  server's LAN address and a machine hash: within the rule (URI host only), the user's
  call whether to shorten it. **F2** (the branch's security review before release) still
  runs after phase E.
- **2026-12-12, end of phase D's run (prepare only; nothing pushed, built or deployed).**
  `master` (`de391b6`) merged into `m18-plex` as `e55bcda`: only this plan changed. gitleaks
  (`scripts/gitleaks.toml`): `gitleaks dir` over `MMTVL`, `MMTVLTests`,
  `Packages/PlexKit/Sources`, `scripts` and `docs`: no leaks (3.92 MB, 3.12 MB, 370 KB,
  221 KB, 2.71 MB scanned). `gitleaks git` over `origin/master..m18-plex` (47 commits): **one
  finding, a false positive**: rule `plex-token` on `MMTVLTests/PlexKit/PlexAPITests.swift`
  line 206 in B4's commit `d64509f`, the made-up test fixture
  an `accessToken` set to a made-up placeholder string, not a real token (checked by reading the line in that commit; the
  file as it is now scans clean). Before a push the user may want an allow-list entry for
  test fixtures in `scripts/gitleaks.toml`, or to accept the one finding. Build numbers:
  58 on `m18-plex` and on `origin/master`, so `scripts/release.sh --dev` is not blocked by
  the counter. `master` is ahead of `origin/master` by plan commits only (not pushed; this
  entry is one commit newer than the copy merged into the branch). Worktrees left:
  `m16-calls`, `m17-probe` (earlier work, untouched), `m18-plex`.
- **2026-12-12, the user's dev-Mac pass over phase D (Debug build, windowed, mostly Native).**
  "All tests seem to work fine and can be marked as so for now": the dev-Mac checks of D2–D10
  count as passed for now (the TV checks stay open). Nine change requests, researched in
  the code by `qa-deep` (read from code, nothing watched on screen), built as **D11–D14**.
  They answer pending approvals **38** (the hero's content), **39** (the grid rule) and
  **44** (cast never focusable): overridden as below.
  1. **Text a little fuzzy; native resolution.** Every screen is laid out at 1920 × 1080 and
     drawn with one `scaleEffect` (`Launcher/AppRouter.swift` ~1912; `Theme.scale`); the
     `-windowed` window is 1280 × 720 (`App/KioskWindowController.swift:36`), a scale of
     0.667, so glyphs and hairlines fall between pixels: the dev-Mac window is the worst
     case, the TV (scale 1, 2x) the target. No Plex code rasterises text (every
     `compositingGroup` is on a glass background or art). Real softness found: the focused
     card's art is drawn 10 % (Home) or 15 % (library) larger than the bitmap asked for
     (`PlexHomeModel.swift` ~540, `GridFocus.swift:285`); the library's focused title sits on
     a half point (`LibraryViewParts.swift:456`); the pixel scale is read from
     `NSApp.keyWindow ?? mainWindow` (nil while MMTVL is inactive, then the main screen's).
     **D14:** scale from the hosting view, focused art at its drawn size, the title on whole
     points. **Unverified:** text on the TV at scale 1 (👤 compare with Settings there).
  2. **Native's hero** shows the first Recently Added row's items (`HomeContent.swift`
     155–162, approval 38) whatever card is focused; Down from row 0 moves ~950 pt in 0.2 s
     and rows enter and leave a 4-row window in place (`HomeNativeView.swift` 177–205).
     **D11:** the hero's art and words are the focused card's, the hero stays put, the rows
     are one column with one offset and one curve (~0.4 s, no bounce), sliding up over it.
  3. **Continue Watching cards have no words** in Native unless focused
     (`HomeViewParts.swift` 430–435; the frames' stand-in art has titles painted in).
     **D11:** landscape cards always show the title and "S2 · E4 · Episode Title" or the
     time left.
  4. **One row:** `home.continue` and `home.ondeck` are two rows (`HomeContent.swift`
     172–226). **D11:** merged as Continue Watching (in-progress first, then next up,
     de-duplicated by key and by show). **Unverified:** whether the user's server already
     merges them (count the overlap in `/hubs/promoted`).
  5. **Cast & Crew** is no focus line (`DetailNativeModel.swift` 20–28, `DetailPlexModel`
     19–25; approval 44); a movie draws it above the rows, so Down scrolls past it.
     **D13:** a line built from `content.blocks`; Left/Right move; Select does nothing yet.
  6. **Home's up/down motion:** same cause as 2; Classic gets the single offset too.
  7. **The grid** pins the focus second from the top (`LibraryLayout.swift` 51–53), so Up
     scrolls at once. **D12:** edge scrolling (the highlight travels to the last full row,
     or the top row, before the page moves); the Lab gets the mode. Home keeps its fixed
     anchor.
  8. **The stop is abrupt:** a glide's settle can be 25 ms, the grid's ends clip from 4
     rows/s to 0, a single step is a 0.2 s quadratic (`GridFocus.swift` 195–293). **D12:** a
     settle of at least 0.25 s with a cubic ease-out, an eased arrival at the ends, steps of
     ~0.28 s; time-based.
  9. **An item's art arrives late:** the page gets a new, empty art window, its background
     key exists only after the metadata, the backdrop draws nothing until then, and opening
     drops the covered page's decoded art (`PlexModel.swift` ~594, ~784;
     `PlexArtWindow.swift:122`); nothing is prefetched. **D14:** the page is seeded from the
     card (art paths, blur colours, the decoded image), art and metadata load together, a
     ~400 ms dwell on a card warms its metadata and puts its background on disk.
  Recommended answers taken (pending approvals 51–54).
- **2026-12-12, D11–D13 built (worktrees `m18-d12`, `m18-d13` merged and removed).** The
  merged tree: "Test run with 3217 tests in 250 suites passed" twice; Debug, Staging and an
  unsigned Release build. **D11** (`8805b57`, QA round 3): as the entry above, plus: the
  hero's words wait the 250 ms rest too; Classic's backdrop waits it as well (its details
  text follows at once); art fades in over the blur colours; a covered or suspended Home
  changes no hero and keeps no image. QA found that **the pointer rule (`pointerMoved`) was
  wired only in Debug and Dev builds** (since D6) though the client runs in Release: now
  wired in `AppRouter.init` through `PlexHosting.followPointer`, with a source test; and a
  **parked-pointer cascade** (a hover scrolls, the next row slides under the still pointer):
  a hover that changed the focus now settles the pointer until it really moves (Home, item
  pages, the grid, Search's results). The slide (0.4 s), the rest (250 ms) and the hero art
  width (1920) are named constants, not tokens: a token needs a pen variable (approval 55).
  **D12** (`3ea9026`, QA round 2): `GridPageRule.edge` is the standard, `.pinned` stays in
  the Lab (Rewind switches; the record has a 21st field `pageRule`); `GridGlidePath`: settle
  on the first whole row ≥ 0.5 row ahead, 0.25–0.6 s, speed-continuous, never overshooting
  (a cubic Hermite when the pure cubic would exceed 0.6 s); eased arrival at both ends; a
  step is 0.28 s cubic; a jump puts its row at the top; Channel keys page with the focus
  keeping its place; QA's numeric sweep (29,568 cases, irregular frames) held; fixed from
  QA: Reduce Motion kept the top still during a held glide (focus off screen), the drawn
  top could leave the page after a shrinking count, a glide onto a short last row snapped
  the column. **D13** (`fc3692a`): `PlexDetailLine.cast`, lines built from
  `content.blockLines`; the cast row is no longer clipped (like card rows). **Unverified
  (👤):** everything on screen (no agent can capture the screen); the demo log has no
  per-step focus line, so the cast stop on an item page was checked by tests only.
- **2026-12-12, D14 built; the feedback steps are done.** Final pass over D11–D14: "Test run
  with 3251 tests in 255 suites passed" twice; Debug, Staging and an unsigned Release build
  (no demo or Lab strings in Release); `gitleaks dir` over `MMTVL`, `MMTVLTests` and
  `Packages/PlexKit/Sources`: no leaks. **D14:** `PlexItemSeed` rides `PlexItemOpen` from
  Home, a library, Search and item pages' rows; a seeded page knows its background (and
  Classic's poster) key at `open()`, draws title and backdrop only, and takes no command
  until the metadata arrives; a refused or mismatched item clears the seed. A page opened
  from Home's hero **keeps the hero's picture as its backdrop for the visit** (an episode
  from Continue Watching shows its show's art, as Home did). Placeholders (the opener's
  decoded image) are taken only for what the style draws and released when the exact image
  decodes, under a cover, on close and after 10 s. `PlexItemPrefetcher`: after 400 ms of
  rest on a card it warms `library.metadata(id:)` and puts the page's art on disk at the
  warmer's priority, undecoded; one at a time; cancelled by a move, a cover, a close, the
  gate and teardown; opening an item cancels it first. `PlexPixelScale` comes from the
  hosting view (`AppRouter` sets `plexCanvasScale`; `PlexRootView` reads `displayScale`);
  changes after the first are coalesced for 200 ms; no Plex code reads `NSApp.keyWindow`
  (a source test). Focused art is requested at its drawn size once the focus has rested
  (Home, the library's focused poster, item pages' rows; not Search). **PlexKit:**
  `PlexArtSize(points:canvasScale:backingScale:)` scales a request past 4096 px down to fit
  instead of returning nil (a 5K display got no background). **Security review of D11–D14:**
  nothing medium or above; lows fixed (placeholders outside the budget, the prefetcher's
  scope check). **Left:** a joined fetch keeps the first caller's priority in
  `PlexArtStore` (the open cancels the prefetch first instead). **Unverified (👤):** that
  opening an item feels instant on the real server and the TV; text sharpness at scale 1.
- **2026-12-12, the user's answers to approvals 34–51.** 35, 36, 38–42, 44, 46, 49, 50 and 51
  approved as built. Overrides, each a new step: **34** the avatar at the top of Classic's rail
  stands for Switch User, and **37** a designer round on the shell, with a kids library using
  the movie glyph (D15); **43** focus zoom 1.2, and "each library needs the similar options as
  Plex HTPC for Recommended: continue watching of what's in that library, what's new added,
  what's a new release" (D16); **45** fetch clear logos, and "can cast pull images?" (D17:
  through the server's own photo transcoder, **unverified** until tried on the real server);
  **47** "search must work with keyboard entry as well" (D18); **48** Appearance shows an
  actual preview from the library if it's connected, plain views if not (D19). 52–57 are still
  open. D15–D19 run in parallel, one worktree each, cut from `m18-plex` by hand.
- **2026-12-12, D15–D19 built and merged on `m18-plex` (HEAD `db77626`).** Each in its own
  worktree, QA'd alone, merged in the order D15, D18, D17, D19, D16 with the full suite after
  each merge; final QA on the combined tree: PASS, "Test run with 3312 tests in 259 suites
  passed" twice; Debug, Staging and an unsigned Release build (no demo strings in Release);
  `gitleaks dir` (`MMTVL`, `MMTVLTests`, `Packages/PlexKit/Sources`, `design`) and
  `gitleaks git` over `4ca13c0..HEAD`: no leaks. Security review of D17: one medium (the cast
  picture guard judged a host by its spelling), fixed with an exact host list; lows: the
  server's-own-host check sees one connection (moot with the list), **unverified** whether
  the server forwards the token to a picture host. Minors left: Appearance's preview can lag
  a mark made in a library until Home is next visited, and goes plain for ~40 ms on a style
  change; the collapsed rail's avatar hit target is 60 pt (others 72); the plan's D2 demo
  command for `h4lyWF` is now `select,select,back,down,select,back,up,up,up`;
  `docs/plans/M18-design-reference.md` still lists 133 pen variables (now 154). Not built:
  keyboard typing in Live TV's search; logos in Classic, on episode pages and Home's hero.
  Worktrees `m18-d15`…`m18-d19` removed. Pending approvals 52–61 are open. **Nothing pushed.**
- **2026-12-14, the user's second dev-Mac pass (Debug build of `db77626`, real server, the
  `-windowed` window and then full screen from the green button).** Seven notes, researched
  from the code, that session's log (category `Plex`) and the local cache
  (`~/Library/Caches/dev.mmtvl.launcher/Plex/`: `library.sqlite` read-only, and the `Art` file
  names; shapes and counts only, no title or host copied here). Built as **D20–D24**. Nothing
  was run against the server: what only the server can answer is marked **unverified**.
  The dev Mac's display is 3840 × 2160 at **1x** ("looks like 3840 × 2160"), so full screen the
  canvas scale is 2 and the backing scale 1; the TV is canvas 1, backing 2.
  1. **"Does cast and crew not have photos?"** They do, and the server fetches them:
     **verified**, 52 files asked at 360 × 360 arrived during the session (37 came back
     360 × 360, three taller, e.g. 360 × 540: `minSize=1` covers the box, the circle crops), so
     approval 59's first **unverified** is answered. One request answered 404 (a dead picture).
     The movie the user opened logged "40 cast (4 with pictures)": its metadata names
     `http://image.tmdb.org/t/p/original/<hash>.jpg` (plain http, an older agent's), and
     `PlexKeys.checkedRemoteImage` (`PlexKeys.swift:122`) requires `https://`. In the cache's
     38 movies, 12 have 5 or fewer usable pictures in their first 40 people for this reason;
     of 2,419 people, 604 have no picture at all, 1,809 are on the three listed hosts and 6 on
     `thetvdb.com` (unlisted). **D21.5:** `http://` on a listed host is handed to the server as
     `https://`.
  2. **"Trailers and extras are empty tiles with no picture."** Every extra in the cache is one
     of Plex's online extras (its part key is `/services/iva/assets/<id>/video.mp4?…`), with a
     `thumb` of the usual shape (`/library/metadata/<id>/thumb/<n>`) and no `art`. The card asks
     for that thumb (`cardKey`, `PlexDetailModel.swift:1140`). Of 229 extras in the cache, 24
     have a file in `Art`; the opened movie's 30 have none. The log has no line for them: a 403
     or 404 is logged at debug level (`PlexArtStore.swift:347`), one fetch timed out at 30 s
     ("an image took over 30 s", `:321`), and a refusal or failure isn't asked again for 5
     minutes (`Limits.failureMemory`). The card then draws nothing: an extra has no blur colours
     and `PlexArtView` (`Shared/PlexArtView.swift:9`) is given no fallback. **Unverified:** why
     the server has no thumbnail for most online extras (likely it fetches them lazily from
     Plex's cloud, or not at all until the extra is played). **D21.2, D21.3:** a picture either
     way (the item's own art, dimmed), and a log line that says which it was.
  3. **"Related took some time before poster art showed up; artwork and content should load
     instantly."** The related request itself took 0.4 s (rows `[extras 30]` at 46.84 s, then
     `[extras 30, related 40]` at 47.23 s). The posters wait for the focus: `updateArt`
     (`PlexDetailModel.swift:1247`) wants the focused row and its neighbours only, so with the
     focus on Play only row 0 (the extras) is asked for, and Related's 17 nearest posters are
     requested when the focus arrives, each a first-time transcode on the server.
     **D21.1:** every row's first cards go to disk when the rows arrive.
  4. **"A lot of hero artwork is low res and blurry; ensure high-res content."** Native Home's
     hero is asked at a fixed 1920 px wide (`PlexHomeModel.heroArtWidth`, `PlexHomeModel.swift:89`,
     `:691`; approval 52, still open) and drawn across the whole screen: half the pixels at
     full screen here and on the TV. The session's `Art` folder shows both sizes: 28 files at
     1920 × 1080 (the hero) and 22 at 3840 × 2160 (item pages' backdrops, which ask at the
     screen's pixels). A page opened from the hero keeps the hero's picture for the visit
     (approval 57), so it stays at 1920. Also true and not fixable: requests carry `upscale=1`,
     and the server answers at exactly the asked size (40 of 40 sampled 3840 × 2160 files), so
     art whose original is small comes back magnified. No `quality` is sent (the server's
     default is **unverified**). **D20:** the hero at the screen's pixels, `quality=90`, a
     larger window budget.
  5. **"Changing libraries is slow to have content present."** The data is quick: a library's
     listing came from the cache in 31–36 ms and fresh in 340–596 ms. But a library opens on
     Recommended (D16), whose hubs were only "(fresh)" on both visits, 1.1 s and 1.4 s after the
     navigation press: `PlexLibrary.hubs` is cached-first (`PlexLibrary.swift:339`), these were
     simply each library's first visit since D16 was built, with nothing cached and no poster
     on disk. Nothing warms a library before it is opened (F1's warmer isn't wired yet).
     **D22:** after Home loads, each library's Recommended, first page and first screenful of
     posters are fetched in the background.
  6. **"Text looks a little soft" (full screen from the green button).** The canvas is drawn
     with one `scaleEffect` (`AppRouter.swift:1952`); at a canvas scale of 2 on a 1x display,
     text rasterised at 1x is magnified 2x. The 2026-12-12 pass found the same in the 1280 × 720
     window (scale 0.667). The TV (scale 1, 2x) isn't magnified; its sharpness is still a 👤
     check. The user's answer: text should be rendered at the display's resolution, not scaled.
     **D24** (the mechanism is **unverified**; it has fallbacks and an argument to compare).
  7. **"The 5.1 chip should also say Dolby Digital, Atmos, DTS and so on."** `badges`
     (`DetailContent.swift:369`) shows `channelText(media.audioChannels)` only; the model
     already decodes each stream's `codec`, `profile`, `channels` and `selected`
     (`Models/PlexMedia.swift:132`–`152`). The cache's audio streams: `eac3` 43 (18 with
     profile `dolby digital plus + dolby atmos`), `ac3` 17, `dca` 21 (`ma` 12, `dts` 8,
     `ma + dts:x` 1), `truehd` 5 (4 with `dolby truehd + dolby atmos`), `aac` 3. **D23**, the
     user's choice: one chip, format + layout.
  Also seen: `Plex cache: couldn't store metadata <key>` once, 4 s before the item was opened,
  with the item in the cache afterwards: a prefetch cancelled by a move, logged as an error
  (**D21.4**). Art is cached per pixel size, so the window and full screen each fetch their own
  files (posters at 400 × 600 and 434 × 652 here): expected, and one size only on the TV.
- **For the sitting (C5), beyond the step's three checks:** (1) confirm the sync ran: Dev's
  Settings asks for the launcher PIN; (2) the Home's admin profile has a Plex PIN; (3) a
  signed-in `GET https://plex.tv/api/v2/user`: are `home` (bool) and `homeSize` there, and
  what does `homeSize` count (presence and types only, never the body in a log); (4) avatars:
  do real ones show, or initials (the thumb hosts); (5) Who's watching against the frames in
  both styles (style is set by editing `plex-users.json` until D10): wording, two-letter
  initials, the Native keypad glass, the shake, a locked user, Reduce Motion; (6) the Lab: a
  remote hold released just after its first repeat (0.75 s of extra glide), the ease-out at
  the remote's rate, Channel keys, mode 3's zoom; (7) B3's like-for-like: zap the same 10
  channels in Dev and in production, compare "Playing after"; (8) until F5, production's
  launcher PIN has the old lockout (L3).
- **Security requirements for phases C–F** (from phase B's reviews; each step's brief names its
  own). **C3:** (1) the current user's id lives in the same Keychain item as their two tokens,
  or is confirmed with `plex.tv/api/v2/user` before `PlexCredentials` is built; a mismatch means
  no session. (2) `switchTo` gets the `PlexHomeUser` from `users()`, never one built by hand.
  (3) A pick has a generation: a switch finishing after a newer pick or sign-out is dropped.
  (4) The PIN lockout escalates, survives a relaunch, and `.rateLimited` locks that user for at
  least 10 min. (5) An error from `users()` never skips the picker: only an explicit one-user
  list or `.notInHome` does. (6) Pass `accountServerToken` to `PlexHome`. (7) Avatars only over
  https from plex.tv's own hosts, never with a token to another host. (8) The user's title is
  capped and cleaned before the screen; never logged. (9) The home shelf is always the primary
  user's (L13, decided 2026-12-10), in that user's own scope, never mixed with the session's. (10) On every switch:
  `invalidate()` and drop the old `PlexArtStore`, `close()` every `PlexArtWindow`, stop the
  warmer, cancel and drop the old `PlexLibrary`, `PlexPlaybackClient` and stream tasks, clear the
  shelf cards, then build all anew from one `PlexCredentials`; rebuild views (`==` ignores
  provenance). (11) A 401 from any PlexKit object ends the whole session. (12) `PlexLog` lines go
  to `os.Logger` as PlexKit's own text, with a capturing test that no token, PIN, title or URL
  appears. (13) The app never imports PlexKit's `@_spi(Testing)` (a test pins it). **E1:** (14)
  the token reaches mpv only from `PlexPlaybackAPI.playerToken`, as a per-file
  `http-header-fields` value: never global, never `mpv_set_property`, never in a URL. (15)
  Direct play uses only `PlexPlaybackAPI.partURL`. (16) Direct play's per-file options:
  `demuxer=lavf`, `demuxer-lavf-format` from a fixed table (never the server's string),
  `access-references=no`, `stream-lavf-o=max_redirects=0`, `load-unsafe-playlists=no`. (17)
  Transcodes go only through the loopback relay (holds the token, fetches every playlist and
  reload, runs `PlexTranscode.checkedPlaylist`, caps sizes, rewrites URIs to itself, no
  redirects); never `mediaPlaylistURL` plus the token straight to mpv. **Unverified:** whether
  `max_redirects` reaches the HLS demuxer's nested opens (test with a 302 segment). (18) Keep
  `config=no`, `MPVOptions.scriptsOff`, `tls-verify=yes`. (19) Plex cores stay at
  `msg-level=all=warn`; `MPVLogText.redacted` also removes `X-Plex-Token` values and transcode
  session paths; `track-list` is never logged. (20) Sidecars: only paths
  `PlexSidecarFiles.write` returned, `sub-add <file>`, `removeAll` at launch and at playback end;
  consider `embeddedfonts=no`. **E2:** (21) one `PlexPlaybackClient` per (server, credentials),
  dropped on a switch, sign-out or any 401. (22) Cancel the start's task to stop a start in
  flight; a stop on every exit path. (23) Termination text only through `PlexTimelineAnswer`'s
  cleaned field, shown as the server's message. (24) Preview thumbnails only from the current
  user's own part metadata. (25) `-plexDemo` compiles only under `#if DEBUG || MMTVL_DEV`.
  (26) An external subtitle the client can't fetch shows "not available". **F:** (27) sign-out
  and Clear Cache order: invalidate art stores, close windows, stop the warmer, drop libraries
  and playback clients, then `PlexArtStore.removeAll`, `PlexCacheStore.removeFiles`,
  `PlexSidecarFiles.removeAll`, then the Keychain accounts and `currentUserID`. (28) Retire
  `PlexAPI.imageURL`, `clearLogoPath` and `card`'s image path once the shelf uses `PlexArtStore`.
  (29) D64's and the README's text names the transcoder-cache limit and that warming widens it.
  (30) F2 re-checks requirement 1 in C3's real restore code.

- **2026-12-14, the run of feedback round 2 (D20–D24).** Decisions 25–28 answered at the start;
  `master` pushed after the gitleaks scan (one finding, the known false positive: the plan's
  own quote of the made-up fixture string, in `1aeb744`), then merged into `m18-plex`
  (`77a9d92`). D20 → D21 in the worktree `m18-plex`; D22, D23, D24 in worktrees cut by hand,
  merged back with `git apply --3way` in the order D23, D22, D24, all cleanly, the full suite
  after each (3329, 3342, 3353 tests; the known `TileArtTests` failure never occurred). Commits:
  D20 `dc562a4`, D21 `07881cc`, D23 `9e1b79c`, D22 `22f862c`, D24 `f6047a2`.
  - **D20:** `AppearanceContent.swift` and its test changed too (the preview used the removed
    `heroArtWidth`; it still asks for Home's hero key). The budget test is in
    `PlexSessionControllerTests`. **Unverified:** the transcoder's answer to `quality=90`.
  - **D21:** cards drew no play glyph, so the extras' stand-in got one (`play.fill`) and a 0.5
    dim, both new metric constants with no pen frame (pending approval 62); the stand-in also
    covers an extra with no picture at all. The art line counts what the window wants when it
    fires: with the focus on Play a movie's Related row reads `0/0` (its posters are warmed to
    disk, uncounted; pending approval 63). `HomeViewParts.swift` changed (the item page draws
    Home's card; nil stand-in draws as before). Item 4 is tested through
    `PlexLibrary.storeFailed`, not the two call sites. Security review: nothing at medium or
    above. Lows: an error during a cancelled task is silent even if it was a real disk failure;
    `PlexItemPrefetcher.warm` doesn't stop on `.invalidated` (no requests result); the D17
    residual (the server fetches any path on the three listed hosts) is unchanged.
  - **D22:** the listing warm uses the user's saved sort and filters for the library (the query
    the page makes at open), not always the default; only counted, non-empty libraries are
    warmed; the 15-minute rule is per library, so a run cut short finishes at the next trigger;
    closing the client also cancels; `PlexHomeModel.swift` got a `freshHubs` hook (7 lines), the
    only place the fresh apply is visible (pending approval 64).
  - **D23:** Classic's facts row can exceed its 1160-pt column (three genres + Dolby Vision +
    "Dolby Atmos 7.1" = 1210 pt; three long genres were already 1239 pt before this step).
    Taken: the badges get `layoutPriority(1)` in `DetailPlexView.facts`, so the genres truncate
    first (pending approval 65). The width test (`PlexDetailBadgeFitTests`) measures a copy of
    the views' rows, which must be kept in step by hand. The stream is chosen from every part's
    streams; the pickers use the first part's.
  - **D24: the fix doesn't work; the switch is off by default.** Measured offscreen on the dev
    Mac (backing 1, a 40-pt `Text` under `scaleEffect(2)`, black pixels / edge energy): plain
    4302 / 28.1M; item 1's `displayScale` override inside or outside `scaleEffect`: identical to
    plain (SwiftUI's `CGDrawingLayer` keeps `contentsScale` 1); true 80-pt text 5593 / 50.1M.
    Fallback 2 (the orchestrator sent the implementer on to it on that evidence): setting
    `contentsScale` on the layers is sharp once, but SwiftUI resets it on the next update;
    re-applying it every run-loop turn keeps text sharp but needs `setNeedsDisplay`, which made
    a SwiftUI `Image` in the same view vanish in every variant, and telling safe layers apart
    needs SwiftUI's private layer classes. Nothing of fallback 2 was built. As the step's stop
    rule says: item 1's plumbing stays (harmless; `plexBackingScale` keeps Plex's art sizes
    right), `canvasNativeText` defaults **off**, `-canvasNativeText YES` turns it on in Debug
    and Dev, and Release can't. The implementer's view: only a real-size layout (no canvas
    magnification) would fix soft text on a display wider than the canvas, which is outside
    M18. The TV is unaffected (canvas scale 1). Pending approval 66.

- **2026-12-14, feedback round 3 (the user on the Debug build of `f6047a2`, dev Mac, real
  server, full screen; the first look was at a stale process started the day before).** The
  audio chip is right. Three reports, their causes, and the decisions (31–33):
  1. **Heroes still blocky or soft** (four titles named by the user). `qa-deep`, from the files
     on disk: **(A) stale cache.** All four 3840 × 2160 hero files were written by the pre-D20
     process at JPEG quality 75 (quantization tables read from the headers: 1,500 of 1,538 cached
     JPEGs estimate to 75; the 38 written by the new process, all card sizes, to 90, so the
     transcoder honours `quality=90`). `PlexArtRequest.fileName(for:scope:)` hashes scope + path
     plus the size, not the quality, so D20's change never reached a cached file; the new
     process only touched them (`futimes`, a cache hit). Every screen's art is affected, and it
     would follow the app to the mini. **D26.** **(B) the sources are small** (inferred from the
     pixels, **unverified** with the server): downscale-and-restore differences of 0.92–2.04 RMS
     at ÷2 against 3.83–10.84 for sharp backgrounds in the same cache, and 3840 / 1920 byte
     ratios of 2.1–2.6 against 3.8–4.0: the originals are about 1920 wide, one perhaps smaller.
     The server upscales them (`upscale=1`: left as is, decision 31). Ruled out: the hero uses
     the show's background for an episode (`PlexHomeModel.swift:694-700`), never the still; the
     size asked was 3840 × 2160 throughout; no smaller placeholder (`heroImage()`, `:491-498`).
     **D43, D44** (decision 32) and the F1 addition.
  2. **The Related row peeks in with blank fills and pops.** `updateArt` wanted only the focused
     row and its neighbours (only row 0 above the rows), `setWanted` dropped a row's bitmaps
     when the focus left (`PlexArtWindow.swift:136`), and `PlexArtView`'s `.transition(.opacity)`
     never ran (no animation tied to the image arriving). **D25** (`1c9b554`): every row's window
     is wanted for every focus and held; row cards fade a late picture in. QA PASS, 3355 tests;
     its minors: the budget test builds its own keys (arithmetic only); the fade's `.animation`
     sits on the whole card (anything changing in the same transaction animates too; read, not
     seen). Reported, not fixed: **Native Home without a hero** can show about 44 pt of fill
     cards from the row two below the focus (`PlexHomeModel.swift:745` wants rows ± 1;
     `nativeRowsTop(hasHero:false)`, `HomeViewParts.swift:221–223`); Home's and Search's cards
     have no late-picture fade (`HomeViewParts.swift:386–402`, `:481`); the cast gets art only
     when focused or adjacent (`PlexDetailModel.swift` ~`:1393`) and has no fade. With D25 the
     `art:` line counts Related with the focus on Play (pending approval 63's question is moot).
  3. **Text is still soft in full screen** (D24 failed). Decision 33: **real-size layout**,
     inside M18. Research (a Plan agent, read-only, greps over `MMTVL/`: 286 Swift files):
     **five** canvas `scaleEffect` sites, not three (`AppRouter.swift:1924`, `:1947`, `:1982`;
     `LiveTVView.swift:49`; `OverlayToast.swift:162`); `Theme` has 305 `static let` (110 lengths,
     12 sizes, 39 fonts), 842 `Theme.` lines in 57 files; `PlexTokens` 84 `CGFloat`s, 971
     `tokens.plex…` lines, 150 `tokens.font` calls; 18 Plex metrics/layout types (387 lines);
     **1,392 length-taking SwiftUI lines** (`.frame` 406, `.font` 284, `.padding` 208, `spacing:`
     190, `.offset` 105, `cornerRadius` 96, `lineWidth` 57, others 46), 847 of them in Plex; 102
     stacks with the system's default spacing; 132 views; 237 `Text(` and 59 `Image(systemName:`;
     31 test files assert canvas-point numbers. Video rects are already converted from canvas
     rects (`CanvasGeometry.windowRect`, `LiveTVView.swift:5-16`): the precedent. The pointer code
     is unaffected (`ParallaxFocus.swift:99-111` is local; `PointerMath` is in screen points).
     **Mechanisms compared:** (A) an environment unit multiplied at the SwiftUI call, everything
     else in canvas units: **chosen** (models, the 31 test files and the art keys untouched;
     scale 1 is the same numbers, so the TV can't change; screen by screen); (B) scaled theme
     objects in the environment: rejected (views would mix multiplied tokens with canvas-unit
     model values, and view-built geometry rounds differently from the model's); (B′) a global
     unit inside the static tokens: rejected (all or nothing, models silently in points); (C) a
     public way to raise the raster scale under `scaleEffect`: none (D24); (C2) counter-scaled
     text: **unverified**, measured by D27; (D) hosting-view bounds ≠ frame: the same layer
     mechanism D24 measured, not tried; (F) the display's 1920 × 1080 HiDPI mode on the dev Mac:
     a stopgap needing no code. **Risks, all unverified:** the offscreen host may not build glass
     or the layer tree synchronously (D31 stops if so); `glassEffect`'s blur and refraction are in
     points and may look thinner at scale 2; text width isn't linear in size, so breaks and
     truncation can differ between scales; fractional sizes at 0.667 (hairlines under a point);
     `matchedGeometryEffect` and offsets when the window changes size mid-animation; focus zooms
     still magnify text by the focus scale (as on the TV today: accepted); memory on a panel
     with more pixels than 4K. Steps **D27–D42**.
  **Server art, researched** (the official PMS spec, python-plexapi `mixins/resources.py` and
  `media.py`, plex-api.rs; nothing sent to a server). No size field exists in item metadata
  (`Image` is `type`, `url`, `alt`) or in `…/arts` entries (`key`, `provider`, `ratingKey`,
  `selected`, `thumb`; the listing call is in client source only): sizes must be measured
  (`upscale` "defaults to false" in the spec; that `upscale=0` returns the native size is
  **unverified**). `PUT /library/metadata/{ids}/art?url=` selects one: documented, "generally
  only the admin"; whether it locks the field and what a managed user's token gets are
  **unverified**. No "prefer high resolution" setting is documented. A client-side TMDB or
  fanart.tv fetch would contact a host that is neither the server nor reached through it, send
  item ids there and need a key: against the image rule (`PlexKeys.swift:91–109`). Decision 32.

- **2026-12-14, D26 as built.** `PlexArtRequest.cacheVersion = 2`; names are
  `v2-<SHA-256("v2|" + len:server + len:user + path)>-<w>x<h>.<ext>` (the tag makes a file's
  version readable without state; names from before D26 count as version 1). The store's first
  listing removes **older** versions' files through `PlexCacheFolder.removeCounting` (Clear Plex
  Cache's rule: the folder opened once without following a link, this user's regular files and
  links only, directories left) and logs "Plex art: removed N files of an older cache version".
  A **newer** version's file is left alone (QA: otherwise a rollback across a bump would have two
  builds deleting each other's art at every launch); Clear Plex Cache counts and removes every
  version. PNG logos are versioned too. Security review: nothing at medium or above; its lows
  (the path-based sweep, the count including directories) were fixed in the round. Not verified:
  the sweep on the real cache (about 1,500 files), on the dev Mac and the mini.
- **2026-12-14, D27's numbers (the spike).** Offscreen, backing pinned to 1 (this Mac's main
  screen is 1x; pinning 1 on a 2x host is **unverified**, a test would fail if it didn't hold),
  every figure rendered 3 times byte-equal. Sharpness = edge energy ÷ the true-size twin's;
  ink likewise. **(A) Text:** plain under `scaleEffect(s)`: 0.567 / 0.774 at s = 2 (D24's ratio
  was 0.561), 0.588 / 0.820 at 1.5, 0.597 / 0.489 at 0.667, 0.656 / 0.777 at 1.333.
  **Counter-scaled:** 1.000 / 1.000 at s = 2 and 0.667, but 0.735 / 0.879 at 1.5 and 0.803 /
  0.874 at 1.333 (the flattened transforms put the layer on a half pixel); multi-line and
  truncated text and a symbol behave the same (the symbol also fails at 0.667: 0.863). It
  breaks with a font set on a container (text half size) or a canvas-unit `.frame` inside the
  wrapper; baseline alignment, `.compositingGroup()` and a focus zoom hold. **Verdict: fails**
  (the 5 % bar holds only at whole scales). Not used; D29 has no counter-scaling. **(B) Soft
  under `scaleEffect(2)`, with evidence:** multi-layer SF Symbols (`play.rectangle.fill` 0.758 /
  0.965), gradient strokes (0.776) and the app's `glassRim` (0.797): all bitmap layers at
  scale 1. **Sharp:** a resizable bitmap image with 2x source pixels (byte-equal). **Not
  evidence** (`layer.render(in:)` redraws vectors and ignores filters): single-path symbols,
  solid strokes, capsules, shadows, blur, `.drawingGroup()`; Liquid Glass and materials can't be
  rendered at all: 👤 on screen. So a text-only fix would have left rims and many symbols soft:
  the full migration (decision 33) is what fixes them. **(C) Real size:** a composite built ×2
  with no `scaleEffect` against the magnified one: the magnified is 0.870 / 0.927 of it; ×1 at
  backing 2 against ×2 at backing 1: 1.013 / 0.999; "×1 multiplied" against plain literals at
  scale 1: **byte-equal**, so the harness can assert the TV's guarantee. **For D28–D42:** lengths
  snap to device pixels at non-integer units (D28 item 3a); text widths move by up to 1.8 %
  between units and line heights aren't linear, so the layout test compares with a tolerance.
  The helper is `MMTVLTests/CanvasRenderKit.swift` (`CanvasRender.render`, `Raster.metrics()`);
  the full tables print with `TEST_RUNNER_MMTVL_D27_TABLES=1` (36 s, off by default).

- **2026-12-14, D28 as built** (`MMTVL/DesignSystem/CanvasUnit.swift`). `CanvasUnit` (value,
  display scale; `u(length|size|rect)` rounds to the device pixel, rects by their edges so
  neighbours still touch; fonts aren't snapped), `CanvasFont`, `CanvasFamily` (`tileMenu`,
  `powerMenu`, `pin`, `settings`, `toast`, `launcher`, `liveTV`, `plex`), `CanvasLayout.migrated`
  (empty) and `isRealSize(_:)`, `CanvasHostLayout` (the numbers, and `windowRect(forCanvasRect:)`
  for the mpv rects: it replaced `CanvasGeometry`), `CanvasHost(family:window:canvas:)`. The
  canvas host's family follows `router.screen` (home, onboarding, YouTube, Live TV → `launcher`;
  Settings; PIN; Plex and Plex Check → `plex`). `plexBackingScale` and D24's switch are gone
  (art keys proven unchanged at 2/1, 1/2 and 0.667/2). `-canvasRealSize NO` exists in Debug and
  Dev. **For later steps:** Live TV has one host and one family, and `videoLayer` asks
  `isRealSize(.liveTV)`: if D36/D37 split the guide or Multiview into their own families, the
  host and the video must switch together; the toast's inner `.frame(1920 × band)` is in canvas
  units (D33); in tests write `CGFloat(…)` literals (`#expect` compared a `Double` literal
  with a `CGFloat` as unequal); check `Raster.settled` before byte-equality. QA's minors, to
  fix in D29: the source test only catches `.scaleEffect(` and `Theme.scale` on one line; the
  byte-equal render test has no window narrower or wider than 16:9.

- **2026-12-15, D29 as built.** `Theme`'s 39 font tokens keep their names and are `CanvasFont`
  (size, optional weight, monospaced digits, a named face, an optional text style); their 120
  sites in 20 files are already `.canvasFont(Theme.x)` (the modifier reads `\.canvasUnit` and
  sets the environment font: no wrapper layer, so identity and transitions are untouched).
  `PlexTokens.fontSpec(size:weight:)`; `font(size:weight:)` is `fontSpec(…).font` until D30
  removes it. **Deviation from the step:** of the three text-style tokens only `tileCaptionFont`
  became an explicit size (`.callout` is byte-identical to 12 pt, single and wrapped lines, 1x
  and 2x). `clockFont` (`.title2`, 17 pt) and `tileTitleFont` (`.title3` medium, 15 pt) draw
  the same glyphs as explicit sizes but space wrapped lines further apart (11 px and 3 px over
  the test paragraph), so they keep the style at unit 1 and are `.system(size × unit)` at any
  other unit: a difference only if a clock or a tile title wraps. Left for D30: 148 mechanical
  Plex sites (`.font(tokens.font(` → `.canvasFont(tokens.fontSpec(`) and 19 others (literal and
  length-token symbol sizes, two parameterised sizes whose unit must be worked out, one
  `.largeTitle`, a ternary).

- **2026-12-15, D30 as built.** 148 Plex sites renamed mechanically (QA undid the rename by
  script: 152 hunks equal their old lines); `PlexTokens.font(size:weight:)` deleted;
  `CanvasFont` gained `width` (Appearance's compressed title). Four `Theme` length tokens that
  were only symbol font sizes became font tokens (`tileSymbolFont`, `largeSymbolFont` = × 2,
  `guideFavoriteSymbolFont`, `guideRowSymbolFont`, `multiviewEmptySymbolFont`; 44 font tokens
  now). `SettingsRowView`'s `size * 0.8` and `TileArtView`'s `size.height × fraction` take
  canvas-unit parameters at every caller (never a measured frame), so the unit multiplies once;
  their `.frame`s need `u(…)` when their families migrate. The onboarding title keeps
  `.largeTitle` at unit 1 (an explicit 26 pt wraps 7 px taller), like the clock and tile title.
  Six container-level fonts are meant for all their children and stay. **A constraint for
  D31 on:** full-canvas offscreen renders at 2x or at 3840 × 2160 hold the main actor and made
  timing-sensitive tests fail in the full suite (`PlexItemSeedTests/
  anEpisodeKeepsTheHerosPictureForTheVisit`, the prewarmer, relay and detail-art tests; all
  pass alone). D30's render tests use one 1x full-canvas render and small windows; D31's kit
  must be serialized and keep renders small, and every step reports three full runs.

- **2026-12-15, D31 as built (the pilot), and the recipe for D32–D41.** `CanvasLayout.migrated`
  = tile menu, power menu, PIN; `CanvasHost(realSize:)` lets a test render a family both ways
  (no app caller passes it). `Glass.swift` converts inside: the rim's width is `u(…)`, a rounded
  panel's or rim's radius is `cornerRadius × unit` **unsnapped** (Settings passes 29.63);
  `glassPanel(in:)` takes a shape already in points (the home dock's radius needs `u(…)` in
  D34). 57 `u(…)` calls in the three views; no default-spacing stack among them; PIN's
  `Spacer()` became `Spacer(minLength: 0)`. **Recipe:** (1) `@Environment(\.canvasUnit) private
  var u`; (2) wrap every length at the SwiftUI call, a ternary inside (`u(c ? a : b)`), a minus
  outside; (3) token × unitless fraction is `u(token) * fraction`, never `u(token * fraction)`
  (snapping a fractional product changes unit 1); (4) MMTVL's own modifiers take canvas units
  and convert inside; (5) a value already converted gets `// unit: <why>`; (6) each length on
  the line of its call (the scan is line-based); (7) add the file to
  `CanvasLengthSourceTests.migratedFiles` and the family to `migrated`; (8) freeze the old
  views as test copies first and run test 1 against the unchanged views to prove the copies;
  (9) tests from `MMTVLTests/CanvasMigrationKit.swift`: identity at scale 1 (crops; 2x for one
  state), `layerIdentityAtScaleOne`, `layoutDifferences` on every fixture, `sharpness` on a
  text-only crop. **Test 2** (pending approval 67) reads the layer trees of a 3840 × 2160
  window without drawing a bitmap; of nine conversions removed on purpose it caught seven (not
  the rim's width or a row's radius: no layer's bounds change; the source scan catches those).
  **Test 3:** 1.572 (tile menu), 1.604 (PIN text) against a bar of 1.5: thin; vector shapes are
  redrawn sharp either way, so crops are text only. **Liquid Glass** makes `layer.render(in:)`
  return a blank bitmap: bitmap tests set `glassStyle` solid (`CanvasMigration.bitmapSafe`); real
  glass is checked by layer frames and by eye. **Flaky tests found and fixed** (`657fdc9`;
  `qa-deep` reproduced the first): the render suites add main-actor time to the full run
  (19 s → 42 s, 33 s after the kit's compare became one `memcmp`), which stretched real-time
  windows in `PlexItemSeedTests` (the page's real 10 s placeholder limit; now a fake clock),
  `eventually` / `drive` (wall-clock deadlines; now poll counts) and `RemoteServerTests/
  silentSocketsTimeOutAndFreeTheirSlots` (a 2 s sign-in timeout; now 5 s, minimum-then-poll).
  Not app bugs. **Still exposed, not fixed** (fixed sleeps before a positive expectation):
  `RemoteServerTests.swift:155` (0.5 s timeout), `:436`; `AppRouterTests.swift:889`;
  `PlexHomeModelTests.swift:426–509`; `PlexKit/PlexArtWindowTests.swift:70–228`;
  `SiriRemoteGesturesTests.swift:586`; `PointerRevealTests.swift:243`; `MPVOptionsTests.swift:276,
  530, 584`; `PlexKit/PlexArtTestSupport.swift:77`; `PlexTransportTests.swift:253`;
  `PlexArtStoreTests.swift:650`. Each later step reports five full runs; fix one when it fails.
  **By eye (dev Mac, full screen, with and without `-canvasRealSize NO`):** the three screens'
  text and lock symbols sharp; glass panels, rims and the PIN dial's glow as before; the shake
  distance; the dim behind the menus and hover/click targets; the 1280 × 720 window (no
  clipping, rims visible); the TV unchanged at the next Dev build.

- **2026-12-15, D31's test fixes, second part.** QA **failed** the first rewrite of
  `RemoteServerTests/silentSocketsTimeOutAndFreeTheirSlots` (3 of 5 full runs; and it no longer
  told replacement from timeout). `qa-deep` reproduced the cause: the per-address rate limit
  (10 new sockets a second) refused the test's `early` socket; the test timed 1.2 s from
  creating 8 sockets, the server's window starts when the busy main actor accepts the first
  (`RemoteServer.swift` ~`:350`), and the window was full (8 + 2 URLSession reconnects of sockets
  replaced mid-handshake). The server is right; a phone can't hit it. **Redone:** sockets opened
  one at a time with pings and exact `closed` lists; the timeout through an injected wait
  (pending approval 68) fired per session; one real-clock test of the `Task.sleep` path;
  `authenticatedSessionsDontTimeOut` and `aNewSocketGetsInWhenThePoolIsFull` the same way. Then
  `MPVOptionsTests` failed once in 20 (a fixed 1 s given to a real mpv): its waits are counted
  polls ending on `idle-active`, `eof-reached` or the window's last segment. QA: ten of ten
  full runs clean (3417 tests, 33 s), every original property still proven. The still-exposed
  list in "D31 as built" no longer includes the `RemoteServerTests` and `MPVOptionsTests` lines.

- **2026-12-15, D32 as built (Settings).** `CanvasLayout.migrated` gains `.settings`. About 64
  `u(…)` sites in `Settings/SettingsView.swift`, `SettingsColumnView.swift`, `SettingsRowView.swift`;
  19 `// unit:` lines (QA read each). **Two shared views convert inside** and are in
  `CanvasLengthSourceTests.migratedFiles`: `Launcher/TileArtView.swift` and
  `DesignSystem/OnScreenKeyboardView.swift` (Settings' address page shows the keyboard); both are
  byte-equal at unit 1 at 1x and 2x and layer-exact, so the home screen and Live TV search are
  unchanged. `OnScreenKeyboardView.width(span:)` takes `keyboardWidth:` and `spacing:` (token
  defaults). The "Relaunch needed" badge's default 1-pt stroke is now `lineWidth: u(1)`. **Kit:**
  `isContainer` also skips an `NSViewBackingLayer` that draws nothing and doesn't clip (a
  `ScrollView` under the magnified host adds one the real-size host lacks). **Recipe additions:**
  a modifier's default length in points (a stroke with no `lineWidth`) needs an explicit `u(…)`;
  `UnitPoint`s opt out; a static helper with token defaults gets parameters; `ProgressView` sites
  need `.scaleEffect(u.value)`. **Test 2's blind spots** (11 conversions removed on purpose, 6
  caught): a corner radius, a line width, a shadow, a mask's fade and a minimum height the content
  exceeds move no layer; the source scan catches all five. **For D34:** `ParallaxLayer`'s offset
  and `ParallaxFocus` need `u`; the dock's `glassPanel(in:)` radius; the canvas host's family
  follows `router.screen` and Home, onboarding, YouTube and Live TV are all `launcher` there, so
  check which host family each screen gets before adding `.launcher`. **Suite time:** ~44 s, up
  from ~34 s (two serialized render suites side by side). QA's first of five full runs failed
  `PlexCacheStoreTests/fiveThousandCachedItemsListQuickly()` (`PlexKit/PlexCacheStoreTests.swift:376`,
  a 50 ms bound re-measured for up to 30 s; passes alone in 0.17 s): a load-dependent test, fixed
  next. **Follow-up (not this step's):** on About, a focused info row's 3-pt ring is cut off at
  its left and right edges; the frozen pre-step copy draws the same.

- **2026-12-15, the cache listing test.** `fiveThousandCachedItemsListQuickly` rewritten
  (`m18-plex` `9dc95be`; pending approval 69): two separate in-memory stores (5,000 and 500 items),
  at most 20 interleaved rounds, best of each, per-item ratio under 2.5; ten of ten full runs
  clean (3427 tests, ~44 s). Other single-shot wall-clock bounds, **not changed** (fix one when it
  fails): `TeamMatcherTests.swift:557` (worst of 10,000 under 5 ms: most exposed), `:530`, `:538`,
  `:1077` (5 ms), `:1056`, `:1063` (50 ms), `:513`, `:1123`; `IPTVLibraryTests.swift:1448`
  (250 ms); `XMLTVTests.swift:184`; timeout guards `DevSyncTests.swift:790`,
  `PlexKit/PlexTransportTests.swift:261`, `PlexKit/PlexArtStoreTests.swift:653`.

- **2026-12-15, D33 as built, and the render suites' load.** `CanvasLayout.migrated` gains
  `.toast` and `.youTube` (pending approval 70). `OverlayToast.swift`: the band is the internal
  `OverlayToastBand(text:symbol:)`; `bandFrame(onScreen:)` (AppKit points) and `bandCanvas` are
  `// unit:` lines; the unit comes from the panel's own screen (unit test over three screens).
  `YouTubeView.swift`: `YouTubeFailureOverlay` = black over the window, then its own
  `CanvasHost(family: .youTube)`. Kit: `compare(slack:)` (default zero) for content that hugs
  centred text: the capsule's symbol and glass move by half the message's width difference
  between modes; the test measures that from the text layers; removed spacing and padding
  conversions are still caught (QA's mutations too). **The load:** with D33's suite the full run
  was ~46 s and `HLSRelayTests/servesARewrittenPlaylistAndPrefetchesWhatFollows` failed 6 of 10
  (a real 3 s `playlistLifetime` across awaits of 20 s). Fixed at the source (`ab6b322`): the
  blocker was `Raster.metrics()` at -Onone (seconds of main thread for one 3840 × 2160 raster),
  now vDSP and exact against the pixel-by-pixel reference; a global first-come gate
  (`CanvasRender.gate`) for every render and layer read; the settle wait is 2 ms with the old
  30/40 ms waits as fallback (289 of 289 renders already equal at the first draw); the relay
  tests use a frozen clock through `HLSRelay`'s `now`. **Full suite: ~22 s** (3434 tests; 16.4 s
  with no render suite), ten of ten clean twice (implementer, QA). Each new render suite should
  cost about a second; `TEST_RUNNER_MMTVL_RENDER_STATS=1` prints the kit's counts. QA minor:
  `settled` is weaker than before: a fixture with an async image must wait on the image itself.
  **For D34–D37:** adding `.launcher` flips Home and onboarding together (Live TV's overlay has
  its own host; `ScreenVideoLayout` and `videoLayer` ask `isRealSize(.liveTV)`); centred content
  that hugs text needs `slack:`; keep 3840-wide layouts few.

- **2026-12-15, D34 as built (Launcher).** `CanvasLayout.migrated` gains `.launcher`. **Scope:**
  the main `CanvasHost(family: canvasFamily)` is in the `else` of `router.screen == .liveTV`
  (`AppRouter.swift` ~`:1941–1957`), so only Home and onboarding are ever under a `.launcher`
  host; `canvasFamily`'s `.liveTV → .launcher` case is never read. Six files converted (about 120
  `u(…)`): `HomeView`, `AppTileView`, `TopShelfView`, `ShelfCarouselView`,
  `AccessibilityOnboardingView`, `DesignSystem/ParallaxFocus.swift` (corner radius converts
  inside, unsnapped like `Glass.swift`; `ParallaxLayer`'s offset `u(8) * tilt`). **Video:** the
  home preview and Live TV's player both pass `canvasRect: nil` (the whole window), so Select
  can't move the frame; the rect computation is now
  `ScreenVideoLayout.windowRect(forCanvasRect:window:displayScale:liveTVRealSize:)`; only the
  guide's and Multiview's rects follow `isRealSize(.liveTV)`. **Small text** (pending approval
  71): see the row. **Kit:** `settlesOwnState:` (a marker task, then main-actor turns until the
  visible layer tree stops changing, 40 at most) for views that change state on appear
  (`HomeView.slideIn`); `rendersMagnified:`; `CanvasMigration.visibleFrames(of:)`. **Scan:**
  `lengthLabels` now has `startRadius`, `endRadius`, `dashPhase`, `dx`, `dy`, the four corner
  radii, `dash:` elements, `.inset(by:` and `EdgeInsets(…)`; left out on purpose: `size:` and
  MMTVL's own parameters (`diameter`, `fontSize`, `distance`, `gap`, `inset`, `tracking`,
  `PlexShellShadow(blur:)`), `minimumDistance`. The older render suites pin magnified mode with
  `CanvasHost(realSize: false)` instead of relying on an unmigrated family. Not testable: a
  lifted, wiggling tile (`TileJiggle` runs off a clock; a scale and an angle, unitless). Test 2
  can't see blur, the parallax offset (no tilt in fixtures) or the exit slide. **For D35–D37:**
  one host, family `.liveTV`; flipping it moves the guide's and Multiview's video rects with the
  overlay; small guide and banner fonts will show the same width drift, and `Theme.swift:420-425`
  hard-codes measured text widths (the plan's fit test); search's keyboard already converts.

- **2026-12-15, D35 as built (Live TV root, banner, menu, search).** **`CanvasLayout.migrated`
  is unchanged**: Live TV has one host, and the guide's and Multiview's video rects follow
  `isRealSize(.liveTV)`, so D35 and D36 convert the code (exact at unit 1; the app is unchanged)
  and **D37 flips `.liveTV`**. Converted: `IPTV/LiveTVView.swift` (27 `u(…)`),
  `IPTV/LiveMenuView.swift` (11), `IPTV/Search/LiveSearchView.swift` (25); all three in
  `migratedFiles`. **Two corrections to the recipe:** (1) a bare `.scaleEffect(u.value)` on a
  `ProgressView` leaves its layout size in points (the loading text sat 32 px high at 3840; the
  banner's linear bar half as thick): use **`CanvasScaledControl`** (in `LiveTVView.swift`; a
  `Layout`, `CanvasFootprint`, that lays the control out × u and scales it; D42 may move it to
  DesignSystem); (2) **`u` read outside a root's own `CanvasHost` is always 1**
  (`LiveTVRootView.body`'s overlay): the loading column is now `LiveTVLoadingView`. Test seam:
  `LiveTVRootView(realSize:)` (nil in the app). Three default-spacing stacks beside a `Spacer`
  became `spacing: 0` and four `Spacer()` `Spacer(minLength: 0)` (byte-equal on the fixtures;
  QA: none can bind on the 1920 canvas, by reading). **Split:** D36 =
  `IPTV/Guide/GuideView.swift` (118 scan problems on 89 lines: spacings from several tokens
  → `u(a) - u(b) - u(c)`; `GuideTimeline` rects by their edges with `u(CGRect)`; statics passed
  by name; `Theme.swift:420-425`'s measured widths and the fit test). D37 =
  `IPTV/Multiview/MultiviewView.swift` (32 on 23 lines: window rects must equal
  `ScreenVideoLayout.windowRect`; the spinner at `:54`; `MultiviewLayoutDiagram`, shown in the
  menu's Layout submenu, so D35 has no Layout fixture). QA minors: no fixture for the player
  overlay's spinner (`LiveTVView.swift:136`; a `.loading` phase fixture is added in D36), and
  none with channel logos (the cache can't be injected; the scan covers the frames).

- **2026-12-15, D36 as built (the guide), and the unsnapped rule.** `IPTV/Guide/GuideView.swift`
  converted (in `migratedFiles`; `.liveTV` still not in `migrated`). **The first QA failed it:**
  the brief said to convert cell rects by their edges with `u(CGRect)`; `u` rounds to the device
  pixel, the old view left fractional timeline positions to SwiftUI, and the two disagree by a
  device pixel for programme times outside the first fixtures (QA's seeded probe: 360 to 6.5k
  pixels at 1x, ~2k at 2x). **Rule for every later step: a length that can be fractional at unit
  1 (from a model, a timeline, data, a ratio) is the old expression `* u.value`, unsnapped,
  marked `// unit: fractional, unsnapped`; `u(…)` is for whole tokens and literals only.** As
  built: cells `.offset(x: span.x * u.value)`, width `max(0, span.width - spacing) * u.value`,
  both now lines likewise; whole tokens and their sums keep `u(…)` (`u(a) - u(b) - u(c)`).
  `arbitraryTimesAreUnchangedAtScaleOne` (6 seeds, 3 s to 41 min programmes, programmes cut by
  the window) is byte-equal at 1x and 2x; QA's own 10 seeds (1 s to 3 h) too. Gaps at other
  units: exact at 1, 1.5 and 2 (1x), within one device pixel at 0.667 and at 2 on 2x; never an
  overlap (`cellsKeepTheirGapsAtEveryUnit`). **QA's sweep of all 20 migrated files** (245
  non-literal `u(…)` arguments): every one is whole at unit 1, every fraction sits outside the
  call; no committed step has this defect. Fit test: every number and time string fits at
  0.667, 1 and 2 (tightest: "99.99" at 0.667, 34 pt in 35); no token changed. The preview frame
  equals `ScreenVideoLayout.windowRect` in both modes at 1280, 1920, 3840 (layers, 1x and 2x).
  Seams: `GuideView(fixedNow:)`, `LiveTVRootView(guideNow:)` (nil in the app). The Search row's
  `Label` is an `HStack(spacing: u(8))`, one accessibility element. Seen once in ten runs:
  `PlexArtStoreTests/aSlowFetchGivesUpAfterItsTimeLimit()` (`PlexArtStoreTests.swift:653`, a
  10 s wall-clock guard), fixed with D37.

- **2026-12-15, D37 as built (Multiview, and the flip).** `CanvasLayout.migrated` gains
  `.liveTV`: the root, banner, menus, search, guide and Multiview are real size, and the guide
  preview's and Multiview's video rects follow through `ScreenVideoLayout.windowRect`'s default
  (`isRealSize(.liveTV)`; its only caller is `AppRouter.videoLayer`, per render, no cache).
  `MultiviewOverlayView`: window frames are `u(rect)`, snapped by edges like the video's, since
  **all six layouts have whole canvas rects** (`gap` is a `static let 0`; pinned by
  `theLayoutsAreWholeCanvasRects`); `MultiviewLayoutDiagram`'s rects are fractional (810 × 0.05)
  and unsnapped. Overlay = video within 0.001 pt at 1280, 1920, 2880, 3840 wide, 1x and 2x, both
  modes; neighbouring video rects share edges exactly. QA's own probe: 320 renders over every
  layout, focus and state, 0 differing pixels at unit 1. `theAppsPathIsRealSizeForAllOfLiveTV`
  renders the root with no override; the disabled half passes `enabled: false` (the launch
  argument `-canvasRealSize NO` is one `static let` in `AppEnvironment`: a by-eye check).
  `LegacyD34`'s two Multiview references now use the frozen `LegacyD36`. Suite ~37 s (the
  overlay-vs-video sweep is 2.8 s). **Minor, unverified on a device:** in a `-windowed` window
  that isn't a whole multiple of the canvas (1281 × 721, 1366 × 768) every overlay layer sits
  0.19–0.28 pt from `windowRect` (the video origin is the unrounded `(window − canvas × scale)/2`;
  SwiftUI centres the content frame): under a device pixel, never on the TV or full screen; how
  to check: `-windowed YES`, resize to an odd size, Multiview, look for a seam. **For D38–D41:**
  a model- or layout-computed length is fractional unless a test pins it whole; `strokeBorder`
  is a `CALayer` border (read with the Multiview suite's `outlines(_:size:backing:)`); small
  symbols ink under the kit's 1000-pixel "nothing drawn" threshold; a failing parametrised
  test's line starts with a zero-width character (`grep "^✘"` misses it).

- **2026-12-15, D38 as built (Plex shell, menus, Who's watching), and the Plex split.**
  **`.plex` is one family for D38–D41: D38–D40 convert without flipping (exact at unit 1), D41
  flips.** The scan's problem counts: **D38 (206)** `PlexRootView` 2, `Screens/Shell/ShellViewParts`
  11, `ShellPlexView` 34, `ShellNativeView` 52, `Screens/Shared/PlexMenuView` 18, `PlexCardMark`
  6, `Users/PlexWhoView` 81; `Shared/PlexArtView` has no lengths (its 2 hits are
  `MeshGradient(width:height:)`, mesh points; left out of `migratedFiles`). **D39 (198)**
  `HomeViewParts` 64, `HomeNativeView` 23, `HomePlexView` 24, `SearchViewParts` 82,
  `SearchNativeView` 5 (models stay canvas units: `PlexHomeModel`, `SearchLayout`). **D40 (130)**
  `LibraryViewParts` 109, `LibraryNativeView` 1, `PlexGridLabView` 20 (`LibraryLayout`,
  `PlexGridLabLayout`, `LibraryModel` stay). **D41 (420)** `DetailViewParts` 127,
  `DetailNativeView` 38, `DetailPlexView` 32, `AppearanceViewParts` 185, `AppearanceNativeView`
  5, `PlexCheckView` 33 (`PlexDetailModel`, `PlexAppearanceModel`, `PlexCheck`, `PlexDemoServer`,
  `PlexAccount` stay). **Converting inside, already exact for later screens:** `plexShellShadow`
  (now `PlexShellShadowModifier`), `plexShadow` (`PlexWhoShadow`), `PlexShellGlass`'s rim (its
  callers convert their shape's radius), `PlexMenuView`, `PlexCardMarkView`,
  `PlexAvatarView(diameter:)` (canvas units; unsnapped: 220 × 1.05), `PlexWhoMessageLine(width:)`.
  **Wholeness** (QA, over all 17 style/theme presets and every appearance option): the only
  non-whole Plex tokens are `plexFocusScale` and `plexArtOpacity`; `rowLeading` is whole for 0 to
  200 users (pinned 0–12). **Art:** `model.pixelScale`, every `PlexArtSize` and cache key are the
  same in both modes at 1280/1920/3840 × 1x/2x and equal today's at 1920 (the pixel scale comes
  from `plexCanvasScale` × `displayScale`, set by the host in both modes); the 3840 @2x hero is
  capped at `PlexArtSize.maxSide` 4096 for a 7680-px draw, as today. **Scan:**
  `canvasUnitInitialisers` (`PlexShellShadow(`, `PlexWhoLook.Shadow(`, `Shadow(`) are skipped,
  since their modifiers convert; QA minor: a `u(` inside one (a double conversion) isn't flagged
  yet (added in D39). **Invisible to the render tests, scan only:** shadow radius and offset,
  stroke widths, corner radii. `PlexPageLoadingView` converts its frame but its content
  (`PlexHomeStateView`, with a bare `ProgressView`) is D39's and must be done before the flip.
  **Suite: ~43 s** (this suite 4.0 s alone; QA found no assertion made twice). The time-limit
  tests (`256d325`): the art store's accepts an applied limit of 1.9–25 s (no clock seam in
  `PlexArtStore`); the transport's pins the configured value.

- **2026-12-15, D39 as built (Plex Home and Search).** Converted: `HomeViewParts`,
  `HomeNativeView`, `HomePlexView`, `SearchViewParts`, `SearchNativeView` (`SearchPlexView` has
  no lengths), and `PlexLibraryGlass`'s rim in `LibraryViewParts.swift` (Search uses it; converts
  inside like `PlexShellGlass`, so **D40 and D41 convert the radius of each shape they pass it**:
  `LibraryViewParts.swift:299, 795, 1001`, `AppearanceViewParts.swift:825`,
  `DetailViewParts.swift:605, 1184`). **Unsnapped:** everything from `PlexHomeGeometry` and
  `PlexSearchLayout`, and the progress widths. **Snapped, pinned whole** by
  `theSnappedLengthsAreWholeCanvasUnits`: the tokens and metrics, every `PlexSearchPageGeometry`
  field, `keyWidth(span:)`, `topInset` (0 or 72). `PlexHomeCardView(geometry:)` takes canvas
  units and converts inside: **Detail (D41) passes its own geometry and must not convert it.**
  `PlexHomeStateView` has no spinner (skeleton tiles). **Scan:** `doubleConversions(in:)` flags
  a `u(` inside a canvas-unit initialiser; lines marked `// unit: fractional, unsnapped` are now
  scanned (a term ending `* u.value` counts as converted), which closed a hole (a snapped length
  beside an unsnapped one on a marked line was skipped). QA minors: that rule accepts
  `u(a) * u.value` (fix in D40); a stale doc comment above `isFractionalLine`. **QA's probe:**
  400 seeded pages each of Home and Search, layers at 1x and 2x and bitmaps on every third, 0
  differences. **Snapping left unpinned:** five deliberate snaps (the Home row's card offset,
  the Classic progress width, Search's slot width, band top and x) fail no test: Search's
  lengths are whole at both focus scales, so those are equivalent at unit 1; for the two Home
  ones SwiftUI's own rounding of an offset or width is the likely reason (**unverified**; how to
  check: a fixture with a non-whole focus scale). The scan's presence check is the only guard.
  **Layer structure:** at real size SwiftUI wraps a fractional-size picture's `ImageLayer` in
  one more `CALayer` (the implementer's finding; QA couldn't confirm), so the cards' test 2
  draws that poster without its picture; D40's posters will meet it. Suite ~50 s (approval 72).

- **2026-12-15, D40 as built (Plex Library and Grid Lab).** Converted (`ed8d04a`):
  `LibraryViewParts` (93 `u(…)`, 14 unsnapped lines), `LibraryNativeView`, `PlexGridLabView`
  (`LibraryPlexView` and `LibraryRecommendedView` have no lengths). **Unsnapped:** every
  `PlexLibraryLayout` and `PlexGridLabLayout` value, the row offset as one expression
  (`(topInset + (row − top) × rowPitch) * u.value`), title width and top, progress widths.
  **Snapped, pinned whole:** the metrics and tokens, incl. the halves and the jump hint's width.
  **Why snapping an unsnapped value often fails no test (D39's open point):** SwiftUI rounds
  every layer's edges to the device pixel itself (the implementer's probe: at 1x an offset 10.3
  → 10, 10.5 → 11; it rounds the far edge, not the size: x 10.25 + width 30.25 → a 31-wide
  layer where `u(30.25)` gives 30), so a snapped offset, or a snapped width at a whole origin,
  equals what SwiftUI draws; a difference needs a fractional origin and a fractional size
  together. The unsnapped rule stays: it reproduces SwiftUI's own rounding in every case.
  **QA's probe:** 520 Library seeds (counts 0 to 3000, every option, fractional scroll
  positions), 400 cell seeds × 2 styles with fractional sizes and zooms, 400 Grid Lab seeds × 3
  sizes, layers at 1x and 2x, 133 bitmap runs: 0 differences. **Scan only, no render test:** a
  row y recomputed from multiplied values (`u(topInset) + … * u(rowPitch)`), stroke widths.
  QA minors: `isUnsnappedTerm` rejects a term that starts with `u(` but still accepts
  `(u(a) + b) * u.value`, `min(u(a), b) * u.value`, `b * u(a) * u.value` (fix in D41: any `u(`
  in an unsnapped term). Classic-only ternary values of the jump list aren't checked at scale 2
  (same call sites as Native's). Truncated titles' text layers differ by about a glyph between
  modes (fixtures use short titles). **D41 is built in two parts** (420 sites, twice any
  earlier step; a mechanical split, one implementer and one QA each): **D41a** Detail and Plex
  Check (`DetailViewParts` 127, `DetailNativeView` 38, `DetailPlexView` 32, `PlexCheckView` 33),
  no flip; **D41b** Appearance (`AppearanceViewParts` 185, `AppearanceNativeView` 5) and the
  flip of `.plex`, with the by-eye list for all of Plex.

- **2026-12-15, D41a as built (Plex Detail and Plex Check; no flip).** Converted (`e47044c`):
  `DetailViewParts`, `DetailNativeView`, `DetailPlexView`, `PlexCheckView`. **Unsnapped:**
  `PlexDetailLayout` and `PlexHomeGeometry` values (tops − scroll as one expression), the cast
  x, the focused Native button (76 × focus scale), progress fills, the popover box, `titleWidth`,
  the logo box, the skeleton tiles. **Snapped, pinned whole:** `PlexDetailMetrics`,
  `classicLine(size)` (rounded by construction), poster sizes, tokens. **The popover runs the
  other way:** `DetailNativeView` measures `pickersFrame` in points (`onGeometryChange`) and a
  computed `pickers` divides by `u.value` to give `PlexDetailPopoverPlacement` canvas units;
  exact at unit 1, and the scale-2 test fails without the division. **Badge fit:** which facts
  and badges show comes from the model, the same in both modes; `PlexDetailBadgeFitTests` draws
  the rows as the views do and measures at units 0.667, 1 (1x, 2x) and 2. QA: text-fit
  decisions that depend on glyph widths can still flip at a margin between modes (Native's
  title `minimumScaleFactor(0.5)`, summaries' `lineLimit` wraps, the picker footer, truncating
  titles and facts): no test covers it; a by-eye check after the flip. QA's probe: 400 seeded
  pages (both styles, four kinds, titles to 200 characters, cast to 30, random moves), layers at
  1x and 2x: 0 differences. QA minors, for part two: nothing pins the Native episode title's
  `maxWidth: titleWidth * u.value` at real size with a popover open (scan only); the
  badge-fit test's header comment is too narrow; Classic's hero poster art key is covered only
  by construction. Not rendered at scale 2: Plex Check's running state and leak-alert row; the
  Classic More menu, show, season, error and Related fixtures (same lines as covered ones).
  Suite ~60 s (this part +3.9 s by QA's interleaved runs; approval 72).

- **2026-12-15, D41b as built (Appearance, and the flip of `.plex`).** `c039a2a`.
  `AppearanceViewParts` (92 `u(…)` lines, 27 unsnapped: every `PlexAppearanceGeometry` value,
  the progress fills), `AppearanceNativeView`; the live preview has its own small metrics (no
  `scaleEffect`), converted like the page. **The flip:** `.plex` in `CanvasLayout.migrated`,
  which now holds every family. `AppRouter`'s canvas content moved, unchanged, into
  `struct ScreenCanvas(family:window:)` (the same `CanvasHost` and `plexCanvasScale`
  environment), so tests render the app's own path; the Plex suites' layer identity now hosts
  in it (`appHosted`). **Guards of the flip** (QA reverted it): `theAppsPathIsRealSizeForAllOfPlex`
  (seven screens at 3840, unit 2 and a different layout from the disabled mode),
  `everyFamilyIsRealSize`, `theRootAtThePickerIsUnchanged`. **Nothing depended on
  magnification** (QA's own grep over `MMTVL/Plex`, `PlexHosting`, `AppRouter`, `MMTVL/Input`):
  every hover and tap is boolean; the scroll wheel uses deltas against a point threshold; no
  `GeometryReader`, preference, drag or hosting view; the one measured frame is Detail's
  `pickers`. Art keys on the app's path equal the magnified ones at 1280@1x and 3840@2x (four
  art tests, Classic's hero poster included). Part one's items: the Native episode title beside
  a popover is pinned at scale 2 (catches an error of about 10 % or more). QA's probe: 600
  Appearance seeds, 0 differences. **Minors:** Native's sample-card progress fill snapped fails
  no test (under half a pixel); a line with `// unit:` hides a doubled conversion from the scan
  (test 2 catches it); run with `-canvasRealSize NO` the `appHosted` identity tests would pass
  vacuously, but `everyFamilyIsRealSize` fails first. Not exercised: a very long saved user
  name on Appearance. Suite ~64 s (this part +2.2 s). **D42 meets:** `CanvasHost`'s `realSize:`
  and magnified branch, `AppEnvironment.canvasRealSize`, `isRealSize(_:enabled:)`/`migrated`,
  `ScreenCanvas`, `LiveTVRootView`'s seam, `ScreenVideoLayout`'s `liveTVRealSize`, the kit's
  `realSize: false` hosting, the `LegacyD30`–`LegacyD41` copies and every test 2 (they compare
  against magnified: removing the magnified path removes what they compare with; decide what
  replaces them), the scan over all of `MMTVL/`, `CanvasScaledControl`'s home.
  `plexCanvasScale` stays (it sizes art).

- **2026-12-15, D42 as built (one layout mode).** `5b58381`. Removed from the app:
  `CanvasHost`'s magnified branch and `realSize:`, `CanvasLayout` (`migrated`, `isRealSize`),
  `CanvasFamily` and the family mapping (nothing else used them), `AppEnvironment.canvasRealSize`
  and **`-canvasRealSize`** (by-eye steps that used it no longer apply),
  `ScreenVideoLayout.windowRect`'s `liveTVRealSize`. `plexCanvasScale` stays (art sizes).
  `LiveTVRootView`'s canvas content is `LiveTVCanvasContent` (the root held no state).
  `CanvasScaledControl` is in `DesignSystem/CanvasScaledControl.swift`. **The magnified
  reference is test-only** (`MMTVLTests/LegacyMagnifiedCanvas.swift`: `LegacyMagnifiedCanvas`,
  `LegacyCanvasHostLayout`, …), proven byte-identical to the old path before it was deleted (64
  bitmap pairs at 1280–3840, 1x and 2x; the proof test was temporary). **Kept on purpose:** the
  `LegacyD30`–`LegacyD41` copies, every test 1, test 2 and sharpness test (the plan's D42 text
  doesn't say to delete them); **removable once the user has done the by-eye pass and the TV
  check at the next Dev build**, when test 1 could shrink to a few golden bitmaps at 1920@2x
  (most of the suite's ~28 s of render time). **The scan** (`everyLengthInAViewIsConverted`)
  walks every Swift file under `MMTVL/` (288): no missed conversion; ~30 `exemptFiles` with a
  reason each (tokens, layouts, models, pixel images, AppKit and input), kept honest by
  `theExemptFilesStillNeedIt`; QA opened each: none holds a view. QA: 70 old-vs-new host renders
  at seven window sizes identical; video rects `==` over 924 cases; a zero-width window draws
  nothing and doesn't crash (old: `scaleEffect(0)`; new: unit 1 in a zero frame; no path shows
  one; a `-windowed` window mid-resize or minimised is unverified, a by-eye check). QA minors:
  the flip tests' "app == real size" became "app ≠ magnified reference" (the layout itself is
  pinned by the scale-2 layout tests, `theOverlayIsOnTheVideoAtEveryUnit` and
  `thePreviewFrameIsTheVideosRect`); dropping the host's centring frame is caught by one test
  only (`theHostRendersLikeTheOldConstruction` at 1920 × 1200). Master plan **D67** added.
  `CLAUDE.md`'s canvas paragraph rewritten on `m18-plex`.

- **2026-12-15, D43 as built (the art audit).** `48eefb3` (and `Tests:` the badge-fit test pinned to
  each unit's backing scale: it took the main screen's and failed when the dev Mac's display was
  2x). **A seventh row on Plex Check** ("7. Art Audit", Debug/Dev only like the page; not a
  `PlexCheckID`, so nothing goes to `plex-check.json`). **Requests, all GET, the session's own
  server and token (header only):** the sections and their movie/show listings through the
  session's `PlexLibrary`; `…/photo/:/transcode?width=4096&height=4096&minSize=0&upscale=0&url=…&format=jpg&quality=60`
  per item (plus a 4096 × 2304 `minSize=1` request for the first 20); `/library/metadata/{id}/arts`
  for the first 3 items. Two at a time behind screen requests; 5,000 items, 200 sections, 30 min
  from the start, 10 failures in a row, 50 refusals before any success; no retries. Bodies (≤ 4 MiB)
  are read for the header and dropped; nothing on disk; titles on screen only (cleaned, 120
  characters); logs carry counts, statuses and field names matching `[A-Za-z0-9_]{1,40}` (32 per
  list). **Session rule (approval 73):** start needs `PlexSessionController.resumesWithoutPicker`
  (new; `begin()` uses it, same decisions as before over 44 cases); a run and its results last
  while `leftWithoutGraceEnded` holds and the generation is unchanged; `open()` drops any audit.
  A 401 on `…/arts` alone doesn't end the session: one image request decides. **Rows are honest
  about what they know:** "Native size without upscaling: Yes (N of M came back smaller than the
  4096 box)" or "Unknown: every background filled the 4096 box"; never "No" without evidence
  (`…/arts` has no size field to compare with); listing rows say incomplete, capped or from this
  Mac's cache. **Security lows accepted:** the field-name channel (about 2.5 KB of alphanumerics
  per answer); PlexKit's `measure`/`probeArts` are public and compiled into Release (nothing
  calls them there); `PlexArtStore`'s `transport`, `credentials`, `send(maxBytes:)`, `gate` are
  `internal` now. **For D44 (security's rule):** gate the write on `resumesWithoutPicker`
  **at the moment of the write**, the user being the owner (`isAdmin`), the generation unchanged
  since the action was chosen, and a store neither invalidated nor latched on a 401; never
  `leftWithoutGraceEnded` or `currentAudit`. **Unverified:** the 2x-main-screen pass of the
  badge-fit test (argued from code); one full-suite run failed with 1 issue right after a
  rebuild and the next six passed (the failing test wasn't captured: if it recurs,
  `grep "recorded an issue"`). **👤 The real-server run** (Dev or Debug build): open Plex, pick
  the owner, Home; **within 60 s** Settings → System → Testing → Plex Check → 7. Art Audit →
  Select; press Up every few minutes (the screen saver ends the run; Back stops it); send back
  the right-hand rows only (never the list), or
  `log show … category == "PlexCheck" | grep 'art audit'`; repeat as a managed user. It fills
  the server's photo-transcoder cache.

- **2026-12-16, D43's answers from the real server (the user's run, Dev build 59, as the owner;
  the right-hand rows only).** 7 libraries, 1526 items (2 without a background), 1524 measured,
  0 failed, finished in 285 s; the listing came from this Mac's cache for 5 of 7 sections.
  **1033 of 1524 backgrounds (68 %) are under 2560 wide.** With `upscale=0` every answer came back
  smaller than the 4096 box (so those are native sizes, and no source is 4096 wide), and
  `minSize=1` gave the same size 20 of 20 times: **the server doesn't upscale either way.**
  `…/arts` answers 200 for the owner (3 of 3): entries under `Metadata`, 17 in the sample, fields
  `key`, `provider`, `ratingKey`, `selected`, `thumb` (`provider` missing in some). **It carries
  no size**, so a picker can only learn an alternative's size by measuring it (one transcoder
  request per alternative: about 17 per item). **For D44:** soft heroes are mostly the library's
  own art, not MMTVL's; at 1033 items a one-at-a-time picker is a long job, so D44's design
  should offer the worst ones first and measure alternatives on demand. **Still open:** the same
  run as a managed user (their status on `…/arts`), and the user's go for D44. The write request
  itself is **unverified** (not sent by the audit).

- **2026-12-16, feedback round 4 (the user at the TV, Dev build 59 on the mini, real server;
  16 notes).** Researched the same day by four read-only agents over `m18-plex` at `4cc8c83`;
  nothing was run against the server and nothing was measured, so every cause below is read
  from the code, and "likely" marks what a measurement (D48) has to confirm. Paths are under
  `MMTVL/Plex/` unless they start with `Packages/` (`PlexKit/` = `Packages/PlexKit/Sources/PlexKit/`).
  The mini is a `Mac16,10` with 16 GB (`sysctl hw.memsize`, read over SSH). Decision 35 holds the
  user's four answers. Steps **D48–D63**.
  1. **Posters reload on Back; library posters load after a library switch** ("I should never
     see delayed loading of artwork going forward or backwards"). Cause, certain: every screen
     has its own `PlexArtWindow` (Home `PlexModel.swift:658`, grid `:1742`, Recommended `:1735`,
     each item page `:1162`, Search `:1343`; 192 MiB each, `PlexSession.swift:157`), and a page
     that is covered gives all its bitmaps up: `syncPages()` (`PlexModel.swift:927-940`) →
     `PlexHomeModel.setCovered(true)` (`:232-252`), `LibraryModel.swift:1237-1249`,
     `PlexSearchModel.swift:476-485`, `PlexDetailModel.setActive(false)` (`:350-368`) all call
     `setWanted([])`, which drops every held image (`PlexKit/PlexArtWindow.swift:136`). The models
     stay alive but hold nothing; uncovering runs `updateArt(force: true)`: a disk read and an
     async decode per picture, so fills show. A library switch is worse: `syncLibraryPage`
     (`PlexModel.swift:1691-1748`) keeps the page only for the same `sectionKey` (`:1698`), else
     `libraryPage?.close()` (`:1705`); going to Home or Search closes it too (`:1692-1695`), and
     Search likewise (`:1300-1318`). The prewarm (D22) only puts the first 2 grid rows and 9 cards
     per Recommended row **on disk** (`Shared/PlexLibraryPrewarmer.swift:73,286-293,323-330`):
     nothing is decoded before a visit. A held bitmap does show on the first frame (the models
     read the window's dictionary in `body`: `PlexHomeModel.swift:609-620`, `LibraryModel.swift:313-319`),
     so keeping bitmaps is enough; no view change is needed. This was a deliberate rule (tests
     assert it: `PlexDetailModelTests.swift:1146-1182`, `PlexArtReadyTests.swift:429`,
     `PlexSearchModelTests.swift:733`, `PlexHomeModelTests.swift:438,461`), made to bound memory
     (D62 (4)); with 16 GB on the mini a session-wide limit of about 1 GiB is affordable. Also
     found: `PlexArtWarmer` is built (`PlexSession.swift:143`) and never fed (no `setKeys` call in
     `MMTVL/`): that is F1, not started, so nothing warms the whole library to disk yet.
     **D49, D50.**
  2. **A movie's background is slightly late when it opens.** Causes, certain: (a) a decoded
     background is handed to the page only when it is opened from Home's hero for that item
     (`PlexHomeModel.seed(for:)`, `:632-652`, `:644`); the grid (`LibraryModel.swift:334-342`)
     and Search (`PlexSearchModel.swift:568-577`) seed a poster only. (b) The dwell prefetch
     (`Shared/PlexItemPrefetcher.swift:45`, 400 ms) puts the 3840 × 2160 background on disk,
     never decoded (`:175-181`); the page then needs a decode (about 33 MB as a bitmap) and
     fades it in over 0.35 s (`Screens/Detail/DetailViewParts.swift:506`). (c) `openItem`
     cancels the prefetch first (`PlexModel.swift:696`), which can cancel a fetch that was
     nearly done; the page starts it again. (d) Home's hero follows the focus after 250 ms
     (item 5), so a quick Select finds no seed. **What can't be removed:** an item never seen
     before, selected within a quarter second of landing on it, has to be transcoded by the
     server; it shows the item's colours and fades. F1's library-wide warming shrinks that case
     to "new since the last idle hour". **D51.**
  3. **Tenet (4K): Trailers & Extras pictures very slow.** Extras come inside the page's own
     metadata call (`includeExtras=1`, `PlexKit/PlexBrowseAPI.swift:54-58,133`), at most 30
     (`Screens/Detail/DetailContent.swift:114,410`); each picture is the extra's `thumb` through
     `/photo/:/transcode` at 400 × 225 points (`PlexDetailModel.swift:1207-1208`). They are row 0
     for a movie and asked right after the background, poster and logo, so the client's order
     isn't the cause. Likely, **unverified** (needs the real server): the server fetches online
     extras' pictures from Plex's cloud at first request (the 2026-12-14 finding: every extra
     was an online one, `/services/iva/assets/…`; 24 of 229 had files); on a 4K page the 33 MB
     background and logo also take the first of the 8 fetch slots and 4 decode slots. Client
     faults, certain: the stand-in (D21) shows only **after** the thumb fails or is refused, up
     to `fetchTimeout = 30` s (`PlexKit/PlexArtStore.swift:68`; `needsFallback`,
     `PlexDetailModel.swift:1186-1190`); the dwell prefetch warms no extras thumb; each card
     fades over 0.35 s. **If the server is the slow part, MMTVL can hide the wait (the stand-in
     at once) and shorten it on later visits (the disk cache), not remove it on the first.**
     **D52.**
  4. **Stutter from Trailers & Extras to Related (Breaking Bad).** Nothing was measured; the
     code shows three costs on that exact move. (a) On a show the blocks are seasons, extras,
     related, cast, and `wantedCastKeys` (`PlexDetailModel.swift:1388-1397`) asks for the cast
     only when the cast block is focused or adjacent: Extras → Related is the move that first
     asks for up to 17 portraits (loads and decodes), and each decode that lands invalidates
     every view that read any image (one observed dictionary, `PlexKit/PlexArtWindow.swift:54`).
     (b) `PlexDetailContent.rows`, `extras`, `cast`, `blocks` are computed properties
     (`DetailContent.swift:383-442`) recomputed many times per card and per person on every move
     (`cardImage` / `cardShowsFallback` → `content.rows` twice, `PlexDetailModel.swift:1157-1176`;
     `personImage` → `content.cast`, `:1143-1152`: O(n²) `cleanText` over 40 people). (c) every
     card is a `.compositingGroup()` with a shadow drawn even when invisible
     (`Screens/Home/HomeViewParts.swift:314-405`, `Screens/Shell/ShellViewParts.swift:64-67`),
     the focus zoom re-lays the card out, and 250 ms after the move the focused card is asked
     again at its zoomed size (`:1228-1242`). No frame meter exists outside Grid Lab
     (`Lab/PlexGridLabFrameMeter.swift`). **D48 (measure), D55.**
  5. **Native Home: the hero changes late, after the row has slid.** Certain: `focusMoved()`
     (`Screens/Home/PlexHomeModel.swift:452-463`) waits `heroDwell = 250 ms` (`:88`) on every
     move, then the hero fades over 0.35 s (`PlexTokens.swift:128`); the row slide is 0.4 s
     (`HomeViewParts.swift:74`). So the slide runs 0–400 ms and the hero 250–600 ms; the hero's
     words (`HomeNativeView.swift:83-123`) swap at 250 ms with no animation. The wait was D11's
     own rule ("every press restarts the wait, so a held key never changes it mid-hold",
     `:449-451`), so that a held key doesn't decode a 33 MB picture per card. **The user's wish
     is right for single presses and the old reason still holds for held keys:** D53 changes the
     hero at once on a press that isn't a repeat and keeps the wait for repeats. The picture
     can only move with the slide if it is decoded already: D53 also keeps the four neighbours'
     backgrounds decoded. **D53.**
  6. **Back should return to the start of the row (the top of the grid) before the
     navigation.** Certain: rows and the grid never see Back. `PlexModel.handle`
     (`PlexModel.swift:356-479`) gives a root page Back only while a menu is open (`:394-405`;
     `takesBack`, `LibraryModel.swift:271`); otherwise `PlexShellModel.handle`
     (`Screens/Shell/PlexShellModel.swift:214-240`) pops or shows the navigation. Same code in
     both styles and both navigation layouts. This is decision 8 as answered on 2026-12-09
     ("Back shows the navigation in place at any scroll position"); the user now replaces it
     (decision 35). Reusable: `RowsFocus.focus(row:column:)` (`Shared/RowsFocus.swift:47`),
     `GridScroller.jump(index:at:)` (`Shared/GridFocus.swift:591`, the A–Z jump's), Search's own
     `takesBack` / `back()` pattern (`Screens/Search/PlexSearchModel.swift:191,208-216`).
     **D54.**
  7. **Native item page: the hero should slide up with the rows and the title shrink.**
     Certain: the hero block is a fixed frame that only fades (`.opacity(isScrolled ? 0 : 1)`,
     `Screens/Detail/NativeStyle/DetailNativeView.swift:64-66`), and the small title is a
     separate `PlexDetailCompactHeader` (`DetailViewParts.swift:805-827`) that fades in at
     (80, 60) (`DetailNativeView.swift:71-74`). The rows move by a manual offset
     (`PlexDetailBlocks`, `DetailViewParts.swift:1025-1057`) under `PlexDetailMotion.scroll`
     (`:432-434`, ease-out 0.2 s). No `matchedGeometryEffect` anywhere in `MMTVL/Plex`. The big
     title is a clear-logo **image** in a 720 × 144 box for movies and shows
     (`PlexDetailLogoTitle`, `:1344-1376`) and text at 120 otherwise; the header is text at 48:
     the shrink has to carry a logo. **D56.**
  8. **Classic: a hard line where the hero artwork ends** (Home / Recommended, decision 35).
     Cause, likely: Classic Home's backdrop is a fixed 1240 × 700 box at the top right
     (`HomeViewParts.swift:23`; `Screens/Home/PlexStyle/HomePlexView.swift:44-69`) with a 700-wide left scrim
     and a 320-high bottom scrim that end in flat `plexBackground`, drawn over a page that is a
     vertical gradient from `plexBackground` to the darker `plexBackgroundBottom`
     (`PlexRootView.swift:164-173`; Classic Dark #15171B → #0B0C0E, `Theme/PlexTokenValues.swift:34-35`):
     at y = 700 and down the box's left side a flat colour meets a darker one. A library's
     Recommended reuses the view (`Screens/Library/LibraryRecommendedView.swift:14-16`). Native's
     scrims run to the canvas edges: no seam. **D57.**
  9. **Library Recommended: no sign of more rows; the Native row sits too low.** Certain:
     Recommended is Home's layout pushed down 72 for the library header
     (`LibraryViewParts.swift:82`). Native, a focused poster row: anchor 562 + 72 = 634, art top
     706, art bottom 706 + 326 × 1.1 = 1064.6, caption from 1080.6: **off the 1080 canvas**
     (on Home itself the caption's second line, 1061.6–1093.6, is already partly cut). The next
     row starts at 1197.6 (invisible) and the row above rests at opacity 0
     (`PlexHomeGeometry.rowOpacity`, `HomeViewParts.swift:234-238`). Classic: the caption fits
     (941–1024, past the 1020 safe line) and 8–15 points of the next title show. No pen frame
     draws Recommended. **D58** (decision 35: a shorter hero, the rows peeking).
  10. **Search: the first poster is cut, uneven gaps, a hard right edge.** Certain: the results
     are clipped by their own frame (`Screens/Search/SearchViewParts.swift:263-264`), whose left
     edge is exactly the first card's x (inset 0; `SearchLayout.swift:114`) and whose right edge
     is canvas x = 1840, 80 short of the screen: so the focused first card's ring (4, or 6 in
     High Contrast, drawn outside the art, `HomeViewParts.swift:379-381`) and shadow are cut at
     the left, and the row ends in a line on the right. Home's and the item page's rows run to
     the screen edge. Gaps: a poster's slot is 220 for 160 of art, so 60 of empty slot adds to
     the 60 `groupGap` between groups (about 120 seen) against 92 between posters and 32 between
     episode cards; bands reserve the focused height, leaving 9–24 empty under unfocused cards
     on top of the 40 `bandGap`. Not confirmed: whether the user saw the ring cut or a card
     mid-slide; both go with an inset. **D59.**
  11. **Search: the caret looks a space away from the text.** Certain: `PlexSearchFieldView`'s
     inner `HStack(spacing: u(tokens.plexSpace16))` (`SearchViewParts.swift:287`): 16 between
     the text and the caret. Live TV's field uses 2 (`DesignSystem/OnScreenKeyboardView.swift:31-56`).
     The pen frame's gap (caret `OO5Ht`) wasn't read. **D59.**
  12. **A Trailer button; File Info in the ⋯ menu.** Buttons are `PlexDetailButton { play,
     playFromBeginning, watched, more }` (`DetailContent.swift:21-23,450-458`); "Play Trailer"
     is a ⋯ row (`:461-475`); `content.trailer` is the first extra of subtype "trailer", else
     the first extra (`:413-416`). **Nothing plays yet:** the request is stored and logged
     (`PlexModel.recordPlay`, `:708-714`) and no player exists until E2, for Play as well; the
     button is built now and plays when E2 lands. File Info: `Part.file` is in the answer the
     page already gets but is **deliberately not decoded** (`PlexKit/Models/PlexMedia.swift:4,94-96`),
     the detail cache stores the encoded item (`PlexKit/PlexCacheStore.swift:404`), a test
     keeps paths off the disk (`PlexCacheStoreTests/aPartsFilePathIsNeverStored`, `:332-349`)
     and L23 forbids logging a file name. Decision 35: owner only. Decoded today and usable:
     container, size, duration, bitrate, resolution, codecs and profiles, frame rate, per-stream
     codec, bit depth, colour fields, Dolby Vision fields, channels, language, titles
     (`PlexMedia.swift:8-240`); not decoded: stream width / height, sampling rate, level. The
     menu's rows are one line (`Screens/Shared/PlexMenuView.swift`); no pen frame for File Info.
     **D61.**
  13. **The same media chips on every hero.** The chips are `PlexDetailContent.badges`
     (`DetailContent.swift:369-380`: resolution, HDR, audio, CC), shown only on item pages.
     Home's Native hero has a resolution word from a second, different function
     (`HomeViewParts.swift:139-145,165-172`; no "2160"), Classic Home has none. HDR and the audio
     chip need Streams, which only `/library/metadata/{id}` carries: **a hub item can't give
     them**, so a title never focused before gets its chips a moment after the hero (a cached
     one at once). `PlexItemPrefetcher` already reads that metadata for the rested card and
     throws the result away. Whether hub items carry Media at all is **unverified**. **D62.**
  14. **Continue Watching should show posters.** Certain: `PlexHomeRow.shape` is landscape for
     Continue Watching (`Screens/Home/HomeContent.swift:114`); `cardKey`
     (`PlexHomeModel.swift:666-689`) picks an episode's still (`thumb`) or a movie's background.
     The rule is repeated in `Shared/PlexLibraryPrewarmer.swift:297-313` (a test pins the two
     together, `PlexLibraryPrewarmerTests.swift:308`). The progress bar is drawn only on
     landscape cards (`HomeViewParts.swift:356`). This reverses approval 53 ("episode cards show
     the still with a caption") and the frames `VnB0C` / `pO3vM`. Whether hub answers always
     carry `grandparentThumb` is **unverified** (the poster rule already falls back). Item
     pages' episode rows and Search's Episodes keep stills. **D60.**
  **Where the user's notes meet a limit (for the user's final call):** item 2's quick-Select
  case and item 3's first visit (the server's time); item 5's held key (the hero waits until
  release, on purpose); item 12's Trailer button does nothing visible until phase E; item 13's
  chips arrive after the hero on a first focus. Everything else is planned as asked.

## Pending approvals

| # | Date | Step | Question | Taken (recommended) | Alternatives | Effect if overridden | Approved? |
|---|---|---|---|---|---|---|---|
| 1 | 2026-12-09 | A1 | Check 4 (restrictions): how is a call that gave no answer, a 3xx or a 5xx recorded? | A fourth verdict, `failed`, beside `allowed` / `denied` / `absent`, with the raw status next to it | Fold it into `absent` (the plan's three verdicts) | A small change to the classifier and its test; a server error would then read as "absent" | Approved 2026-12-09 |
| 2 | 2026-12-09 | A6 | Native's progress track once the fill is the accent | Near-opaque dark (`#2C2C2EF2`; light grey in Native Light) with a 2-pt dark outline, in every Native mode including High Contrast, so bright accents stay ≥ 3:1 against the track on light art | The earlier 25 % white track (bright accents fall to 1.1–1.6:1 on light art); or a lighter track or hairline over video only | One token per mode; over very dark video the unplayed part is faint with the dark track (judge on the TV at C5) | Approved 2026-12-09 |
| 3 | 2026-12-10 | A2 | The Plex Check rework failed QA a fourth time (three routes can still read `proven` without evidence): go on or stop? | Stopped, uncommitted. Recommended: one last small change, making `hubsPromoted`, `hubsSection` and `related` leak-or-`noControl` only (they can show a leak, never prove), then one QA pass and the user's rerun | Run check 4 as it is and ignore those three routes' `proven`; or commit as is with the limit written down | The proof then rests on metadata, the section listings, art, the file and the show routes, which is where a filter either holds or doesn't | Option 1 chosen by the user 2026-12-10; done |
| 4 | 2026-12-10 | A2 | Q44: check 4 proved the filter on 10–12 routes but the photo transcoder served a hidden show's poster and episode thumb on a second run: do Home users go ahead (D64)? | Go ahead, with a rule that the client builds image requests only from metadata the current user's own token returned (it already can't learn a hidden item's path any other way), and the artwork cache stays per user (L-level rule already planned) | No Home users in M18; or a client-side block list as a second layer | Go ahead: no change to B6 / C3; the limit is written into D64 and the README | Approved 2026-12-10: Home users go ahead |
| 5 | 2026-12-10 | B1 | Five of MPVKit's prebuilt frameworks (gmp, gnutls, Libcrypto, Libdovi, Libluajit) keep GitHub CI paths (`/Users/runner/…`: assert and panic strings, OpenSSL's built-in directories, LuaJIT's search path) after `strip -S`; the plan's `check.sh` was to fail on any `/Users/` | `check.sh` allows exactly those prefixes in the named frameworks, counts them, and fails on anything else (nothing is from this Mac) | Rebuild those libraries from source here (much larger; libdovi needs a Rust toolchain) | A new B1 round and a new release of `mmtvl-mpv`; MMTVL re-pins | Approved 2026-12-10 |
| 6 | 2026-12-10 | B1 | The guard refuses `git checkout` for implementers: how does `build.sh` get its source trees? | `git fetch` by sha into a bare repo, the sha verified, the tree written with `git archive` (export rules overridden); mpv's version string then comes from a small patch (`v0.42.0-dev-gfada47d15-mmtvl`), FFmpeg's reads "9.1" | A checkout in the script (needs the guard relaxed) | A recipe change and a rebuild; the binaries' version strings change | Approved 2026-12-10 |
| 7 | 2026-12-10 | B1 | `Libavcodec.xcframework.zip` differs between two clean runs (four FFV1 Vulkan decode shader objects: glslang's SPIR-V output varies); the other 38 assets are identical | Accepted as the listed difference (the step allows it; MMTVL never uses those shaders); the README says so | Build FFmpeg with `--disable-hwaccel=ffv1_vulkan` so every asset is reproducible | A configuration change, a rebuild and a new release | Approved 2026-12-10 |
| 8 | 2026-12-10 | B1 | The licence of `mmtvl-mpv`'s own scripts | MIT, "the mmtvl-mpv contributors", no person named (MMTVL is MIT) | Another licence or holder line | One file, before or after publishing | Approved 2026-12-10 |
| 9 | 2026-12-10 | B1 | 20 of the 29 frameworks (the TLS stack included) are MPVKit CI's prebuilt binaries, pinned by SHA-256, not rebuilt or verifiable here: publish and link them? | Yes: the same trust MMTVL already places in MPVKit 1.0.0 today; the README says so plainly | Build all 29 from source (a much larger B1; Rust for libdovi) | A new build recipe and release; MMTVL re-pins | Approved 2026-12-10 |
| 10 | 2026-12-10 | B6 | Plex Home over v1 XML or v2 JSON (A2 verified both)? | v2 JSON for the list, the switch (by `uuid`) and the exchange: one reader, no XML parser | v1 XML with `XMLParser`, as the step first described | `PlexHomeAPI`'s builders and decoders change; `PlexHome`'s API doesn't | Approved 2026-12-10 |
| 11 | 2026-12-10 | B6 | `PlexCredentials` in the outline holds `userID` and `serverToken`, but L12 keeps the user's plex.tv token too | `PlexCredentials` also carries `userToken` (redacted like the server token) | A separate result type; or drop `plex-current-user-token` from L12 | A small type change in B6 and its users (C3) | Approved 2026-12-10 |
| 12 | 2026-12-10 | B1 / B2 | `v0.43.0-dev.1` doesn't link (Libdovi); the fix is built and checked locally: publish `v0.43.0-dev.2`? | **Not done** (decision 13 covered dev.1 only). Recommended: yes, once round 4 passes QA: commit, push `master`, tag, release through the release agent, read back, then B3 re-pins | Wait; or rebuild Libdovi from source (Rust toolchain) | B3 stays blocked until a linkable release exists | Approved 2026-12-10 |
| 13 | 2026-12-10 | B2 | Say on dev.1's release page that it doesn't link and is superseded? | **Not done.** Recommended: yes, one line in its notes when dev.2 exists (never delete or move the tag) | Leave it; or delete the release (not recommended: the tag is published) | A release-notes edit only | Approved 2026-12-10 |
| 14 | 2026-12-10 | B9 | L27 says never transcode "2160p Dolby Vision or HDR": does that mean any HDR, or 2160p with HDR or DV? | 2160p **and** (HDR10, HLG or DV): a 1080p HDR file may still be converted (M17 measured only 4K DV failing, at 0.83×) | Never transcode any HDR or DV file | One condition in `PlexPlaybackPlanner` and its test | Approved 2026-12-10 |
| 15 | 2026-12-10 | B9 | An item split across several files (parts) | Plays its first part only (`partCount` is exposed; `selectStreams` changes that part only) | Play the parts in order (more work in E2: a playlist, resume and timeline across parts) | New scope in E2 | Approved 2026-12-10 |
| 16 | 2026-12-10 | B9 | The planner's choices the plan doesn't spell out | Default transcode 1080p 8 Mb/s (M17's measurement); the user's quality pick and two failed direct plays come before the server's decision; a decision of 1000 is trusted for a codec outside the table; an unknown codec inside 2160p HDR/DV plays directly (`transcodeNotOffered`); an embedded subtitle is burned in only in a transcode | Other defaults (e.g. 720p 4 Mb/s; ask the server first) | Constants and order in `PlexPlaybackPlanner` | Approved 2026-12-10 |
| 17 | 2026-12-10 | B9 / E1 | mpv re-fetches transcode playlists itself, so PlexKit's origin check can't bind what mpv loads (security high, a shared server could send mpv, with the token, to another host) | **Recorded as a requirement for E1, not built:** transcodes go through a loopback relay in the style of `HLSRelay`, which holds the token and checks every playlist; mpv gets no token for a transcode | Transcode only on servers the user owns; or accept it for 1.5.0 with the limit written down | E1 gains a relay (about the size of the Live TV one's Plex-specific part); without it the high stays open | Approved 2026-12-10 |
| 18 | 2026-12-10 | B (review) / C3 | L12 keeps `currentUserID` in `plex.json` and the user's tokens in the Keychain: they can drift apart (the Dev sync copies one and not the other; a crash between the writes) | **Recorded for C3, not built:** the user's id is stored in the same Keychain item as the two tokens (one JSON value); `plex.json` keeps no user id that is trusted | Keep L12 and confirm the id with `plex.tv/api/v2/user` at each launch (a network call before any cached screen) | L12's table and C3's restore change; nothing built yet depends on it | Approved 2026-12-10 |
| 19 | 2026-12-10 | B3 / F5 | MMTVL becomes Apple silicon only, but the Sparkle feed doesn't say so: an Intel Mac on a public release with automatic updates would install 1.5.0 and fail to launch | **Not built; for F5.** Recommended: `make-appcast.sh` emits Sparkle's arm64 hardware requirement if 2.10.1 supports one (**unverified**: check Sparkle's appcast documentation), with a `test_make_appcast.sh` case; and the 1.5.0 notes and README say Apple silicon only either way | Notes and README only; or keep a last universal release line for Intel | A script change and a test before F5's release | |
| 20 | 2026-12-10 | C2 | 24 approved pen values fall under C2's contrast floor: the error colour `plexError` (3.26–4.45 against 4.5 on `plexSurface` in Classic Dark, Cobalt, Emerald, Violet and Native Cobalt, Emerald, Violet; 4.27 / 4.29 on `plexBackgroundBottom` in the Light themes; 6.16 against 7 on every background in High Contrast, both styles) and Classic Emerald's `plexTextTertiary` on `plexSurface` (4.07) | Kept as drawn; the test lists each as a known exception pinned to its measured ratio (it fails if a value changes or starts passing) | A designer pass on `design/plex.pen` and the reference to lift them (e.g. a lighter error red per theme; pure-contrast error colour in High Contrast) | A pen and reference change, regenerated `PlexTokenValues.swift`, the exceptions removed | **Approved 2026-12-11** |
| 21 | 2026-12-10 | C2 | Theme behaviour the plan doesn't state | The font is the system face (SF Pro) in both styles; an Accent swatch sets accent, focus fill, focus ring, progress fill and selected mark (badge, selected tab and selected stroke only where the preset drew them in its accent), with focus text black or white by contrast; High Contrast ignores the swatch; Panels "automatic" is Solid in Classic and MMTVL's `glassStyle` in Native; defaults Background Art Behind, Poster Size Medium (7), Titles Under Focused Item | Bundle Source Sans 3 (the face the Classic frames were drawn in; needs a licence entry); Classic follows `glassStyle` too; Background default Tinted | Small changes in `Plex/Theme/` and their tests | **Approved 2026-12-11** |
| 22 | 2026-12-10 | C2 | `plexGlassRim` (one value, drawn only on the Options frame's step samples) isn't clearly covered by the reference's "no Swift token" rules | No Swift token (read as part of the glass-step picture); `plexGlassRimTop` / `Middle` / `Bottom` are kept | Add it as a 123rd token | One property and the test's name list | **Approved 2026-12-11** |
| 23 | 2026-12-10 | C1 | A shelf card on a PIN-protected Plex tile: the PIN flow carries only the tile id, so after the PIN the client opens at its home, not at the card's item | Kept for C1 (the implementer's recommendation); to be revisited at E6, which rewires the shelf | Carry the target through `.pin(.openTile)` now | A small router change and a test | **Approved 2026-12-11** |
| 24 | 2026-12-10 | C1 / D1 | L20 and C1's tests say Back at the client's root leaves to MMTVL's home; decision 8 (A4) says Back never leaves the client, only Home does | C1 is built as its step says (a fresh Back leaves, a held one doesn't); **D1 follows decision 8** (the later answer) and changes `PlexModel.handle(.back)` and its tests | Change it now in C3 / C4; or keep L20 | Until D1, Back at a placeholder root leaves; at C5's sitting that is what the TV shows | **Approved 2026-12-11** |
| 25 | 2026-12-11 | C3 | A 403 / 404 on the Home's user list opened the admin's session with no picker (security medium). The fix needs a positive "no Home" from plex.tv | Fail closed: enter without a picker only when `/api/v2/user` has `home == false`, or `homeSize` 0…1 with `home` absent; anything else shows "Can't load who's watching." **The field names are unverified** (check at C5 with a signed-in `GET /api/v2/user`) | Keep the old behaviour (any 403 / 404 = no Home); or always show a one-card picker | If the names are wrong, an account without a Home can't open the client until fixed; your Home is unaffected (its list answers 200) | **Approved 2026-12-11** |
| 26 | 2026-12-11 | C3 | MMTVL's launcher PIN is now the boundary for leaving a kids account, but every launcher PIN screen allowed 5 guesses per 60 s, in memory only (security medium) | One escalating lockout for the launcher PIN, shared by every PIN screen (Settings, PIN tiles, Exit to Desktop, the power menu, quit) and the Plex backstop: 5 wrong → 60 s, doubling per further run of 5, at most 24 h, kept in `pin-lockout.json` across a relaunch; a right PIN, turning the PIN off, or deleting the PIN item (at the next launch) clears it | Keep the flat 60 s lockout outside Plex and escalate only at the backstop (leaves the Settings tile as the way in) | Changes how MMTVL's existing PIN screens lock after the 5th wrong try of a second run; one file added | **Approved 2026-12-11** |
| 27 | 2026-12-11 | C3 | Who's-watching behaviour the plan doesn't state | As listed under C3's entry in *Deviations* ("Decided by the code"): avatars from plex.tv's hosts only; one-user skip only for the admin; first focus; 24-character titles; a 401 shows the picker; pages come back inside the grace; Plex PIN locks escalate to 24 h | Each can change on its own | Small model changes and tests | **Approved 2026-12-11** |
| 28 | 2026-12-11 | C3 | Plex left open through the screen saver, a wake or display sleep stays on the same user (the grace only governs reopening) | Left as built (L10 speaks of opening Plex) | Show the picker again when the screen saver ends or the displays wake while Plex is open | A hook in `PlexSessionController` and a test; a parent who left Plex open would be asked again after the saver | **Approved 2026-12-11** |
| 29 | 2026-12-11 | C3 | The picker and PIN views differ from the frames in wording, initials (two letters), the missing artwork-colour layer, 16 literal sizes and the 7+ users row | Kept as built; judged by eye at C5 | A designer round: pen variables for the sizes, the pen's wording (tries left, "Other profiles still work"), one-letter initials | View and model text changes; new pen variables and tokens | **Approved 2026-12-11** |
| 30 | 2026-12-11 | C3 | Production (`plexClient` = `htpc`) now writes three small default files at launch: `pin-lockout.json`, `plex-pin-lockouts.json`, `plex-users.json` | Left as built (the app's other JSON files are seeded the same way) | Create them only at the first write | A lazy-create path in three stores | **Approved 2026-12-11** |
| 31 | 2026-12-11 | C4 | How a held key's release is inferred in scroll modes 2 and 3 (screens get no key-up) | 2.5 × the longer of the last two repeat intervals, 0.2–1.25 s, and 0.75 s after a single repeat: smooth at any repeat rate, but a remote hold released just after its first repeat glides on for 0.75 s (up to 6.75 rows at 9 rows/s) | A shorter first-repeat wait (favours the remote, one stutter at the start of a slow keyboard's hold); or carry the input source in the command so the remote gets its own wait | Constants in `GridScrollMode`; judged at C5 with the Lab | **Approved 2026-12-11** |
| 32 | 2026-12-11 | C4 | Grid Lab choices the plan doesn't state | Two record lines per run (one per held key); Menu cycles mode and speed together (7 entries); a held Channel key glides a page per step; the scripted hold wraps to the top at the last row; poster size from the user's Appearance (no key in the Lab) | One line per run; Channel at the same rows/s as Down; a Lab key for poster size | Small changes in `Plex/Lab/` | **Approved 2026-12-11** |
| 33 | 2026-12-11 | C5 (sitting 1) | The 8.5 s antenna → playlist start is a stalled resolve, in production's code too. Fix it now, on the M18 branch? | **Fixed**: a load waits at most 1.5 s for the resolve, then loads through the relay (QA and security review passed) | Leave it for its own milestone; a fresh URLSession after 30 s idle instead | Revert one commit; the stall stays | **Approved 2026-12-11** |
| 34 | 2026-12-11 | D1 | The order of Classic's rail (the plan doesn't give it) | Search, Home, the libraries, Appearance, Switch User; D2's designer checks it against frames `h4lyWF` / `Jfo5H` and changes the one list if the frames differ | The user's avatar at the top of the rail standing for Switch User | One list in `PlexShellContent.entries(for:)` and its tests | Overridden: the avatar at the top of the rail stands for Switch User → D15 (2026-12-12) |
| 35 | 2026-12-11 | D1 | A section that hasn't been counted yet | It shows in the navigation until its count arrives, so an empty one appears briefly and then goes (focus is kept or moves to Home) | Hide a section until it is counted (a slow server leaves the navigation without libraries meanwhile) | A filter in `PlexShellContent` and a test | Approved (2026-12-12) |
| 36 | 2026-12-11 | D1 | Search and Appearance chosen from the navigation | They are root pages: Back on them shows the navigation, as on Home and a library. The Who's-watching picker shown when the client opens keeps its Back to MMTVL's home (decision 8 speaks of the client's own pages) | Back on Search / Appearance returns to the page they were opened from; Back on the opening picker does nothing | Small changes in `PlexShellModel` / `PlexModel` and their tests | Approved (2026-12-12) |
| 37 | 2026-12-11 | D2 | The shell's views differ from the frames in icons (SF Symbols, not Lucide; no kids-library glyph), initials (two letters), 18 sizes and shadows that have no pen variable, and Native Top's scrim in place of a dim | Kept as built (as approval 29 for the picker); judged by eye on the dev Mac or at the next Dev build | A designer round: pen variables for the sizes and shadows, a kids-library icon rule, one-letter initials | View constants, new pen variables and tokens | Overridden: a designer round; a kids library uses the movie glyph → D15 (2026-12-12) |
| 38 | 2026-12-11 | D3 | Home's behaviour the plan and frames don't settle | Native's second hero button is **More Info** (opens the item's page) where the frame draws Watchlist (out of scope in M18); the hero features the first 5 items of the first Recently Added row (Continue Watching is already the first row below it); Play from Beginning is offered only for an item with a position; an item in progress offers both Mark as Watched and Mark as Unwatched; a request to focus Play is lost when the client closes, the 60 s grace included | One Play button only, or Play from Beginning as the second; feature Continue Watching in the hero; always offer Play from Beginning | Constants and a few lines in `HomeContent` / `HomeNativeModel` and their tests | Approved (2026-12-12) |
| 39 | 2026-12-11 | D5 | Decision 24: the grid rule built before it is judged | The standard scroll is mode 2 at 4 rows/s, margin 2; zoom and scroll are one motion; the focus scale is 1.15 (a Swift constant, `GridFocusMotion.focusScale`, until a grid-only pen variable exists), with 1.1 / 1.15 / 1.2 on Fast Forward in the Lab; D6's grid uses the same rule | Another scale, speed or margin; a pen variable for the scale now | Constants in `GridFocus.swift`; the Lab and the library follow | Approved (2026-12-12) |
| 40 | 2026-12-11 | D5 | A library's listing is read whole | At first open the whole listing is read in order, 200 a page (5,000 items: 25 requests, about 5–15 MB decoded, an estimate), shown only when complete, then served from the cache (a one-item probe after 60 s, a full re-read only when the library changed or every 6 h); only art is windowed. Kept: B7's "nothing partial is stored" rule | Pages nearest the focus first, with a sparse listing and placeholders: a change to PlexKit's listing contract (a new plan item); worth it only if a library over about 20,000 items opens slowly on the mini | None now; a later step in PlexKit, the content and the model | Approved (2026-12-12) |
| 41 | 2026-12-11 | D5 | Library behaviour the plan doesn't settle | Mark as Watched / Unwatched scrobbles directly from the page until E2; a library reopened within the grace is rebuilt with the focus at the top (its sort and filters are kept); the wheel moves a row a notch, at most 10 a call | Keep the page and its focus through the grace | Small changes in `PlexModel.syncLibraryPage` | Approved (2026-12-12) |
| 42 | 2026-12-11 | D4 | Home's views differ from the frames | More Info sits in the Watchlist button's place; the item menu is centred on the screen (the frame puts its top at y 300); Native's Home posters are its Medium size, 217 × 326 (the frame draws Large, 260 × 390); the hero's title is the item's title in the system face (no clear logo yet); rows leave room for a caption under every card (the next row starts about 15 points higher); text blocks sit about 25 points tighter (system face line heights); no clock; SF Symbols for Mark as Unwatched, Go to Show and Try Again; about 30 sizes and shadows without a pen variable are constants in `PlexHomeMetrics` / `PlexMenuMetrics` | Native's Home posters follow Poster Size or the frame's Large (a model geometry change); the menu anchored by the card; a clock in the shell; pen variables for the constants | View constants; the poster size needs the model's art geometry too | Approved (2026-12-12) |
| 43 | 2026-12-11 | D6 | The library's views differ from the frames | The focus zoom is 1.15 (the Lab answer; the frames draw 1.05 / 1.1) and the grid's top is 200 (frames: 190); menu words are the model's ("All", "Ascending" / "Descending"; frames: "Any", "A to Z"); the empty state has no Clear Filters / Change Filters buttons (the header's Filter keeps the focus); the item menu is centred; Classic's rail isn't dimmed under a menu; an open header button's label uses the selected-tab text colour; Art Behind shows blur colours, not art; about 35 sizes without a pen variable are constants in `PlexLibraryMetrics` | Follow the frames' zoom and top (against the Lab answer); add the empty state's buttons (a model area); request background art for Art Behind; pen variables for the constants | View constants; the buttons and the art need small model changes | Overridden: focus zoom 1.2; each library gets Recommended (Continue Watching, Recently Added, New Releases in that library) → D16; the rest approved (2026-12-12) |
| 44 | 2026-12-11 | D7 | Item pages' behaviour the plan and frames don't settle | Play Trailer is a row in the More menu (the frames draw no Trailer button); cast and crew are shown with initials, never focusable, and their pictures are never requested (they are on another host, L6); a season page opens on its on-deck episode's card (the frames `MKDKT`, `ENu6H`), other pages on Play; Native's season tabs switch on Select (replacing the page); the chosen version lives on the page and in the play request only; a card's menu is Home's, extras have none; opening an item from MMTVL's home-screen card doesn't force Play | A Trailer button; cast pictures through the server's own transcoder if it can fetch them (unverified); every page opens on Play; tabs switch on focus; remember the version per user | Constants and a few lines in `DetailContent` / `PlexDetailModel` and their tests | Approved (2026-12-12) |
| 45 | 2026-12-11 | D8 | Item pages' views where they differ from the frames | Native's title is text in the token font where the frames draw a clear logo (it narrows while a popover is open); cast circles show initials with the name over the role (the frames: a coloured circle and the role only); the card menu's title keeps Home's wording ("S1 E1 · …", the frame `rFNa9`: "E7 · …"); the version picker's footer says the choice is used when it plays from this page (the frame: "the next time it plays"), since the version isn't remembered; show pages draw the position bar; ~45 sizes without a pen variable are in `PlexDetailMetrics` with frame ids | Fetch and draw the clear logo (a new art kind); role only; the frame's wording; remember the version per user; pen variables for the metrics | Views and metrics only, except the logo (PlexKit art) and the remembered version (prefs) | Overridden: fetch clear logos; cast pictures if the server can fetch them → D17; the rest approved (2026-12-12) |
| 46 | 2026-12-11 | D9 | Where the phone's text goes in the Plex client (L22 says only "while the Plex screen is open") | It types into Search when Search is the page on top; from Home with nothing over it, it opens Search and types; on a library, an item page, a covered Search, or with a menu or the navigation showing it is dropped and the phone says there is nothing to type into: phone text never costs the user's place. Return opens the first result | Phone text opens Search from anywhere, stacked over the current page so Back returns to it; or also from a library root | `PlexModel.acceptsText` / `typeText` and their tests | Approved (2026-12-12) |
| 47 | 2026-12-11 | D9 | Search where the plan or frames leave it open or differ | The no-results heading is "No Results" (the frame `SxQjU`: "No results for “qzx”"); Menu on a result does nothing; Search isn't kept through the close grace; a new answer resets the results' focus; the query field has no inner padding (as the pen draws it; it looks unintended); the no-results icon is a plain magnifying glass (no SF Symbol for the frame's); a focused card's caption sits under the grown card; Native's art tint shows only while a result is focused (the frames tint every state); Native posters at rest have no glass rim; Plex has its own keyboard view (Live TV's uses MMTVL's `Theme`); key 96×80 and field height 84 have no pen variable | The frame's heading with the query; Home's item menu on results; keep the page through the grace; padding `plexSpace24` and an updated frame; a tint from the last focused result | Views, metrics and a few model lines | Overridden: Search also takes a real keyboard's typing → D18; the rest approved (2026-12-12) |
| 48 | 2026-12-11 | D10 | How Appearance applies and where it differs from L17 and the frames | A style change stays on Appearance and rebuilds the client under it (L17: "rebuilds the client at its home"); Theme and Accent preview on focus and save on Select, the other rows save on each press; re-selecting the chosen accent returns to the theme's own; the description band stays while a grid is open; a check marks the saved preset and a ring the saved accent; the focused preset's ring and every preset's swatch bar use the current accent (the frames: cyan, and each preset's own accent); a theme change switches at once (no fade); the preview block shows a 0.35 art tint and the focused sample card's title; ~60 sizes without a pen variable are in `PlexAppearanceMetrics` | Go Home after a style change; save on focus; a 13th "Theme's Own" accent cell; the frames' band, ring and swatch colours; a cross-fade | Views and a few model lines | Overridden: the preview shows the real library when connected, plain views when not → D19; the rest approved (2026-12-12) |
| 49 | 2026-12-11 | D10 | Settings → Plex and Clear Plex Cache | Clear Plex Cache also closes the Plex client and ends the session (the next open asks who's watching), keeping the account and every user's Appearance; Audio Output, Advanced Picture and Clear Plex Cache show when signed out too; Home shows only when signed in; Advanced Picture's values are stored for the player (phase E) and do nothing yet; sign-out now leaves stray directories and other users' files under cache names alone | Clear only the art and subtitles and keep the session; hide the rows when signed out; hide Advanced Picture until phase E | `PlexSessionController.clearCache`, Settings rows | Approved (2026-12-12) |
| 50 | 2026-12-12 | D (security fix) | Bounds on numbers the server supplies | Counts clamp to 0…10,000,000; durations and offsets to 0…7 days; file sizes to 1 PiB; dimensions to 100,000; a year outside 1…9999, an episode or season number over 100,000, more than 64 channels and marker times outside 0…7 days read as none; a jump list keeps 64 entries of at most 8 UTF-16 units | Other limits (e.g. a larger count for a very large library: the listing itself is already capped by `maxListingItems`) | Constants in `PlexFields.swift` and their tests | Approved (2026-12-12) |
| 51 | 2026-12-12 | D11 | Native Home without hero buttons | The hero has no Play / More Info and no pages: Home opens on the first card; Select opens, Play/Pause plays, Menu has the rest | Keep the two buttons as a focus stop above the rows | `HomeNativeModel`, the hero view | Approved (2026-12-12) |
| 52 | 2026-12-12 | D11 | Where the focused row sits, and the hero art's size | The focused row sits under the hero's words (fixed anchor); the hero art is asked for at 1920 px wide (it is drawn dimmed under scrims; a 4K one is 33 MB of the 96 MiB window) | Row at the safe top; art at the screen's pixels | One constant each | |
| 53 | 2026-12-12 | D11 | The merged Continue Watching row | In-progress items in the server's order, then next-up episodes; one entry per show (the in-progress one wins); at most 30; episode cards show the still with a caption | Order by last viewed; show art on episode cards | `HomeContent.rows` | |
| 54 | 2026-12-12 | D12–D14 | Grid and art details | Edge scrolling replaces the pinned row as the standard (the old rule stays in the Lab); settle ≥ 0.25 s; Select on a cast member does nothing yet; item pages are seeded by the card (no shared PlexKit cache until F1 measures) | Shorter or longer eases; a filmography search; a shared decoded cache | Constants; D14's seed | |
| 55 | 2026-12-12 | D11 | Home details | Classic's backdrop also waits the 250 ms rest (its text follows at once); two in-progress episodes of one show give one card; the slide, rest and hero art width are code constants until the pen file has variables for them | Classic unchanged; both episodes shown; a designer step adds the tokens | `PlexHomeModel`, `HomeContent`, `design/plex.pen` | |
| 56 | 2026-12-12 | D12 | Grid details | A jump-list jump puts the letter's row at the top; Channel Up/Down move a page with the focus keeping its place; a settle is capped at 0.6 s | Least-scroll jump; the literal edge rule after paging; no cap (up to ~1.1 s at 4 rows/s) | `GridFocus.swift` constants | |
| 57 | 2026-12-12 | D14 | Art details | A page opened from Home's hero keeps that picture for the visit (an episode shows its show's art); fetch-ahead after 400 ms on Home, library and Search cards only; Search's focused card gets no drawn-size art; an oversize background is scaled to 4096 px | The episode's own art after a swap; fetch-ahead on item pages' rows too; drawn-size art in Search | `PlexDetailModel`, `PlexItemPrefetcher` constants | |
| 58 | 2026-12-12 | D18 | Keyboard typing in Plex Search | Only on Search itself (keys never open Search from Home); Delete deletes while the query has text, else Back; Space types while the query has text and focus is on the keyboard side, else its binding; Delete with a result focused still deletes; a key on a dimmed screen only wakes it; Live TV's search not included | Space always types; Delete only on the keyboard side; the same typing in Live TV's search (about 30 lines and tests) | `KeyTyping.decide`, `PlexModel.spaceTypesInQuery` | |
| 59 | 2026-12-12 | D17 | Logos and cast pictures | Logos on Native movie, show and season pages only (Classic and episode pages keep text; Home's hero not yet); cast pictures only from `metadata-static.plex.tv`, `image.tmdb.org`, `artworks.thetvdb.com`, others show initials and are counted in the log; **unverified** on a real server: that the transcoder fetches an absolute `url=`, that `format=png` keeps transparency, and whether the server forwards the token to the picture host | Logos in Classic, on Home's hero, the show's logo over an episode title; more hosts (named from the log's count on the real server); no cast pictures at all | `PlexKeys.remoteImageHosts`, `PlexDetailContent.logoPath` | |
| 60 | 2026-12-12 | D19 | Appearance's preview | The first 4 distinct items of Home's rows, the second focused; fewer held items show fewer cards; plain views draw faint bars for words; Tinted by Art uses the item's blur colours at full art opacity when live (0.35 when plain); a style change shows plain for a moment while Home rebuilds | Neutral words ("Title") in plain views; pad to 4 cards; 0.35 in both; hold the items through a rebuild | `PlexAppearancePreviewSource`, the preview views | |
| 61 | 2026-12-12 | D16 | Recommended and the 1.2 zoom | Tabs "Recommended" and "Library" at the left of the library header (Select switches, Down enters); a library opens on Recommended, on the tab last chosen for it in the session, and on the grid when Recommended is empty or fails (its tabs then go); Sort, Filter and A–Z on the Library tab only; row titles "Continue Watching", "Recently Added", "New Releases"; TV hub identifiers (`tv.inprogress`, `tv.ondeck`, `tv.recentlyadded`, `tv.recentlyaired`, `tv.recentlyreleased`) are **unverified** (check `GET /hubs/sections/<show section>` on the real server). The grid leaves room for the zoomed poster and its title: **Large posters have one full row in both styles (two before), so every Down scrolls the page**; Small and Medium keep two | Open on the grid; switch tabs on focus; remember the tab in prefs; for Large: a smaller zoom, or let the focused title sit over the row gap (Classic Large gets two rows back, Native Large doesn't) | `LibraryModel.Tab`, `PlexHomeContent.libraryRowKind`, `LibraryLayout.focusRoom` | |
| 62 | 2026-12-14 | D21 | The extras' stand-in card | The item's own backdrop at 0.5 opacity over the page's blur colours with a `play.fill` glyph (44 pt), on extras whose thumb was refused, failed or is missing; no pen frame draws it | No glyph (the dimmed backdrop alone); a designer settles both in the pen | Two constants in `PlexDetailMetrics` and one view branch | |
| 63 | 2026-12-14 | D21 | The art log line's coverage | It counts only what the art window wants when it fires (extras, related, cast); rows warmed to disk aren't counted, so Related can read `0/0` with the focus on Play | `PlexItemPrefetcher.warm` returns its results and the line adds "on disk n/m" | A wider edit to a helper D22 also uses | |
| 64 | 2026-12-14 | D22 | The library prewarm's details | The listing warmed is the user's saved sort and filters for that library (what the page asks at open), default when none; only counted, non-empty libraries; 15 minutes kept per library; closing the client cancels a run | Always the default sort with no filters, as the step's text says (then a user with a saved sort gets no benefit) | One line in `PlexModel.prewarmPlan` | |
| 65 | 2026-12-14 | D23 | Classic's facts row is wider than its column on some real movies | The badges keep their width and the genres truncate with "…" (`layoutPriority(1)`) | Show at most two genres in Classic; a shorter chip in Classic ("Atmos 7.1"); accept the squeeze | One line in `DetailPlexView.facts` and one test | |
| 66 | 2026-12-14 | D24 | Soft text when the canvas is magnified: the override and both fallbacks failed | Keep item 1's plumbing behind a switch that is off by default (`-canvasNativeText YES`, Debug and Dev only); stop, as the step says. Sharp text on a display wider than the canvas would need a real-size layout, outside M18 | Remove the dead override and its source test; plan a real-size layout as its own milestone; `.drawingGroup()` on the canvas (untested, flattens content) | None on the TV (canvas scale 1); the dev Mac's full screen looks as before | |
| 67 | D31: the layout test's tolerance | Per edge, for every layer: 2 % of the layer's size on that axis (5 % vertically for text and symbols) + one canvas unit + 1 pt, with the layer trees required to correspond in count and kind. The plan's 0.01 pt for non-text layers is unreachable: anything laid out after text moves by a point or two when the text is real size (the PIN slots sit 1 pt lower; the keypad's glass is 342 × 616 magnified, 339 × 620 real). Bitmap tests draw panels solid, since Liquid Glass renders blank offscreen | Keep 0.01 pt and exempt layers by hand (brittle); or the bitmap-downsample fallback | A missed conversion of about 3 canvas units or less, a stroke width or a radius isn't caught by the layout test, only by the source scan (`CanvasLengthSourceTests`) and by eye |
| 68 | D31's test fixes: an injected sign-in wait in `RemoteServer` | `RemoteServer.init(signInWait:)`: optional, internal, nil in the app (its one call site passes nothing); when a test gives it, it replaces the sign-in timeout's `Task.sleep`. Needed to prove "closed when the timeout ends, not before" without real seconds. Security review: nothing at medium or above | Test-only waits (then promptness can only be checked loosely under load) | Reverting means the socket tests race the wall clock again |
| 69 | The Plex cache's listing test no longer has a 50 ms bound | `PlexCacheStoreTests/fiveThousandCachedItemsListQuickly()` compares the cost per item at 5,000 and at 500, timed together (limit 2.5×; linear code 0.55×, the slow join order 5.1×). It still catches a quadratic listing; it no longer catches a constant slowdown such as serial decoding (~2×) | A PlexKit seam that reports whether decoding ran in parallel (an app change); or the wall-clock bound back (flaky under the suite's load) | Overriding means a small PlexKit change plus a test |
| 70 | D33: YouTube's failure page gets its own canvas family | A new `CanvasFamily.youTube` (migrated) and a `CanvasHost` around the failure page only; the web view stays outside, window-size. YouTube was never under the main canvas host, so `.launcher` isn't turned on for Home or Live TV. On purpose: at scale 2 the page's text is now twice the points (it was half size); the TV (scale 1) is byte-equal | Mapping YouTube to `.launcher` and waiting for D34 | None for the TV; the page's size on larger or smaller windows |
| 71 | D34: test 2's allowance for small text | At real size on a 3840-wide window the Launcher's 12–17-unit text is drawn at 24–34 pt and sets up to 10.4 % narrower than magnified (measured; the cause, SF's optical sizes, is **unverified**); the onboarding paragraph is one line where it was two. Test 2 bounds text layers at 12 % width / 5 % height and gives slack only inside named text regions (clock column, move hint, carousel info panel, onboarding), per line, from measured text; everything else keeps the kit's tolerance. The TV (unit 1) is unchanged | Counter-scaling text (ruled out by the spike); a fixed optical size for small type | A missed conversion of ≤ ~7 units inside the clock column, or ≤ ~10 on onboarding, is left to the source scan and the eye |
| 72 | D39–D41: the test suite's time (about 60 s after D41's first part; about 57 s after D40, which added 5–6 s by QA's interleaved runs; 37 s before the Plex steps) | Accepted D39's +4.5 s against the +3 s asked for, after the implementer's trims (fixtures 14 → 10 and 14 → 8, seeds halved). QA found no assertion made twice in D38's suite and every removal caught in D39's. | Cut test 2 from the state fixtures and cards and the seeds to 2 (about −0.7 s); or move the canvas suites behind a slower, separate test plan at D42. | Less coverage of the Plex screens' real-size layout, or two test commands instead of one. Open |
| 73 | D43: how long an art audit may run as the last Plex user | The 60 s grace (the controller's own rule, `resumesWithoutPicker`) gates the **start** only. A started run continues, and its results stay on screen, until the page is left, the session changes (switch, sign-out, Clear Plex Cache, 401), Plex is reopened, or the grace is ended explicitly (wake, Power-off, the screen saver at 10 min without a press). Security: acceptable for a Debug/Dev tool behind Settings. | End a run when the 60 s run out (a large library never finishes); or start the audit from inside Plex. | With the first alternative the audit is a 60 s sample; the second is a new entry point in the Plex client. |
| 74 | 2026-12-16 | D49 | Home's hero copy and an item page's opener placeholders stay under a cover | Kept (the step's renamed tests say "keeps its pictures"): one hero copy (≤ ~33 MB at 4K) and placeholders that still end at 10 s, both outside the ledger | Keep dropping them under a cover (`heroHeld = nil`, `releasePlaceholders()`) | Two lines and two test assertions | |
| 75 | 2026-12-16 | D49 | D48's posters line when every wanted key is already held | Reads 0 ms (n == m: nothing was waited for) instead of the ~1 ms Home takes to list its keys | Keep the raw time | One line in `PlexPosterTiming.check()` and its test | |
| 76 | 2026-12-16 | D50 | Phone text from Home with a kept Search that has text | The kept Search closes and a fresh one opens (the phone sends edits as differences against its own empty field, so typing onto kept text would garble the query) | Keep the old text and accept a garbled query; or clear only the text and keep the results | One branch in `PlexModel.typeText` | |
| 77 | 2026-12-16 | D50 | The ahead-open's details | An ahead pass interrupted by a command parks the page and is not retried (the first visit loads the rest as today); a prewarmer yield/cancel is retried after a rest; kept pages close when the client closes (reopening in the grace rebuilds them and opens ahead again); an ahead-opened page is the first to close when a fifth library is shown; an ahead open needs one window's budget (192 MiB) free under the 1 GiB ledger | Retry command-interrupted passes; keep pages through the grace | Constants and a few lines in `PlexModel` / the prewarmer | |
| 78 | 2026-12-16 | D59 | The pen frames' update | Edits made in Pencil (new inner caret frames, the results' clip and sizes in `chMan` / `JSAYy`) but **not written to disk**: the designer's save was refused (no Accessibility for osascript). The branch's `design/plex.pen` is unchanged | Redo the edits once saved by hand; or drop the frame updates (the code and tests are the record) | The frames and the code differ until saved; the design reference isn't updated | |
| 79 | 2026-12-16 | D59 | Search choices the plan doesn't state | Poster captions truncate to the art's width ("The Long Ha…"); "groups groupGap apart" holds at rest (a focused card pushes its group by its growth); the 24 left fade softens the first card's ring a little (75–85 %); Native's fifth poster overlaps the right fade by 32; the clip does not extend down (a band below the screen still ends at the safe bottom) | Captions up to art + gap; a 12 left fade; extend the clip with a bottom fade | Constants in `PlexSearchMetrics` / `SearchLayout` | |
| 80 | 2026-12-16 | D51 | D14's QA 4 reversed: an open hands the dwell's fetch over instead of cancelling it | `PlexItemPrefetcher.handOver(_:)` (the opened item's work runs to its end, other work is cancelled; `cancel()` / `stop()` still end it); the plan's literal "build the page, then `cancel()`" can't keep the fetch (the page's load is an unstructured Task that hasn't reached the store yet). Side effect: a fetch still queued for a slot waits at the dwell's lowest priority (the store can't raise a flight's priority) | A PlexKit change that re-ranks a flight when a better-priority caller joins | A small PlexKit change plus a test | |
| 81 | 2026-12-16 | D51 | Item pages had no dwell prefetch (the plan assumed it); the ahead slot also empties on client close | Added a `.item?` case to `prefetchFocus` (`PlexDetailModel.focusedCardItem`; extras are skipped as clips); the slot is emptied when the client closes; the ahead seed replaces the card's poster with Classic's hero poster at its exact size when the slot holds it | Leave item-page rows to D53 only | One case in `PlexModel.prefetchFocus` | |
| 82 | 2026-12-16 | D55 | Stopped at 2–11 slow frames per visit (single 33 ms misses), item 4 (the lift shadow) reverted | Item 4 gave no measurable gain, changed every `PlexHomeCardView` shadow and the frozen legacy copy hid any look change from the pixel tests, so it was reverted by the orchestrator; the rest likely comes from every decode invalidating all views that read the art window's one dictionary (a PlexKit change: per-key observation) | Keep item 4; a follow-up step for per-key observation in `PlexArtWindow`; the `drawingGroup` route (ruled out by D24) | A follow-up step, or a re-measure on the mini first (recommended) | |
| 83 | 2026-12-16 | D52 | Related posters aren't warmed at the dwell; the stand-in stays wanted; fetch timing lives in PlexKit | Related isn't in the metadata the dwell reads (a separate uncached `related(id:)` request): leave it to D53's read-ahead; the stand-in stays wanted for the whole visit (one small decode) so a later-scrolled row never shows the fill; `PlexArtStore` times request → bytes (max 256 kept) for the slow-server line; the dwell's `onWarmed` (ahead slot) fires before the extras warm so a slow server never delays the background's decode | Call `related(id:)` at the dwell (one more request per rested card); cache `related`; drop the stand-in once all pictures are held | Small changes in the prefetcher / `PlexDetailModel` | |
| 84 | 2026-12-16 | D56 | Native item page's motion | A logo shrinks by being laid out at the shrinking size inside its fixed box plus an offset (the step says `scaleEffect`; that rounded the logo's layer differently at rest), text uses `scaleEffect`; the frozen `LegacyD40` Native page copy was edited to mirror the scrolled layout (the scrolled comparisons then no longer give independent evidence); a long title (fitted by `minimumScaleFactor` in the hero) jumps in size at the 0.1 s swap; `design/plex.pen` unchanged: the frame `QlJ9L` (GRu7n's small title) is drawn 68 high at `plexTitle2Size`, the code is 48 / `plexTitle3Size` (an old mismatch; set the frame to 48 and centre `rZMzz`) | Keep the old scrolled layout in the frozen copy and retire the scrolled comparisons (approval 72); size the shrink from the fitted font; change the pen frame | Test and legacy-copy edits; one frame change | |
| 85 | 2026-12-16 | D53 | Read-ahead details | Read-ahead's priority is `PlexArtWarmer.priority - 1` (ahead of the library prewarmer: the plan's two sentences can be read both ways; the literal "after the page's wants, before the idle warmer's" is followed); item-page read-ahead includes Seasons, Episodes, Related and More in Season (only Extras are left out: decision 41's "every screen with cards"; the step's parenthesis reads as excluding Seasons/Episodes); Home and Recommended decode only read-ahead backgrounds already on disk; budgets 320 MiB (Home/Recommended) + 224 MiB (ahead slot) = 544 MiB of the 1 GiB ledger; `PlexHomeHeroChange`, `MoveDirection`, `heroAtOnce:` added; a flaky library test got a bounded wait | Prewarmer first; exclude Seasons and Episodes (one filter in `PlexDetailModel.readAheadItems`) | One-line changes | |
| 86 | 2026-12-16 | D61 | Trailer and File Info build | `Part.file` decodes only through a PlexKit-only token (stricter than the plan); owner status threaded as plex.json `serverOwned` (one lazy plex.tv resources read per launch for older configs); File Info only on movie and episode pages; the Trailer button is icon-only like its neighbours; the frozen legacy copy edited only to compile; the toast only in Debug/Dev; File Info is a display rule, not a security boundary (the server serves `Part.file` to any token that can read the item); 5 pen frames edited/added and saved in the commit | A titled Trailer pill; reset `triedServerOwned` on sign-out | Small edits | |
| 87 | 2026-12-16 | D54 | Back's new first step | Library mouse paths read a new `isOverlayOpen` (the old `takesBack` meaning) so a scrolled grid doesn't count as an open overlay; `scroller.jump` called directly (log "Back to item 1"); a held Back that pops an item page onto a scrolled library/row takes the first step on the next repeat, then stops (Search/Appearance/item pages swallow repeats instead); five existing tests got the extra Back the new rule needs, none weakened | Swallow repeats after a pop | One `if !isRepeat` | |
| 88 | 2026-12-16 | D57 | Classic backdrop mask | The render test measures 9×3-pixel means with a 2/255 step threshold (Core Animation dithers the mask; 1-pixel failed every preset with no visible seam; a flat-colour control must fail, about 3 against the worst preset's 1.1); the plan's `classicBackdropScrim*` names were kept as `classicScrimLeftWidth`/`classicScrimBottomHeight`; the frozen `LegacyD38.HomePlexView` backdrop was edited (so the identity tests no longer check the mask independently; approval 72 is the alternative); pen frame `VnB0C` updated and saved, the 11 other Classic frames (left/bottom scrim ids `LNOxJ`/`r23vj`, `HoG72`/`MzTYV`, `M9KEk`/`n9jRW`, `A9t3W`/`l4Ve9j`, `t260T`/`d4R6F`, `hJolZ`/`i3SWC`, `B1xAex`/`n88MbJ`, `Jr2cl`/`PDLXL`, `tALad`/`BRsO4`, `liVp3`/`nqlQk`, and the menu frames) still draw the old scrims; the mesh gradient fades 620×350 against the code's 700×320; minors: two nested masks (one pass each axis), the control runs only for the dark theme | Loosen to a 3/255 one-pixel threshold; retire the identity tests; redo the other frames | A test edit; a pen pass | |
| 89 | 2026-12-16 | D58 | Recommended layout and peeking | The four pen frames are committed on `m18-plex` (decision 12 said master; master has no other pen change, so they arrive with the branch); frames are a look, not a gate: the user hasn't seen them (screenshots in the session scratchpad `d58-frames/`); Home keeps its layout, so "next row's title + ≥ 32 of art" is asserted for Recommended only (Home can't meet it by the numbers: Native Home's next title starts at 1051.6, Classic Home shows 8); Native Home's bottom fade is 60 not 120; `restsAbove` bottom-aligns the row above's cards so the peek shows posters' bottoms; the top fade is always applied (48); hero words are drawn over the rows; on Home the rows below stay at full opacity; the frozen Home legacy copy was edited (51 lines, marked) so the identity tests compare like with like; minor: Native Home's peek window starts at 360 while the hero words run to 422, so the dimmed row can sit under the last summary line (text stays on top) | Give Home the compact hero too; shorten the top fade there; assert ≥ 40 for poster rows | Small | |
| 90 | 2026-12-16 | D60 | Continue Watching posters | The progress bar now draws on ANY poster card with progress (Home's other rows, Search's poster groups, an item page's poster rows), as the plan's "any card with progress" reads; pen frames VnB0C, pO3vM, D58's four, the theme strips and 5 more frames redrawn, Native Home frames moved to anchor 488 with their stale Hero Buttons and Page Dots hidden (`enabled: false`), not deleted; made-up sample captions on the Native frame cards; the frozen Home legacy copy edited (progress gate, caption rule, skeleton shapes, marked); `M18-design-reference.md` has no D60 note; minors: `bottomFadeLength` still takes the max of poster and landscape heights, the legacy skeleton reads the app's `skeletonShapes`, no test of the seed's decoded-poster path with an art window; demo episodes carry no show poster | Gate the bar on `row.kind == .continueWatching` (one line); delete the hidden nodes | One line | |
| 91 | 2026-12-16 | D62 | Hero chips | A show's hero shows chips from the cache only (its cached episodes, then the on-deck episode's cached metadata): after its page was opened once; a cold show has an empty chip slot (a miss would cost two extra requests, against "one request, not two"); a cached item's chips arrive a few ms after the hero (a cache hop) unless already seen on this page; PlexKit gained two cache-only reads (`cachedMetadata(id:)`, `cachedAllLeaves(of:)`: no request, this user's cache, nil after a 401, plain keys only); the Native full hero's meta line is a fixed 40-high slot (words up to ~9 lower); read-ahead's handed-back reads also fill chips (200 kept, cleared on suspend); the frozen Home legacy copy edited (the two meta lines); E3 note: "the player's info uses `PlexMediaChips.chips(for:version:)` (D62)" | Let a show hero read its on-deck episode on rest (two extra requests); keep chips off Native Home | A small step | |

## Closing

*(Added at archive time.)*
