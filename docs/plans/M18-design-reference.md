# M18 — design reference (appendix of [M18-plex-client.md](M18-plex-client.md), step A7)

Generated on 2026-12-09 from `design/plex.pen` at `e3f12de` (the design the user approved at A6),
read through the Pencil MCP. It is the token list for step C2 and the frame index for every
`[designer]` step of phases C–E. **The pen file is the source of truth** (D63): when it changes,
regenerate this file (three scripted reads: the variables, the top-level frames, the `$plex…`
bindings per frame) and correct the steps that cite a changed frame.

Rules for reading it in Swift (C2):

- A pen variable's name is the `PlexTokens` property's name. One value per `plexTheme` mode: 8
  Classic modes and 9 Native modes; "per style" means one value for all Classic modes and one for
  all Native modes.
- `plexArtOpacity` is a percentage (0–100): Swift uses value / 100. Durations are seconds.
  `plexRowTitleWeight` is a font weight stored as a string. `plexFontFamily` is the pen's stand-in
  (Inter for SF Pro in Native; Classic's own face): the Swift value is decided in C2, never Plex's
  typeface.
- Pencil can't bind width, height, x or y to a variable, so the 26 tokens listed as "not bound by
  any node" (poster, card, rail, sidebar and tab-bar sizes, the safe area, `plexFocusScale`, the
  durations, `plexOnAccent`) are real tokens whose values the frames repeat as literals.
- `plexAnnotation…`, `plexSample…` and `plexHeroLogoSize` / `plexAnnotationSize` exist for the
  theme strips and the made-up art: they need no Swift token. The `plexGlass…` step colours are
  the pen's picture of D46's five glass steps: in Swift the Panels option maps to `GlassStyle`,
  not to new colours.
- Every screen frame is drawn in Classic Dark or Native MMTVL Glass; the other 15 modes are drawn
  only in the two theme strips and the two "Theme presets open" frames.

## plex.pen: variables (tokens)

Source: `design/plex.pen`, read through the Pencil MCP (`GetVariables()`), 2026-12-09. Read-only.

- **Total: 133 variables**, all named `plex…`, on one theme axis, `plexTheme` (17 modes).
- Per group: Colours 60 (one value 22, per style 0, per mode 38) · Type sizes 11 (10, 1, 0) · Spacing 21 (21, 0, 0) · Radii 11 (9, 2, 0) · Sizes and layout 24 (14, 8, 2) · Durations 4 (3, 1, 0) · Strings 2 (0, 2, 0).
- Modes, in the order used here: Classic Dark, Light, High Contrast, Moonlight, Crimson, Cobalt, Emerald, Violet; Native MMTVL Glass, Dark, Light, High Contrast, Moonlight, Crimson, Cobalt, Emerald, Violet. (The file stores the axis in this order: Native MMTVL Glass, Native Dark, Native Light, Native High Contrast, Native Moonlight, Classic Dark, Classic Light, Classic High Contrast, Classic Moonlight, Classic Crimson, Native Crimson, Classic Cobalt, Native Cobalt, Classic Emerald, Native Emerald, Classic Violet, Native Violet.)
- Every themed variable has exactly one value for each of the 17 modes: none missing, none duplicated, no entry on another axis.
- Values are as stored (hex with alpha where present, plain numbers, strings). Units aren't stored; durations look like seconds (0.15, 0.35, 15, 300) and `plexArtOpacity` like a percentage (0…100).
- Grouping is by this document, not the file (the file has no groups): colours = type `color`; strings = type `string` (`plexRowTitleWeight` is stored as a string, "600"/"500"); type sizes = the `…Size` text sizes; spacing = `plexSpace…`, `…Gap`, `plexSafe…`; radii = `…CornerRadius`; durations = `…Duration` and `plexStillScreenDimAfter`; sizes and layout = every other number (widths, heights, stroke widths, scale, opacity).
- Six variables are stored per mode (17 entries) but hold the same value in all of them, so they are in the one-value tables: plexPosterCornerRadius, plexCardCornerRadius, plexRowTitleSize, plexSelectedStrokeWidth, plexFocusSeparatorWidth, plexProgressSeparatorWidth.

### Defined but not bound by any node (26)

No node in the file references these (checked over all 8,910 nodes, every property; the file has no components or instances):

- Colours (1): plexOnAccent
- Spacing (4): plexSafeTop, plexSafeBottom, plexSafeSide, plexGridRowGap
- Sizes and layout (17): plexFocusScale, plexPosterWidthSmall, plexPosterHeightSmall, plexPosterWidthMedium, plexPosterHeightMedium, plexPosterWidthLarge, plexPosterHeightLarge, plexLandscapeCardWidth, plexLandscapeCardHeight, plexProgressHeight, plexSidebarRailWidth, plexSidebarExpandedWidth, plexTabBarHeight, plexTabBarTop, plexTabHeight, plexSidebarItemHeight, plexNativeSidebarWidth
- Durations (4): plexFocusDuration, plexBackdropCrossfadeDuration, plexPausedOverlayDuration, plexStillScreenDimAfter

The other 107 are bound by at least one node.

### Colours (60)

#### One value for all modes (22)

| name | type | value |
|---|---|---|
| plexAccentTeal | color | `#2EC4B6` |
| plexAccentBlue | color | `#0A84FF` |
| plexAccentIndigo | color | `#5E5CE6` |
| plexAccentViolet | color | `#AF52DE` |
| plexAccentLavender | color | `#B4A7FF` |
| plexAccentPink | color | `#FF5FA2` |
| plexAccentRed | color | `#FF453A` |
| plexAccentLime | color | `#A4E34A` |
| plexAccentGreen | color | `#30D158` |
| plexAccentMint | color | `#63E6BE` |
| plexAccentCyan | color | `#64D2FF` |
| plexAccentSlate | color | `#8E9AAF` |
| plexGlassClear | color | `#FFFFFF1F` |
| plexGlassLight | color | `#0000004D` |
| plexGlassFrosted | color | `#FFFFFF26` |
| plexGlassDarkFrosted | color | `#00000073` |
| plexGlassSolid | color | `#1C1C1EEB` |
| plexGlassRim | color | `#FFFFFF33` |
| plexTextOnArt | color | `#FFFFFF` |
| plexPortraitGlyph | color | `#FFFFFFB3` |
| plexAnnotationBackground | color | `#2A2A2E` |
| plexAnnotationText | color | `#FFFFFF` |

#### Per mode, Classic (38)

| name | Dark | Light | High Contrast | Moonlight | Crimson | Cobalt | Emerald | Violet |
|---|---|---|---|---|---|---|---|---|
| plexBackground | `#15171B` | `#F2F3F5` | `#000000` | `#0E1424` | `#4D0716` | `#0B2A8C` | `#04503A` | `#3D0F8A` |
| plexBackgroundBottom | `#0B0C0E` | `#E3E5E9` | `#000000` | `#070B16` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexSurface | `#23262C` | `#FFFFFF` | `#000000` | `#18203A` | `#6E1028` | `#1440B8` | `#0A6E50` | `#5418B8` |
| plexSurfaceRaised | `#1C1F24F2` | `#FFFFFFF2` | `#000000` | `#121A30F2` | `#1F020AF2` | `#03103DF2` | `#011F16F2` | `#150435F2` |
| plexStroke | `#FFFFFF14` | `#0000001A` | `#FFFFFF` | `#FFFFFF14` | `#FFFFFF24` | `#FFFFFF24` | `#FFFFFF24` | `#FFFFFF24` |
| plexTextPrimary | `#FFFFFF` | `#111318` | `#FFFFFF` | `#EAF0FF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| plexTextSecondary | `#FFFFFFA6` | `#111318A6` | `#EBEBEB` | `#C3CEEB` | `#FFFFFFD9` | `#FFFFFFD9` | `#FFFFFFD9` | `#FFFFFFD9` |
| plexTextTertiary | `#FFFFFF8C` | `#5A5E66` | `#D0D0D0` | `#8C9AC0` | `#FFFFFFB8` | `#FFFFFFB8` | `#FFFFFFB8` | `#FFFFFFB8` |
| plexAccent | `#2EC4B6` | `#00796F` | `#FFFFFF` | `#7AA7FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexOnAccent | `#04201D` | `#FFFFFF` | `#000000` | `#0A1430` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexFocusFill | `#2EC4B6` | `#00796F` | `#FFFFFF` | `#7AA7FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexFocusText | `#04201D` | `#FFFFFF` | `#000000` | `#0A1430` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexFocusSecondaryText | `#04201DE6` | `#FFFFFFF2` | `#000000` | `#0A1430E6` | `#1F020AF2` | `#03103DB3` | `#011F16B3` | `#150435E6` |
| plexFocusRing | `#2EC4B6` | `#00796F` | `#FFFFFF` | `#7AA7FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexButtonFill | `#FFFFFF1F` | `#0000000F` | `#000000` | `#FFFFFF1A` | `#FFFFFF24` | `#FFFFFF24` | `#FFFFFF24` | `#FFFFFF24` |
| plexButtonStroke | `#FFFFFF00` | `#00000000` | `#FFFFFF` | `#FFFFFF00` | `#FFFFFF00` | `#FFFFFF00` | `#FFFFFF00` | `#FFFFFF00` |
| plexScrim | `#15171BF2` | `#F2F3F5F2` | `#000000` | `#0E1424F2` | `#4D0716F2` | `#0B2A8CF2` | `#04503AF2` | `#3D0F8AF2` |
| plexScrimClear | `#15171B00` | `#F2F3F500` | `#00000000` | `#0E142400` | `#4D071600` | `#0B2A8C00` | `#04503A00` | `#3D0F8A00` |
| plexProgressTrack | `#FFFFFF33` | `#0000001F` | `#FFFFFF66` | `#FFFFFF33` | `#FFFFFF40` | `#FFFFFF40` | `#FFFFFF40` | `#FFFFFF40` |
| plexProgressFill | `#2EC4B6` | `#00796F` | `#FFFFFF` | `#7AA7FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexPosterPlaceholder | `#2A2D33` | `#DCDFE4` | `#1A1A1A` | `#1E2744` | `#5E1424` | `#163A9E` | `#0C5E45` | `#4A1A99` |
| plexUnwatchedBadge | `#2EC4B6` | `#00796F` | `#FFFFFF` | `#7AA7FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexShadow | `#00000080` | `#00000033` | `#00000000` | `#00000080` | `#00000099` | `#00000099` | `#00000099` | `#00000099` |
| plexGlassRimTop | `#FFFFFFB3` | `#FFFFFFFF` | `#FFFFFFFF` | `#FFFFFFB3` | `#FFFFFFB3` | `#FFFFFFB3` | `#FFFFFFB3` | `#FFFFFFB3` |
| plexGlassRimMiddle | `#FFFFFF14` | `#FFFFFF40` | `#FFFFFFFF` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` |
| plexGlassRimBottom | `#FFFFFF52` | `#0000001A` | `#FFFFFFFF` | `#FFFFFF52` | `#FFFFFF52` | `#FFFFFF52` | `#FFFFFF52` | `#FFFFFF52` |
| plexTabBarFill | `#1C1F24B3` | `#FFFFFFB3` | `#000000` | `#121A30B3` | `#1F020AB3` | `#03103DB3` | `#011F16B3` | `#150435B3` |
| plexTabSelectedFill | `#FFFFFF33` | `#0000001F` | `#FFFFFF` | `#FFFFFF33` | `#FFFFFF33` | `#FFFFFF33` | `#FFFFFF33` | `#FFFFFF33` |
| plexTabSelectedText | `#FFFFFF` | `#111318` | `#000000` | `#EAF0FF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| plexNavDim | `#00000080` | `#FFFFFF66` | `#000000B3` | `#00000080` | `#00000099` | `#00000099` | `#00000099` | `#00000099` |
| plexRailFill | `#1C1F24` | `#FFFFFF` | `#000000` | `#121A30` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexAvatarFocusRing | `#FFFFFF` | `#111318` | `#FFFFFF` | `#EAF0FF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| plexMenuFill | `#1C1F24` | `#FFFFFF` | `#000000` | `#121A30` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexSelectedMark | `#2EC4B6` | `#00796F` | `#FFFFFF` | `#7AA7FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexSelectedStroke | `#00000000` | `#00000000` | `#00000000` | `#00000000` | `#00000000` | `#00000000` | `#00000000` | `#00000000` |
| plexError | `#FF453A` | `#D70015` | `#FF453A` | `#FF453A` | `#FFA39B` | `#FF8A80` | `#FFA39B` | `#FF6B60` |
| plexFocusSeparator | `#000000B3` | `#000000B3` | `#000000` | `#000000B3` | `#000000B3` | `#000000B3` | `#000000B3` | `#000000B3` |
| plexProgressBuffered | `#FFFFFF33` | `#0000001F` | `#FFFFFF66` | `#FFFFFF33` | `#FFFFFF40` | `#FFFFFF40` | `#FFFFFF40` | `#FFFFFF40` |

#### Per mode, Native (38)

| name | MMTVL Glass | Dark | Light | High Contrast | Moonlight | Crimson | Cobalt | Emerald | Violet |
|---|---|---|---|---|---|---|---|---|---|
| plexBackground | `#0B0B0F` | `#1C1C1E` | `#F2F2F7` | `#000000` | `#0C1326` | `#4D0716` | `#0B2A8C` | `#04503A` | `#3D0F8A` |
| plexBackgroundBottom | `#000000` | `#0E0E10` | `#E5E5EA` | `#000000` | `#060A15` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexSurface | `#FFFFFF1F` | `#2C2C2E` | `#FFFFFF` | `#000000` | `#18213F` | `#FFFFFF1F` | `#FFFFFF1F` | `#FFFFFF1F` | `#FFFFFF1F` |
| plexSurfaceRaised | `#26262AD1` | `#2C2C2EF2` | `#FFFFFFE6` | `#000000` | `#141C36E6` | `#1F020AD9` | `#03103DD9` | `#011F16D9` | `#150435D9` |
| plexStroke | `#FFFFFF33` | `#FFFFFF1A` | `#0000001A` | `#FFFFFF` | `#FFFFFF1A` | `#FFFFFF24` | `#FFFFFF24` | `#FFFFFF24` | `#FFFFFF24` |
| plexTextPrimary | `#FFFFFF` | `#FFFFFF` | `#000000` | `#FFFFFF` | `#EAF0FF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| plexTextSecondary | `#FFFFFFA6` | `#FFFFFF99` | `#000000A6` | `#EBEBEB` | `#B9C6E6` | `#FFFFFFD9` | `#FFFFFFD9` | `#FFFFFFF0` | `#FFFFFFD9` |
| plexTextTertiary | `#FFFFFF8E` | `#FFFFFF92` | `#555559` | `#D0D0D0` | `#A8B2CC` | `#FFFFFFB8` | `#FFFFFFB8` | `#FFFFFFD5` | `#FFFFFFB8` |
| plexAccent | `#0A84FF` | `#0A84FF` | `#0062CC` | `#FFFFFF` | `#8AB4FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexOnAccent | `#000000` | `#000000` | `#FFFFFF` | `#000000` | `#0A1430` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexFocusFill | `#0A84FF` | `#0A84FF` | `#0062CC` | `#FFFFFF` | `#8AB4FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexFocusText | `#000000` | `#000000` | `#FFFFFF` | `#000000` | `#0A1430` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexFocusSecondaryText | `#000000D9` | `#000000D9` | `#FFFFFFE6` | `#000000` | `#0A1430D9` | `#1F020AE6` | `#03103DD9` | `#011F16D9` | `#150435D9` |
| plexFocusRing | `#0A84FF` | `#0A84FF` | `#0062CC` | `#FFFFFF` | `#8AB4FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexButtonFill | `#FFFFFF26` | `#FFFFFF1F` | `#0000000F` | `#000000` | `#FFFFFF1A` | `#FFFFFF26` | `#FFFFFF26` | `#FFFFFF26` | `#FFFFFF26` |
| plexButtonStroke | `#FFFFFF4D` | `#FFFFFF00` | `#00000000` | `#FFFFFF` | `#FFFFFF00` | `#FFFFFF4D` | `#FFFFFF4D` | `#FFFFFF4D` | `#FFFFFF4D` |
| plexScrim | `#000000CC` | `#1C1C1EE6` | `#F2F2F7E6` | `#000000` | `#0C1326E6` | `#1F020ACC` | `#03103DCC` | `#011F16CC` | `#150435CC` |
| plexScrimClear | `#00000000` | `#1C1C1E00` | `#F2F2F700` | `#00000000` | `#0C132600` | `#1F020A00` | `#03103D00` | `#011F1600` | `#15043500` |
| plexProgressTrack | `#2C2C2EF2` | `#2C2C2EF2` | `#D1D1D6F2` | `#2C2C2EF2` | `#2C2C2EF2` | `#2C2C2EF2` | `#2C2C2EF2` | `#2C2C2EF2` | `#2C2C2EF2` |
| plexProgressFill | `#0A84FF` | `#0A84FF` | `#0062CC` | `#FFFFFF` | `#8AB4FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexPosterPlaceholder | `#FFFFFF14` | `#3A3A3C` | `#D1D1D6` | `#1A1A1A` | `#1E2846` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` |
| plexUnwatchedBadge | `#FFFFFF` | `#0A84FF` | `#0071E3` | `#FFFFFF` | `#8AB4FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexShadow | `#00000099` | `#00000080` | `#00000040` | `#00000000` | `#00000080` | `#00000099` | `#00000099` | `#00000099` | `#00000099` |
| plexGlassRimTop | `#FFFFFFB3` | `#FFFFFF99` | `#FFFFFFFF` | `#FFFFFFFF` | `#FFFFFFB3` | `#FFFFFF99` | `#FFFFFF99` | `#FFFFFF99` | `#FFFFFF99` |
| plexGlassRimMiddle | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF40` | `#FFFFFFFF` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` | `#FFFFFF14` |
| plexGlassRimBottom | `#FFFFFF52` | `#FFFFFF40` | `#0000001A` | `#FFFFFFFF` | `#FFFFFF52` | `#FFFFFF40` | `#FFFFFF40` | `#FFFFFF40` | `#FFFFFF40` |
| plexTabBarFill | `#26262A99` | `#2C2C2EB3` | `#FFFFFFB3` | `#000000` | `#141C36B3` | `#1F020A99` | `#03103D99` | `#011F1699` | `#15043599` |
| plexTabSelectedFill | `#0A84FF40` | `#0A84FF40` | `#0062CC40` | `#FFFFFF` | `#8AB4FF40` | `#FF3D6E40` | `#4FD1FF40` | `#7CFF6B33` | `#F25CFF40` |
| plexTabSelectedText | `#FFFFFF` | `#FFFFFF` | `#000000` | `#000000` | `#EAF0FF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| plexNavDim | `#00000080` | `#00000080` | `#FFFFFF66` | `#000000B3` | `#00000080` | `#00000099` | `#00000099` | `#00000099` | `#00000099` |
| plexRailFill | `#26262A` | `#2C2C2E` | `#FFFFFF` | `#000000` | `#141C36` | `#1F020A` | `#03103D` | `#011F16` | `#150435` |
| plexAvatarFocusRing | `#FFFFFF` | `#FFFFFF` | `#000000` | `#FFFFFF` | `#EAF0FF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` | `#FFFFFF` |
| plexMenuFill | `#26262AF2` | `#2C2C2EF2` | `#FFFFFFF7` | `#000000` | `#141C36F2` | `#1F020AF2` | `#03103DF2` | `#011F16F2` | `#150435F2` |
| plexSelectedMark | `#4DA3FF` | `#4DA3FF` | `#0062CC` | `#FFFFFF` | `#8AB4FF` | `#FF3D6E` | `#4FD1FF` | `#7CFF6B` | `#F25CFF` |
| plexSelectedStroke | `#00000000` | `#00000000` | `#0062CC` | `#00000000` | `#00000000` | `#00000000` | `#00000000` | `#00000000` | `#00000000` |
| plexError | `#FF6B60` | `#FF6B60` | `#D70015` | `#FF453A` | `#FF453A` | `#FFA39B` | `#FF8A80` | `#FFA39B` | `#FF6B60` |
| plexFocusSeparator | `#000000B3` | `#000000B3` | `#000000B3` | `#000000` | `#000000B3` | `#000000B3` | `#000000B3` | `#000000B3` | `#000000B3` |
| plexProgressBuffered | `#636366F2` | `#636366F2` | `#A1A1A6F2` | `#636366F2` | `#636366F2` | `#636366F2` | `#636366F2` | `#636366F2` | `#636366F2` |

### Type sizes (11)

#### One value for all modes (10)

| name | type | value |
|---|---|---|
| plexRowTitleSize | number | `38` |
| plexTitle1Size | number | `76` |
| plexTitle2Size | number | `57` |
| plexTitle3Size | number | `48` |
| plexHeadlineSize | number | `38` |
| plexCalloutSize | number | `31` |
| plexBodySize | number | `29` |
| plexCaption1Size | number | `25` |
| plexCaption2Size | number | `23` |
| plexAnnotationSize | number | `110` |

#### One value per style (1)

| name | type | Classic | Native |
|---|---|---|---|
| plexItemTitleSize | number | `31` | `29` |

### Spacing (21)

#### One value for all modes (21)

| name | type | value |
|---|---|---|
| plexSafeTop | number | `60` |
| plexSafeBottom | number | `60` |
| plexSafeSide | number | `80` |
| plexGridColumnGap | number | `40` |
| plexGridRowGap | number | `100` |
| plexRowTitleGap | number | `24` |
| plexSpace0 | number | `0` |
| plexSpace4 | number | `4` |
| plexSpace8 | number | `8` |
| plexSpace12 | number | `12` |
| plexSpace16 | number | `16` |
| plexSpace20 | number | `20` |
| plexSpace24 | number | `24` |
| plexSpace32 | number | `32` |
| plexSpace40 | number | `40` |
| plexSpace48 | number | `48` |
| plexSpace56 | number | `56` |
| plexSpace60 | number | `60` |
| plexSpace80 | number | `80` |
| plexSpace100 | number | `100` |
| plexSpace120 | number | `120` |

### Radii (11)

#### One value for all modes (9)

| name | type | value |
|---|---|---|
| plexPosterCornerRadius | number | `16` |
| plexCardCornerRadius | number | `16` |
| plexProgressCornerRadius | number | `3` |
| plexSmallCornerRadius | number | `4` |
| plexBadgeCornerRadius | number | `6` |
| plexSampleCornerRadius | number | `12` |
| plexGlassInnerCornerRadius | number | `18` |
| plexGlassStepCornerRadius | number | `24` |
| plexCircleCornerRadius | number | `999` |

#### One value per style (2)

| name | type | Classic | Native |
|---|---|---|---|
| plexButtonCornerRadius | number | `8` | `999` |
| plexPanelCornerRadius | number | `0` | `28` |

### Sizes and layout (24)

#### One value for all modes (14)

| name | type | value |
|---|---|---|
| plexLandscapeCardWidth | number | `400` |
| plexLandscapeCardHeight | number | `225` |
| plexProgressHeight | number | `6` |
| plexSidebarRailWidth | number | `120` |
| plexSidebarExpandedWidth | number | `420` |
| plexHeroLogoSize | number | `120` |
| plexTabBarHeight | number | `68` |
| plexTabBarTop | number | `46` |
| plexTabHeight | number | `52` |
| plexSidebarItemHeight | number | `72` |
| plexNativeSidebarWidth | number | `460` |
| plexSelectedStrokeWidth | number | `2` |
| plexFocusSeparatorWidth | number | `3` |
| plexProgressSeparatorWidth | number | `2` |

#### One value per style (8)

| name | type | Classic | Native |
|---|---|---|---|
| plexFocusScale | number | `1.05` | `1.1` |
| plexPosterWidthSmall | number | `170` | `184` |
| plexPosterHeightSmall | number | `255` | `276` |
| plexPosterWidthMedium | number | `200` | `217` |
| plexPosterHeightMedium | number | `300` | `326` |
| plexPosterWidthLarge | number | `240` | `260` |
| plexPosterHeightLarge | number | `360` | `390` |
| plexAvatarFocusRingWidth | number | `8` | `6` |

#### Per mode, Classic (2)

| name | Dark | Light | High Contrast | Moonlight | Crimson | Cobalt | Emerald | Violet |
|---|---|---|---|---|---|---|---|---|
| plexArtOpacity | `55` | `35` | `0` | `50` | `45` | `45` | `45` | `45` |
| plexFocusRingWidth | `4` | `4` | `6` | `4` | `4` | `4` | `4` | `4` |

#### Per mode, Native (2)

| name | MMTVL Glass | Dark | Light | High Contrast | Moonlight | Crimson | Cobalt | Emerald | Violet |
|---|---|---|---|---|---|---|---|---|---|
| plexArtOpacity | `100` | `85` | `40` | `0` | `80` | `70` | `70` | `70` | `70` |
| plexFocusRingWidth | `4` | `4` | `4` | `6` | `4` | `4` | `4` | `4` | `4` |

### Durations (4)

#### One value for all modes (3)

| name | type | value |
|---|---|---|
| plexBackdropCrossfadeDuration | number | `0.35` |
| plexPausedOverlayDuration | number | `15` |
| plexStillScreenDimAfter | number | `300` |

#### One value per style (1)

| name | type | Classic | Native |
|---|---|---|---|
| plexFocusDuration | number | `0.15` | `0.2` |

### Strings (2)

#### One value per style (2)

| name | type | Classic | Native |
|---|---|---|---|
| plexFontFamily | string | `Source Sans 3` | `Inter` |
| plexRowTitleWeight | string | `600` | `500` |


## plex.pen: top-level frames

Source: `design/plex.pen`, read through the Pencil MCP, 2026-12-09. Read-only.

- **Total: 122 top-level frames** (one page, "Page 1"; every top-level node is a `frame`; the file has no components or instances).
- By style: Classic 60, Native 61, Options 1.
- By group: Shell and navigation 12 (Classic 5, Native 7) · Who's Watching 6 (3, 3) · PIN 12 (6, 6) · Home 2 (1, 1) · Library 16 (8, 8) · Movie page 10 (5, 5) · Show page 2 (1, 1) · Season page 2 (1, 1) · Episode page 2 (1, 1) · Item menu 4 (2, 2) · Search 6 (3, 3) · Player 38 (19, 19) · Appearance 7 (Classic 3, Native 4) · Theme strips and options 3 (Classic 1, Native 1, Options 1).
- Frame names are `<Style> / <Screen> / <State>`. Groups follow the screen part, with two choices made here:
  - `Native / Home / Navigation: tab bar` and `Native / Home / Navigation: sidebar` are listed under **Shell and navigation** (they show the two navigation options), not Home, although their names say Home. Classic has no counterpart.
  - The two `… / Home / Theme strip (export at 0.25×)` frames and `Options / Appearance custom options` are listed under **Theme strips and options**, not Home or Appearance.
- "Theme mode" is the frame's own `theme.plexTheme`. Every screen frame is drawn in **Classic Dark** (Classic) or **Native MMTVL Glass** (Native). The other 15 modes appear only inside the two theme strips and the two "Theme presets open" frames, as themed child subtrees.
- Within each group: Classic frames, then Native, in canvas order (left to right).

### Shell and navigation (12: Classic 5, Native 7)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Shell / Rail collapsed, focus in a grid scrolled deep | `QHEFF` | 1920 × 1080 | Classic Dark |
| Classic / Shell / Back: rail expanded over a grid scrolled deep, focus on Movies | `bWsMX` | 1920 × 1080 | Classic Dark |
| Classic / Shell / Back on Home: rail expanded, focus on Home | `xcXWC` | 1920 × 1080 | Classic Dark |
| Classic / Shell / Rail expanded, focus on Switch User | `h4lyWF` | 1920 × 1080 | Classic Dark |
| Classic / Shell / Kids profile with one library | `Jfo5H` | 1920 × 1080 | Classic Dark |
| Native / Home / Navigation: tab bar | `qA7tp` | 1920 × 1080 | Native MMTVL Glass |
| Native / Home / Navigation: sidebar | `qlgHJ` | 1920 × 1080 | Native MMTVL Glass |
| Native / Shell / Side or Top, closed: focus in a grid scrolled deep | `V0XEK8` | 1920 × 1080 | Native MMTVL Glass |
| Native / Shell / Side: Back opens the sidebar over a grid scrolled deep, focus on Movies | `e6Kcv` | 1920 × 1080 | Native MMTVL Glass |
| Native / Shell / Top: Back drops the tab bar over a grid scrolled deep, focus on Movies | `NIbwY` | 1920 × 1080 | Native MMTVL Glass |
| Native / Shell / Top: profile menu, focus on Switch User | `mZrSQ` | 1920 × 1080 | Native MMTVL Glass |
| Native / Shell / Kids profile with one library: sidebar open | `XNMa7` | 1920 × 1080 | Native MMTVL Glass |

### Who's Watching (6: Classic 3, Native 3)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Who's Watching / 3 users, focus on the first | `sLSkT` | 1920 × 1080 | Classic Dark |
| Classic / Who's Watching / 6 users, focus on a kids account | `Qq8Ui` | 1920 × 1080 | Classic Dark |
| Classic / Who's Watching / A user locked after 5 wrong PINs | `CienA` | 1920 × 1080 | Classic Dark |
| Native / Who's Watching / 3 users, focus on the first | `P7EcJx` | 1920 × 1080 | Native MMTVL Glass |
| Native / Who's Watching / 6 users, focus on a kids account | `Y8GhFF` | 1920 × 1080 | Native MMTVL Glass |
| Native / Who's Watching / A user locked after 5 wrong PINs | `aNMlq` | 1920 × 1080 | Native MMTVL Glass |

### PIN (12: Classic 6, Native 6)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / PIN / Entry, 2 digits typed | `CcM1w` | 1920 × 1080 | Classic Dark |
| Classic / PIN / Checking with Plex | `t2o17h` | 1920 × 1080 | Classic Dark |
| Classic / PIN / Wrong PIN (shakes) | `pMuF7` | 1920 × 1080 | Classic Dark |
| Classic / PIN / Locked after 5 wrong PINs | `KGazz` | 1920 × 1080 | Classic Dark |
| Classic / PIN / Plex is busy (rate limited) | `Z6WjpK` | 1920 × 1080 | Classic Dark |
| Classic / PIN / MMTVL PIN for a profile without a Plex PIN | `f6oLO` | 1920 × 1080 | Classic Dark |
| Native / PIN / Entry, 2 digits typed | `G3kuno` | 1920 × 1080 | Native MMTVL Glass |
| Native / PIN / Checking with Plex | `sxOUd` | 1920 × 1080 | Native MMTVL Glass |
| Native / PIN / Wrong PIN (shakes) | `B0lnMK` | 1920 × 1080 | Native MMTVL Glass |
| Native / PIN / Locked after 5 wrong PINs | `PHkIR` | 1920 × 1080 | Native MMTVL Glass |
| Native / PIN / Plex is busy (rate limited) | `a5LNxn` | 1920 × 1080 | Native MMTVL Glass |
| Native / PIN / MMTVL PIN for a profile without a Plex PIN | `W1kHDr` | 1920 × 1080 | Native MMTVL Glass |

### Home (2: Classic 1, Native 1)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Home / Focus on a Continue Watching card | `VnB0C` | 1920 × 1080 | Classic Dark |
| Native / Home / Focus on a Continue Watching card | `pO3vM` | 1920 × 1080 | Native MMTVL Glass |

### Library (16: Classic 8, Native 8)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Library / Medium posters, focus on a poster | `XrWVY` | 1920 × 1080 | Classic Dark |
| Classic / Library / Small posters | `LOFd9` | 1920 × 1080 | Classic Dark |
| Classic / Library / Large posters | `RZw5c` | 1920 × 1080 | Classic Dark |
| Classic / Library / Sort menu open | `xzyX4` | 1920 × 1080 | Classic Dark |
| Classic / Library / Filter menu open, Genre | `CrUxL` | 1920 × 1080 | Classic Dark |
| Classic / Library / Jump list open | `B67l5U` | 1920 × 1080 | Classic Dark |
| Classic / Library / Empty: no results for the filters | `Pi7cF` | 1920 × 1080 | Classic Dark |
| Classic / Library / Loading: art-colour placeholders | `R696nE` | 1920 × 1080 | Classic Dark |
| Native / Library / Medium posters, focus on a poster | `vvB6x` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Small posters | `ipv5r` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Large posters | `PO7It` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Sort menu open | `KH5MA` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Filter menu open, Genre | `y5cfq` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Jump list open | `ibc0s` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Empty: no results for the filters | `cw9WC` | 1920 × 1080 | Native MMTVL Glass |
| Native / Library / Loading: art-colour placeholders | `Oq6RN` | 1920 × 1080 | Native MMTVL Glass |

### Movie page (10: Classic 5, Native 5)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Movie page / Focus on Play | `H35m9` | 1920 × 1080 | Classic Dark |
| Classic / Movie page / Scrolled down: Trailers & Extras, Related | `X6BxIe` | 1920 × 1080 | Classic Dark |
| Classic / Movie page / Audio picker open | `ww1XQ` | 1920 × 1080 | Classic Dark |
| Classic / Movie page / Video version picker open | `NxuzF` | 1920 × 1080 | Classic Dark |
| Classic / Movie page / Subtitles picker open | `aswXX` | 1920 × 1080 | Classic Dark |
| Native / Movie page / Focus on Play | `P2Q9t` | 1920 × 1080 | Native MMTVL Glass |
| Native / Movie page / Scrolled down: Trailers & Extras, Related | `GRu7n` | 1920 × 1080 | Native MMTVL Glass |
| Native / Movie page / Audio picker open | `Hy1AP` | 1920 × 1080 | Native MMTVL Glass |
| Native / Movie page / Video version picker open | `P7dfM` | 1920 × 1080 | Native MMTVL Glass |
| Native / Movie page / Subtitles picker open | `q2wpr` | 1920 × 1080 | Native MMTVL Glass |

Canvas note: the two `… / Movie page / Focus on Play` frames sit in the first canvas row beside the Home frames; the other Movie page frames sit in the Show/Season/Episode rows.

### Show page (2: Classic 1, Native 1)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Show page / Focus on Resume | `A1MirB` | 1920 × 1080 | Classic Dark |
| Native / Show page / Focus on Resume | `ERH0g` | 1920 × 1080 | Native MMTVL Glass |

### Season page (2: Classic 1, Native 1)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Season page / Episodes with watched, in-progress and unwatched marks | `MKDKT` | 1920 × 1080 | Classic Dark |
| Native / Season page / Episodes with watched, in-progress and unwatched marks | `ENu6H` | 1920 × 1080 | Native MMTVL Glass |

### Episode page (2: Classic 1, Native 1)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Episode page / Focus on Resume | `B0Tk8` | 1920 × 1080 | Classic Dark |
| Native / Episode page / Focus on Resume | `HLi5N` | 1920 × 1080 | Native MMTVL Glass |

### Item menu (4: Classic 2, Native 2)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Item menu / On a Continue Watching card | `KLenZ` | 1920 × 1080 | Classic Dark |
| Classic / Item menu / On an episode | `rFNa9` | 1920 × 1080 | Classic Dark |
| Native / Item menu / On a Continue Watching card | `XVVt2` | 1920 × 1080 | Native MMTVL Glass |
| Native / Item menu / On an episode | `rRNNq` | 1920 × 1080 | Native MMTVL Glass |

### Search (6: Classic 3, Native 3)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Search / Keyboard, nothing typed | `DwO0Q` | 1920 × 1080 | Classic Dark |
| Classic / Search / Results for a query, focus on a result | `chMan` | 1920 × 1080 | Classic Dark |
| Classic / Search / No results | `SxQjU` | 1920 × 1080 | Classic Dark |
| Native / Search / Keyboard, nothing typed | `oLHFJ` | 1920 × 1080 | Native MMTVL Glass |
| Native / Search / Results for a query, focus on a result | `JSAYy` | 1920 × 1080 | Native MMTVL Glass |
| Native / Search / No results | `J70QT1` | 1920 × 1080 | Native MMTVL Glass |

### Player (38: Classic 19, Native 19)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Player / Controls shown while playing | `cvtYO` | 1920 × 1080 | Classic Dark |
| Classic / Player / Paused (overlays fade after 15 s) | `QrpCt` | 1920 × 1080 | Classic Dark |
| Classic / Player / Seeking: target time with a thumbnail | `w6NSg` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: the Playback menu | `Xt6Qd` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: Audio | `O8Cy8R` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: Subtitles | `oebE8` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: Quality (4K HDR: converting not offered) | `l0CFI` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: Chapters | `A3ivz` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: Advanced Picture | `iQ1FZ` | 1920 × 1080 | Classic Dark |
| Classic / Player / Skip Intro (controls hidden) | `vgv4e` | 1920 × 1080 | Classic Dark |
| Classic / Player / Skip Credits (controls hidden) | `XwEy5` | 1920 × 1080 | Classic Dark |
| Classic / Player / Up Next with its countdown | `nlPoC` | 1920 × 1080 | Classic Dark |
| Classic / Player / Still watching? (after 3 episodes without a press) | `ZF2q6` | 1920 × 1080 | Classic Dark |
| Classic / Player / Error panel: Can't play this episode | `aIRWd` | 1920 × 1080 | Classic Dark |
| Classic / Player / Error panel: Signed out of Plex | `akU6G` | 1920 × 1080 | Classic Dark |
| Classic / Player / Loading, with the Sound isn't going to the TV toast | `mxzCc` | 1920 × 1080 | Classic Dark |
| Classic / Player / Toast: Can't skip in this file | `XT40X` | 1920 × 1080 | Classic Dark |
| Classic / Player / Menu: Quality (1080p file: converting offered) | `A8Ggz` | 1920 × 1080 | Classic Dark |
| Classic / Player / Buffering mid-play (controls hidden) | `w2Tu6Q` | 1920 × 1080 | Classic Dark |
| Native / Player / Controls shown while playing | `FCEOK` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Paused (overlays fade after 15 s) | `F3D1T` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Seeking: target time with a thumbnail | `dy1V3` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: the Playback menu | `lZ6Rn` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: Audio | `Nr4hf` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: Subtitles | `Bhoro` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: Quality (4K HDR: converting not offered) | `ObONi` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: Chapters | `t8YQet` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: Advanced Picture | `PcvWF` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Skip Intro (controls hidden) | `PeOWt` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Skip Credits (controls hidden) | `gH9vX` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Up Next with its countdown | `DuuxK` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Still watching? (after 3 episodes without a press) | `QNFoI` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Error panel: Can't play this episode | `dV4T5` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Error panel: Signed out of Plex | `agUIl` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Loading, with the Sound isn't going to the TV toast | `R9ftJ1` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Toast: Can't skip in this file | `c9AGYK` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Menu: Quality (1080p file: converting offered) | `ccNMe` | 1920 × 1080 | Native MMTVL Glass |
| Native / Player / Buffering mid-play (controls hidden) | `CTPDK` | 1920 × 1080 | Native MMTVL Glass |

### Appearance (7: Classic 3, Native 4)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Appearance / Options, focus on Theme, live preview | `Pj8ud` | 1920 × 1080 | Classic Dark; nested previews: Classic Dark (1 themed subtree) |
| Classic / Appearance / Theme presets open, focus on a bold preset | `lTsny` | 1920 × 1080 | Classic Dark; nested previews: Classic Dark, Classic Light, Classic High Contrast, Classic Moonlight, Classic Crimson, Classic Cobalt, Classic Emerald, Classic Violet (8 themed subtrees) |
| Classic / Appearance / Accent swatches open | `QdhN3` | 1920 × 1080 | Classic Dark |
| Native / Appearance / Options, focus on Theme, live preview | `T1u4d` | 1920 × 1080 | Native MMTVL Glass; nested previews: Native MMTVL Glass (1 themed subtree) |
| Native / Appearance / Theme presets open, focus on a bold preset | `LJPjf` | 1920 × 1080 | Native MMTVL Glass; nested previews: Native MMTVL Glass, Native Dark, Native Light, Native High Contrast, Native Moonlight, Native Crimson, Native Cobalt, Native Emerald, Native Violet (9 themed subtrees) |
| Native / Appearance / Navigation option, Side or Top | `X7rBKE` | 1920 × 1080 | Native MMTVL Glass |
| Native / Appearance / Accent swatches open | `vPt9s` | 1920 × 1080 | Native MMTVL Glass |

Classic has no "Navigation option" frame (Native only).

### Theme strips and options (3: Classic 1, Native 1, Options 1)

| name | id | size | theme mode |
|---|---|---|---|
| Classic / Home / Theme strip (export at 0.25×) | `O4e37o` | 16440 × 1501 | none on the frame; children: Classic Dark, Classic Light, Classic High Contrast, Classic Moonlight, Classic Crimson, Classic Cobalt, Classic Emerald, Classic Violet (8 themed subtrees) |
| Native / Home / Theme strip (export at 0.25×) | `r1O7NO` | 18480 × 1501 | none on the frame; children: Native MMTVL Glass, Native Dark, Native Light, Native High Contrast, Native Moonlight, Native Crimson, Native Cobalt, Native Emerald, Native Violet (9 themed subtrees) |
| Options / Appearance custom options | `aSBga` | 1920 × 2140 | Classic Dark |


## plex.pen: which variables each screen group binds

Source: `design/plex.pen`, read through the Pencil MCP, 2026-12-09. Read-only.

- Method: every node under each top-level frame (8,910 nodes in all), every property except `children`, any string value of the form `$plex…`. The file has no components or instances, so nothing is bound indirectly. No node references a variable that isn't defined.
- 107 of the 133 variables are bound somewhere; the 26 that never are, are listed in `tokens.md`.
- Groups and styles are as in `frames.md` (the two `Native / Home / Navigation: …` frames count under Shell and navigation; the theme strips and the Options frame under Theme strips and options).
- "Classic only" / "Native only" compare the two styles within the group. They show what the drawn frames bind, which also reflects that the styles draw different states in places (e.g. Shell: Classic 5 frames, Native 7).

### Shell and navigation

- **Classic** (5 frames, 50 variables): plexAccent, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexGridColumnGap, plexItemTitleSize, plexNavDim, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexRailFill, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrimClear, plexShadow, plexSpace0, plexSpace100, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace48, plexSpace56, plexSpace60, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexTitle3Size, plexUnwatchedBadge
- **Native** (7 frames, 60 variables): plexArtOpacity, plexAvatarFocusRingWidth, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGridColumnGap, plexHeroLogoSize, plexItemTitleSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexSelectedStroke, plexSelectedStrokeWidth, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace8, plexStroke, plexSurfaceRaised, plexTabBarFill, plexTabSelectedFill, plexTabSelectedText, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexUnwatchedBadge
- Classic only (10): plexAccent, plexButtonStroke, plexFocusSecondaryText, plexRailFill, plexSpace100, plexSpace48, plexSpace56, plexSpace60, plexTitle1Size, plexTitle3Size
- Native only (20): plexAvatarFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeroLogoSize, plexMenuFill, plexPanelCornerRadius, plexProgressCornerRadius, plexProgressSeparatorWidth, plexScrim, plexSelectedStroke, plexSelectedStrokeWidth, plexSpace4, plexSpace40, plexSpace8, plexTabBarFill, plexTabSelectedFill, plexTabSelectedText

### Who's Watching

- **Classic** (3 frames, 26 variables): plexArtOpacity, plexAvatarFocusRing, plexAvatarFocusRingWidth, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexButtonFill, plexCaption2Size, plexCircleCornerRadius, plexFontFamily, plexHeadlineSize, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace16, plexSpace4, plexSpace48, plexSpace8, plexSpace80, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexTitle2Size
- **Native** (3 frames, 26 variables): plexArtOpacity, plexAvatarFocusRing, plexAvatarFocusRingWidth, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexButtonFill, plexCaption2Size, plexCircleCornerRadius, plexFontFamily, plexHeadlineSize, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace16, plexSpace4, plexSpace48, plexSpace8, plexSpace80, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexTitle2Size
- Classic only (0): none
- Native only (0): none

### PIN

- **Classic** (6 frames, 36 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonFill, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexError, plexFocusFill, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexHeadlineSize, plexProgressCornerRadius, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace120, plexSpace20, plexSpace24, plexSpace40, plexSpace48, plexSpace56, plexSpace60, plexSpace8, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle2Size, plexTitle3Size
- **Native** (6 frames, 38 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonFill, plexCaption1Size, plexCaption2Size, plexCircleCornerRadius, plexError, plexFocusFill, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexHeadlineSize, plexProgressCornerRadius, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace120, plexSpace20, plexSpace24, plexSpace40, plexSpace48, plexSpace56, plexSpace60, plexSpace8, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle2Size, plexTitle3Size
- Classic only (2): plexCardCornerRadius, plexStroke
- Native only (4): plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius

### Home

- **Classic** (1 frame, 40 variables): plexAccent, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusRing, plexFocusRingWidth, plexFontFamily, plexGridColumnGap, plexItemTitleSize, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrimClear, plexShadow, plexSpace0, plexSpace100, plexSpace12, plexSpace16, plexSpace32, plexSpace48, plexSpace56, plexSpace60, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size
- **Native** (1 frame, 40 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCaption1Size, plexCardCornerRadius, plexFocusRing, plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGridColumnGap, plexHeroLogoSize, plexItemTitleSize, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace32, plexSpace40, plexSpace8, plexTextPrimary, plexTextSecondary, plexTextTertiary
- Classic only (12): plexAccent, plexCalloutSize, plexCaption2Size, plexCircleCornerRadius, plexSpace100, plexSpace48, plexSpace56, plexSpace60, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTitle1Size
- Native only (12): plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeroLogoSize, plexProgressCornerRadius, plexProgressSeparatorWidth, plexScrim, plexSpace20, plexSpace40, plexSpace8

### Library

- **Classic** (8 frames, 47 variables): plexAccent, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexItemTitleSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexShadow, plexSmallCornerRadius, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace60, plexSpace8, plexStroke, plexSurfaceRaised, plexTabSelectedFill, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexTitle3Size, plexUnwatchedBadge
- **Native** (8 frames, 52 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexItemTitleSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexScrim, plexScrimClear, plexSelectedMark, plexSelectedStroke, plexSelectedStrokeWidth, plexShadow, plexSpace12, plexSpace16, plexSpace24, plexSpace32, plexSpace4, plexSpace8, plexStroke, plexSurfaceRaised, plexTabSelectedFill, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexTitle3Size, plexUnwatchedBadge
- Classic only (9): plexAccent, plexButtonStroke, plexCardCornerRadius, plexSmallCornerRadius, plexSpace0, plexSpace20, plexSpace40, plexSpace60, plexTextOnArt
- Native only (14): plexArtOpacity, plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexProgressCornerRadius, plexProgressSeparatorWidth, plexScrim, plexScrimClear, plexSelectedMark, plexSelectedStroke, plexSelectedStrokeWidth

### Movie page

- **Classic** (5 frames, 52 variables): plexAccent, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexItemTitleSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexPortraitGlyph, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace4, plexSpace40, plexSpace60, plexSpace8, plexStroke, plexTabSelectedFill, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexTitle3Size, plexUnwatchedBadge
- **Native** (5 frames, 55 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexHeroLogoSize, plexItemTitleSize, plexMenuFill, plexPanelCornerRadius, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexSelectedMark, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace4, plexSpace40, plexSpace48, plexSpace8, plexTabSelectedFill, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle2Size, plexUnwatchedBadge
- Classic only (8): plexAccent, plexButtonStroke, plexNavDim, plexPortraitGlyph, plexSpace60, plexStroke, plexTitle1Size, plexTitle3Size
- Native only (11): plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexHeroLogoSize, plexProgressSeparatorWidth, plexSelectedMark, plexSpace48, plexTitle2Size

### Show page

- **Classic** (1 frame, 37 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCaption1Size, plexCaption2Size, plexFocusFill, plexFocusText, plexFontFamily, plexItemTitleSize, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace4, plexSpace40, plexSpace8, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexUnwatchedBadge
- **Native** (1 frame, 43 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexFocusFill, plexFocusSecondaryText, plexFocusSeparator, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeroLogoSize, plexItemTitleSize, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace8, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexUnwatchedBadge
- Classic only (3): plexButtonStroke, plexSpace0, plexTitle1Size
- Native only (9): plexCalloutSize, plexFocusSecondaryText, plexFocusSeparator, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeroLogoSize, plexProgressSeparatorWidth, plexSpace32

### Season page

- **Classic** (1 frame, 36 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusRing, plexFocusRingWidth, plexFontFamily, plexItemTitleSize, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace40, plexSpace8, plexSurfaceRaised, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexUnwatchedBadge
- **Native** (1 frame, 47 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusRing, plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexItemTitleSize, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexSelectedStroke, plexSelectedStrokeWidth, plexShadow, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace40, plexSpace8, plexSurfaceRaised, plexTabSelectedFill, plexTabSelectedText, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexUnwatchedBadge
- Classic only (3): plexButtonStroke, plexPosterCornerRadius, plexSpace0
- Native only (14): plexCalloutSize, plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexProgressCornerRadius, plexProgressSeparatorWidth, plexSelectedStroke, plexSelectedStrokeWidth, plexSpace24, plexSpace32, plexTabSelectedFill, plexTabSelectedText

### Episode page

- **Classic** (1 frame, 40 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusText, plexFontFamily, plexItemTitleSize, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace4, plexSpace40, plexSpace8, plexSurfaceRaised, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexUnwatchedBadge
- **Native** (1 frame, 44 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusSecondaryText, plexFocusSeparator, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexItemTitleSize, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace8, plexSurfaceRaised, plexTextPrimary, plexTextSecondary, plexTitle1Size, plexUnwatchedBadge
- Classic only (4): plexButtonStroke, plexPosterCornerRadius, plexSpace0, plexTextTertiary
- Native only (8): plexCalloutSize, plexFocusSecondaryText, plexFocusSeparator, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexProgressSeparatorWidth, plexSpace32

### Item menu

- **Classic** (2 frames, 52 variables): plexAccent, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusText, plexFontFamily, plexGridColumnGap, plexItemTitleSize, plexMenuFill, plexNavDim, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace100, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace48, plexSpace56, plexSpace60, plexSpace8, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexUnwatchedBadge
- **Native** (2 frames, 57 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGridColumnGap, plexHeroLogoSize, plexItemTitleSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexSelectedStroke, plexSelectedStrokeWidth, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace8, plexSurfaceRaised, plexTabSelectedFill, plexTabSelectedText, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size, plexUnwatchedBadge
- Classic only (8): plexAccent, plexButtonStroke, plexSpace100, plexSpace48, plexSpace56, plexSpace60, plexStroke, plexTextOnArt
- Native only (13): plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeroLogoSize, plexPanelCornerRadius, plexProgressCornerRadius, plexProgressSeparatorWidth, plexSelectedStroke, plexSelectedStrokeWidth, plexTabSelectedFill, plexTabSelectedText

### Search

- **Classic** (3 frames, 39 variables): plexAccent, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusText, plexFontFamily, plexHeadlineSize, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleSize, plexRowTitleWeight, plexShadow, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace32, plexSpace40, plexSpace60, plexSpace8, plexStroke, plexSurface, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle3Size, plexUnwatchedBadge
- **Native** (3 frames, 45 variables): plexAccent, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonFill, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassInnerCornerRadius, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeadlineSize, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace12, plexSpace16, plexSpace20, plexSpace32, plexSpace40, plexSpace60, plexSpace8, plexSurface, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle3Size, plexUnwatchedBadge
- Classic only (5): plexButtonCornerRadius, plexSpace0, plexStroke, plexSurfaceRaised, plexTextOnArt
- Native only (11): plexArtOpacity, plexFocusSeparator, plexFocusSeparatorWidth, plexGlassInnerCornerRadius, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexProgressCornerRadius, plexProgressSeparatorWidth, plexScrim, plexScrimClear

### Player

- **Classic** (19 frames, 49 variables): plexAccent, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexButtonStroke, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexHeadlineSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressTrack, plexScrim, plexScrimClear, plexShadow, plexSmallCornerRadius, plexSpace0, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace48, plexSpace56, plexSpace60, plexSpace8, plexStroke, plexSurfaceRaised, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle2Size, plexTitle3Size
- **Native** (19 frames, 57 variables): plexArtOpacity, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexProgressBuffered, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexSelectedMark, plexSelectedStroke, plexSelectedStrokeWidth, plexShadow, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace4, plexSpace40, plexSpace48, plexSpace56, plexSpace8, plexSurfaceRaised, plexTabSelectedFill, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle2Size, plexTitle3Size
- Classic only (7): plexAccent, plexButtonStroke, plexHeadlineSize, plexSmallCornerRadius, plexSpace0, plexSpace60, plexStroke
- Native only (15): plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGlassStepCornerRadius, plexProgressBuffered, plexProgressSeparatorWidth, plexRowTitleSize, plexRowTitleWeight, plexSelectedMark, plexSelectedStroke, plexSelectedStrokeWidth, plexTabSelectedFill

### Appearance

- **Classic** (3 frames, 53 variables): plexAccent, plexAccentBlue, plexAccentCyan, plexAccentGreen, plexAccentIndigo, plexAccentLavender, plexAccentLime, plexAccentMint, plexAccentPink, plexAccentRed, plexAccentSlate, plexAccentTeal, plexAccentViolet, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusText, plexFontFamily, plexHeadlineSize, plexMenuFill, plexProgressCornerRadius, plexProgressFill, plexProgressTrack, plexShadow, plexSmallCornerRadius, plexSpace0, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace40, plexSpace60, plexSpace8, plexStroke, plexSurface, plexSurfaceRaised, plexTabSelectedFill, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle3Size
- **Native** (4 frames, 66 variables): plexAccent, plexAccentBlue, plexAccentCyan, plexAccentGreen, plexAccentIndigo, plexAccentLavender, plexAccentLime, plexAccentMint, plexAccentPink, plexAccentRed, plexAccentSlate, plexAccentTeal, plexAccentViolet, plexArtOpacity, plexAvatarFocusRing, plexAvatarFocusRingWidth, plexBackground, plexBackgroundBottom, plexBadgeCornerRadius, plexBodySize, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusFill, plexFocusRing, plexFocusRingWidth, plexFocusSecondaryText, plexFocusSeparator, plexFocusSeparatorWidth, plexFocusText, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeadlineSize, plexMenuFill, plexNavDim, plexPanelCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexScrim, plexScrimClear, plexSelectedMark, plexSelectedStroke, plexSelectedStrokeWidth, plexShadow, plexSmallCornerRadius, plexSpace12, plexSpace16, plexSpace24, plexSpace32, plexSpace40, plexSpace8, plexStroke, plexSurface, plexSurfaceRaised, plexTabSelectedFill, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle3Size
- Classic only (5): plexButtonCornerRadius, plexSpace0, plexSpace20, plexSpace60, plexTextOnArt
- Native only (18): plexArtOpacity, plexAvatarFocusRing, plexAvatarFocusRingWidth, plexBadgeCornerRadius, plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexNavDim, plexPanelCornerRadius, plexProgressSeparatorWidth, plexScrim, plexScrimClear, plexSelectedMark, plexSelectedStroke, plexSelectedStrokeWidth, plexSpace12

### Theme strips and options

- **Classic** (1 frame, the Classic theme strip, 44 variables): plexAccent, plexAnnotationBackground, plexAnnotationSize, plexAnnotationText, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCalloutSize, plexCaption1Size, plexCaption2Size, plexCardCornerRadius, plexCircleCornerRadius, plexFocusRing, plexFocusRingWidth, plexFontFamily, plexGridColumnGap, plexItemTitleSize, plexPosterCornerRadius, plexProgressFill, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrimClear, plexShadow, plexSpace0, plexSpace100, plexSpace12, plexSpace120, plexSpace16, plexSpace32, plexSpace48, plexSpace56, plexSpace60, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle1Size
- **Native** (1 frame, the Native theme strip, 45 variables): plexAnnotationBackground, plexAnnotationSize, plexAnnotationText, plexArtOpacity, plexBackground, plexBackgroundBottom, plexBodySize, plexButtonCornerRadius, plexButtonFill, plexCaption1Size, plexCardCornerRadius, plexFocusRing, plexFocusRingWidth, plexFocusSeparator, plexFocusSeparatorWidth, plexFontFamily, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexGridColumnGap, plexHeroLogoSize, plexItemTitleSize, plexPosterCornerRadius, plexProgressCornerRadius, plexProgressFill, plexProgressSeparatorWidth, plexProgressTrack, plexRowTitleGap, plexRowTitleSize, plexRowTitleWeight, plexScrim, plexScrimClear, plexShadow, plexSpace0, plexSpace12, plexSpace120, plexSpace16, plexSpace20, plexSpace32, plexSpace40, plexSpace48, plexSpace8, plexTextPrimary, plexTextSecondary, plexTextTertiary
- **Options** (1 frame, `Options / Appearance custom options`, drawn in Classic Dark, 51 variables): plexAccentBlue, plexAccentCyan, plexAccentGreen, plexAccentIndigo, plexAccentLavender, plexAccentLime, plexAccentMint, plexAccentPink, plexAccentRed, plexAccentSlate, plexAccentTeal, plexAccentViolet, plexBackground, plexBodySize, plexCaption1Size, plexCaption2Size, plexFocusRing, plexFocusRingWidth, plexFontFamily, plexGlassClear, plexGlassDarkFrosted, plexGlassFrosted, plexGlassInnerCornerRadius, plexGlassLight, plexGlassRim, plexGlassSolid, plexGlassStepCornerRadius, plexHeadlineSize, plexPosterCornerRadius, plexPosterPlaceholder, plexProgressCornerRadius, plexSampleCornerRadius, plexScrim, plexScrimClear, plexSmallCornerRadius, plexSpace100, plexSpace12, plexSpace16, plexSpace20, plexSpace24, plexSpace32, plexSpace40, plexSpace56, plexSpace8, plexSpace80, plexStroke, plexTextOnArt, plexTextPrimary, plexTextSecondary, plexTextTertiary, plexTitle3Size
- Classic only (11, Classic strip vs Native strip; the Options frame is left out of this comparison): plexAccent, plexCalloutSize, plexCaption2Size, plexCircleCornerRadius, plexSpace100, plexSpace56, plexSpace60, plexStroke, plexSurfaceRaised, plexTextOnArt, plexTitle1Size
- Native only (12, same comparison): plexFocusSeparator, plexFocusSeparatorWidth, plexGlassRimBottom, plexGlassRimMiddle, plexGlassRimTop, plexHeroLogoSize, plexProgressCornerRadius, plexProgressSeparatorWidth, plexScrim, plexSpace20, plexSpace40, plexSpace8
- Bound only by the Options frame, nowhere else in the file: plexGlassClear, plexGlassDarkFrosted, plexGlassFrosted, plexGlassLight, plexGlassRim, plexGlassSolid, plexPosterPlaceholder, plexSampleCornerRadius.

