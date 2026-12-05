# MPVKit-local: how these xcframeworks were made (M17 step 1.1)

**Rung reached: A** (plan L12). Built 2026-12-05 on the dev Mac (Apple silicon, macOS 27.2,
Xcode 27.0 (27A266a), SDK MacOSX27.0, Swift 6.4, Apple clang 21.0.0). **macOS arm64 only. LGPL only.**

This folder is a local Swift package. On the probe branch only, it replaces the `MPVKit` product of
`github.com/mpvkit/MPVKit`. It has the same product (`MPVKit`), targets (`_MPVKit`, `_FFmpeg`) and
module names, so the app keeps `import Libmpv`. `Frameworks/` (29 xcframeworks, about 770 MB) is
gitignored. `checksums.txt` holds two SHA-256s for each xcframework, and `./verify-checksums.sh` checks
them. Nothing is downloaded when the app builds.

## What it bundles

| Component | Version | Source, pinned | Built here? |
|---|---|---|---|
| mpv | `v0.42.0-dev-gfada47d15-dirty` (master; client API **2.7**, has `MPV_RENDER_PARAM_RENDERER` = 23) | `github.com/mpv-player/mpv` commit **`fada47d1580c5a3dce64c19ddeb5393b1757cd24`** (2026-12-04, "demux_mkv: keep the buffers of the content encodings"). Checked 2026-12-05: it was master's HEAD that day (`gh api repos/mpv-player/mpv/commits/master`), and GitHub's compare API `37d7b139af0a00027b46b2435fa7d108014c820f...fada47d1…` answered `status: ahead, ahead_by: 31, behind_by: 0`, so **`37d7b139` (gpu-next in the render API) is an ancestor**. The built header has client API 2.7 and `MPV_RENDER_PARAM_RENDERER` | yes |
| FFmpeg | **n9.1** (libavcodec 63.24.100, libavformat 63.16.100, libavutil 61.19.100), "License: LGPL version 3 or later" | `github.com/FFmpeg/FFmpeg` tag `n9.1` = `74e4393595cf2b5857f0da925c4e0dd74ea306e5` (the version MPVKit PR #89 uses) | yes |
| libplacebo | **7.401.0** = master `bfdb8dec` (2026-11-24) **+ MR 962** (2 commits) | MR 962's head commit **`172aff8282f33867aeceb49ba7c68945566210b4`** (GitLab API `sha`), from `code.videolan.org/kasper93/libplacebo` (the MR's source project) | yes |
| libass | 0.17.5 (with freetype 26.6.20, fribidi 1.0.16, harfbuzz 14.2.0, libunibreak 6.1) | MPVKit's prebuilt release `0.17.5` of `mpvkit/libass-build` | no (fetched) |
| everything else | as pinned in MPVKit's `Package.swift` at `d919424`: openssl 3.3.5, gnutls 3.8.11 (nettle 3.10, gmp 6.2.1), libbluray 1.4.0, libdav1d 1.5.3, libuavs3d 1.2.1, libdovi 3.3.2, lcms2 2.17, MoltenVK 1.4.2 (Vulkan 1.4.357 headers), shaderc 2025.5.0, uchardet 0.0.8, luajit 2.1.0-fix | `github.com/mpvkit/<lib>-build` release assets | no (fetched, checksums checked) |

### libplacebo MR 962 (settled 2026-12-05)

- **Not merged.** The GitLab API (`/projects/videolan%2Flibplacebo/merge_requests/962`) answered
  `state: opened`, `merged_at: null` and `detailed_merge_status: need_rebase`. Title: "shaders: fix the
  texture size of rectangle samplers". Commits: `40abacda59419ceeb237e37e12806c1f441ec16f` and
  `172aff8282f33867aeceb49ba7c68945566210b4` (2026-11-25). It fixes mpv #18903.
- **It is in this build.** On 2026-12-05 the build cloned the MR's source branch `rect_samplers_fix`
  from the fork. **The commit check ran only after the build**: `git rev-parse HEAD` gave
  `172aff82…`, the same sha the GitLab API reports for the MR head. So the code that was built is that
  commit. However, on this run the fork's code (meson files, Python generators) ran before it was
  verified. The recipe below fetches the commit by sha and checks it before anything runs.
- `patches/libplacebo-MR962-1-40abacda.patch` and `-2-172aff82.patch` hold only the diffs of upstream
  commits `40abacda59419ceeb237e37e12806c1f441ec16f` and `172aff8282f33867aeceb49ba7c68945566210b4`,
  without author headers. They are for reference and are not applied separately.
- **Why not v7.387.0 with the MR as a patch:** the MR doesn't apply to `v7.387.0`. `git apply --check`
  fails on the `src/shaders/sampling.c` and `src/shaders.h` hunks, because master moved about 190
  commits between `v7.387.0` and the MR's base `bfdb8dec`. I didn't try a hand port. This libplacebo
  is therefore **unreleased master plus the MR**, version 7.401.0 (mpv requires ≥ 7.387.0).

## LGPL configuration (kept exactly as MPVKit's `MPVKit` product has it)

The flags come from `Sources/BuildScripts/XCFrameworkBuild/main.swift` at MPVKit `d919424`, on the
non-GPL path (`enable-gpl` not passed):

- **mpv:** `-Dgpl=false`. MPVKit's flags are unchanged. This is `mpv-configuration` as read back from
  the built core:
  `-Dlibmpv=true -Dgl=enabled -Dplain-gl=enabled -Diconv=enabled -Duchardet=enabled -Dvulkan=enabled
  -Dmoltenvk=enabled -Djavascript=disabled -Dzimg=disabled -Djpeg=disabled -Dvapoursynth=disabled
  -Drubberband=disabled -Dlibcurl=disabled -Dgpl=false -Dlibbluray=enabled -Dcocoa=enabled
  -Dcoreaudio=enabled -Davfoundation=enabled -Dgl-cocoa=enabled -Dvideotoolbox-gl=enabled
  -Dvideotoolbox-pl=enabled -Dlua=luajit`. `-Dlibcurl=disabled` is our addition (see Deviations).
  Enabled features: avfoundation, cocoa, coreaudio, gl, gl-cocoa, lcms2, libass, libavdevice,
  libbluray, libplacebo, luajit, moltenvk, swift, uchardet, videotoolbox-gl, videotoolbox-pl, vulkan,
  zlib (plus platform basics).
- **FFmpeg:** MPVKit's `ffmpegConfiguers` list is unchanged. It includes `--enable-version3`, static
  builds, and the allow-lists of decoders, demuxers, muxers, encoders and filters.
  - The script adds one `--enable-…` for each dependency it finds: `--enable-gmp --enable-gnutls
    --enable-libfreetype --enable-libharfbuzz --enable-libfribidi --enable-libass --enable-vulkan
    --enable-lcms2 --enable-libplacebo --enable-libdav1d --enable-libuavs3d`.
  - The remaining flags: `--disable-debug --enable-stripping --enable-optimizations --arch=aarch64
    --target-os=darwin --enable-neon --enable-asm --disable-programs --enable-decoder=rawvideo
    --enable-filter=color --enable-filter=lut --enable-filter=testsrc --disable-libcurl`.
  - **No `--enable-gpl`.** `config.h` has `CONFIG_GPL 0`, `CONFIG_NONFREE 0` and `CONFIG_VERSION3 1`.
  - The full configure line is in libavutil's `FFMPEG_CONFIGURATION`, and `ffmpeg-version` reads `n9.1`.
- **Left out:** the `MPVKit-GPL` product, `Libsmbclient` (GPL; not even fetched) and every `*-GPL`
  framework.
- **libplacebo:** mpvkit/libplacebo-build's flags, unchanged: `-Dopengl=enabled -Dvulkan=enabled
  -Dshaderc=enabled -Dlcms=enabled -Dxxhash=disabled -Dunwind=disabled -Dglslang=disabled
  -Dd3d11=disabled -Ddemos=false -Dtests=false -Ddovi=enabled -Dlibdovi=enabled`.

## Checks done

- **`otool -L`:** the xcframeworks are static archives, so `otool -L` on `Libmpv` lists only archive
  members. I ran the check on a test executable linked against this package instead (a scratch
  SwiftPM package; `swift build -c release`).
  - It names **only** these: `/System/Library/Frameworks/…`; `libbz2`, `libiconv`, `libexpat`,
    `libresolv`, `libxml2`, `libz`, `libc++`, `libobjc` and `libSystem` in `/usr/lib`; and the Swift
    runtime libraries.
  - **No GPL-only library, nothing from `/opt/homebrew`, no third-party dylib.**
  - `nm` on it finds no `smbc_`, `x264_`, `x265_`, rubberband, postproc, frei0r, vidstab, xvid, zimg,
    fdk or avisynth symbols.
- **The test executable runs:** `mpv_initialize` returns 0, client API 2.7, `mpv-version` is
  `mpv v0.42.0-dev-gfada47d15-dirty`, `ffmpeg-version` is `n9.1`, and `MPV_RENDER_PARAM_RENDERER` is 23.
- **Fetched xcframeworks:** every zip matched the checksum in MPVKit's own `Package.swift`
  (`swift package compute-checksum`). The 9 built xcframeworks have a single `macos-arm64` slice with
  a minimum of macOS 12.0 (MPVKit's check passed ✅ for each). The 20 fetched ones are MPVKit's
  multi-platform files, unchanged: `macos-arm64_x86_64` plus iOS, tvOS and visionOS slices. Xcode links
  only the macOS slice.
- **libass at run time:** `libass-version` is 24137728 = `0x01705000` = 0.17.5, which matches `ass.h`.
- **Checksums:** `./verify-checksums.sh` on the staged Frameworks/ printed "verify-checksums: OK, 29
  xcframeworks match checksums.txt, no symlink leaves its xcframework".

## How to rebuild (exact commands)

These commands run outside the app repo. Tools needed:
- Xcode 27.
- Homebrew's `pkg-config` (pkgconf 3.0.11), used only behind the stand-in in `patches/tools/`.
- Homebrew's `ninja` 1.13.2 (already installed). **Nothing was installed with Homebrew.**
- `uv`.

`P` is this folder's `patches/` directory, for example `Vendor/MPVKit-local/patches` in the app repo.

```sh
P="$(cd Vendor/MPVKit-local/patches && pwd -P)"    # run from the app repo's root
B=~/Developer/mpvkit-build; mkdir -p "$B/tools/bin" "$B/logs" && cd "$B"

# 1. The build scripts, each pinned by a full sha, plus our changes
git clone https://github.com/mpvkit/MPVKit.git src && git -C src checkout d9194243bdc68b87d8989376ab52aee7da6c8e0b
git clone https://github.com/mpvkit/BuildShared.git && git -C BuildShared checkout 7650d0ed10152776e3c79c778e2ee4f6c03afb26
git clone https://github.com/mpvkit/libplacebo-build.git && git -C libplacebo-build checkout 2e695206593508ce3429ab0807d1962d39a6fc9b
git -C src apply "$P/MPVKit-buildscripts.diff"
git -C BuildShared apply "$P/BuildShared.diff"
git -C libplacebo-build apply "$P/libplacebo-build.diff"

# 2. Host tools, inside the work directory (no system-wide installs). The stand-ins go first on PATH,
#    BEFORE step 3, so the libplacebo build also uses the pkg-config stand-in.
uv venv --python /opt/homebrew/bin/python3.12 tools/venv
uv pip install --python tools/venv/bin/python --require-hashes -r "$P/requirements-build-tools.txt"
git clone --depth 1 --branch 16.7.0 https://github.com/KhronosGroup/glslang.git tools/glslang-src \
  && git -C tools/glslang-src checkout d1af4663be4afac702c852479b233a93272165b9
tools/venv/bin/cmake -S tools/glslang-src -B tools/glslang-build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DENABLE_OPT=OFF -DGLSLANG_TESTS=OFF -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX="$B/tools/glslang"
tools/venv/bin/cmake --build tools/glslang-build -j 6 && tools/venv/bin/cmake --install tools/glslang-build
(cd tools/bin && ln -s ../venv/bin/meson ../venv/bin/cmake . && ln -s ../venv/bin/python3 python3 \
  && ln -s ../venv/bin/python3 python && ln -s ../glslang/bin/glslang ../glslang/bin/glslangValidator . \
  && cp "$P/tools/brew" "$P/tools/wget" "$P/tools/pkg-config" . && chmod +x brew wget pkg-config)
export MPVKB_TOOLS_BIN="$B/tools/bin" PATH="$B/tools/bin:$PATH"
[ "$(command -v pkg-config)" = "$B/tools/bin/pkg-config" ] || echo "STOP: pkg-config stand-in not first on PATH"

# 3. libplacebo with MR 962: put the source in place and verify it BEFORE anything of it runs.
#    The script reuses an existing dist/libplacebo-rect_samplers_fix (BuildShared
#    Sources/BuildShared/Builders/BaseBuild.swift:31-33: `if fileExists(directoryURL) { return }`,
#    directoryURL = dist/<library>-<version> at :26), so it never clones the fork.
LP="$B/libplacebo-build/dist/libplacebo-rect_samplers_fix"; mkdir -p "$LP" && cd "$LP"
git init -q && git fetch --depth 1 https://code.videolan.org/kasper93/libplacebo.git 172aff8282f33867aeceb49ba7c68945566210b4 \
  && git checkout -q FETCH_HEAD
[ "$(git rev-parse HEAD)" = 172aff8282f33867aeceb49ba7c68945566210b4 ] || { echo "STOP: wrong libplacebo commit"; exit 1; }
git submodule update --init --recursive     # the submodules' URLs are upstream GitHub repos (.gitmodules)
git submodule status --recursive | awk '{print $1, $2}' | sed 's/^[-+U]//' | LC_ALL=C sort > "$B/logs/lp-sub.txt"
LC_ALL=C sort > "$B/logs/lp-sub-want.txt" <<'EOF'
74d8a6cb930c68ef617b202c3ff3c59d919e086b 3rdparty/Vulkan-Headers
97b54ca9e75f5303507699d27c6b4f4efe4641a1 3rdparty/fast_float
73db193f853e2ee079bf3ca8a64aa2eaf6459043 3rdparty/glad
15206881c006c79667fe5154fe80c01c65410679 3rdparty/jinja
297fc8e356e6836a62087949245d09a28e9f1b13 3rdparty/markupsafe
242f35efa067a46c595645eeda7b1771ea1f83b1 demos/3rdparty/nuklear
EOF
cmp "$B/logs/lp-sub.txt" "$B/logs/lp-sub-want.txt" || { echo "STOP: libplacebo submodules differ"; exit 1; }
git status --porcelain | grep -q . && { echo "STOP: libplacebo tree not clean"; exit 1; }
cd "$B/libplacebo-build" && swift run --build-path ./.build --package-path Sources/BuildScripts build platform=macos version=7.401.0-mr962 \
  > "$B/logs/libplacebo-build.log" 2>&1
grep -c 'clone --recursive --depth 1 --branch rect_samplers_fix' "$B/logs/libplacebo-build.log"   # must print 0 (see below)
cd "$B"

# 4. Give the local libplacebo to MPVKit's build. Its "zip" dependency step finds the folder and skips the download.
mkdir -p src/dist/libplacebo-7.401.0-mr962 && cp libplacebo-build/dist/release/libplacebo-all.zip src/dist/libplacebo-7.401.0-mr962/libplacebo.zip \
  && (cd src/dist/libplacebo-7.401.0-mr962 && unzip -q -o libplacebo.zip)

# 5. mpv at the pinned commit, with MPVKit's patches 0001 and 0002, in the folder the script reuses
#    (MPVKit Sources/BuildScripts/XCFrameworkBuild/base.swift:114-116, same early return)
M="$B/src/dist/libmpv-master"; mkdir -p "$M" && cd "$M"
git init -q && git fetch --depth 1 https://github.com/mpv-player/mpv.git fada47d1580c5a3dce64c19ddeb5393b1757cd24 && git checkout -q FETCH_HEAD
[ "$(git rev-parse HEAD)" = fada47d1580c5a3dce64c19ddeb5393b1757cd24 ] || { echo "STOP: wrong mpv commit"; exit 1; }
git apply "$B/src/Sources/BuildScripts/patch/libmpv/0001-player-add-moltenvk-context.patch" \
  && git apply "$B/src/Sources/BuildScripts/patch/libmpv/0002-revert-build-static.patch"
cd "$B"

# 6. FFmpeg n9.1, mpv and the fetched dependencies
cd src && MPVKB_NO_FFPLAY=1 MPVKB_NO_CURL=1 MPVKB_SKIP_PATCHES=0003-enable-avfoundation-ao-tvos.patch \
  swift run --build-path ./.build --package-path Sources/BuildScripts build platform=macos version=0.42.0-rungA \
  > "$B/logs/mpvkit-rungA.log" 2>&1
cd "$B"

# 7. Stage: unzip src/dist/release/{Libmpv,Libav*,Libsw*}.xcframework.zip,
#    libplacebo-build/dist/release/Libplacebo.xcframework.zip and the 20 dependency zips (below)
#    into Frameworks/, then run ./verify-checksums.sh
```

**How to tell from the log that the fork was not cloned.** `Utility.launch` echoes every command it
runs to the `swift run` output. Without step 3's folder, `logs/libplacebo-build.log` would contain the
line `/usr/bin/git -c advice.detachedHead=false clone --recursive --depth 1 --branch rect_samplers_fix
https://code.videolan.org/kasper93/libplacebo.git …`. With it, the `grep -c` above prints `0`. The
other `clone` lines in that log are SPIRV-Cross's (`--branch vulkan-sdk-1.4.309.0`). The script then
runs only `git submodule update --init --recursive` in the folder (libplacebo-build `main.swift:120`),
which is a no-op on the already-checked-out submodules, and `python3 -m pip list | grep jinja2`
(`:123`). With the venv's python that finds jinja2, so nothing is installed. Step 3 as written was
**not run** this way on 2026-12-05 (see the libplacebo MR 962 section). The fetch-by-sha itself was
tested: `git init` and `git fetch --depth 1 <fork> 172aff82…` returned that commit, and its tree's
submodule gitlinks are exactly the six commits above. The same test returned `fada47d1…` for mpv.

**Fetched xcframeworks.** These 20 were downloaded from the URLs in MPVKit's `Package.swift` at
`d919424`: `Libcrypto Libssl gmp nettle hogweed gnutls Libunibreak Libfreetype Libfribidi Libharfbuzz
Libass Libbluray Libuavs3d Libdovi MoltenVK Libshaderc_combined lcms2 Libdav1d Libuchardet
Libluajit`. Each was checked with `swift package compute-checksum` against the checksum written there.
All matched, and the zip SHA-256s are also in `checksums.txt`.

**Downloaded build inputs.** The build scripts also fetched the following, for headers and static
libraries during the build (`logs/downloads.log`; SHA-256 of what was received).

- **The build scripts don't verify these `*-all.zip` archives.** `ZipBaseBuild` downloads with `wget`
  and unzips at once. Only the xcframework zips above have checksums upstream.
- On 2026-12-05 I compared the 19 that came from GitHub with GitHub's own asset digests (the `digest`
  field of `gh api repos/mpvkit/<repo>/releases/tags/<tag>`). **All 19 matched.** The 20th line is our
  own libplacebo output.
- To check a download against this list before unpacking:
  `grep -q "^$(shasum -a 256 <file.zip> | cut -d' ' -f1)  " "$P/../BUILD.md" && echo listed || echo NOT LISTED`
  The hash must appear at the start of a line in the block below.

```
cef5c3ff12260528a5971d2bd7bb3bc31ae85fac1235c06eff3de96c28c38aa2  gnutls-build 3.8.11   gmp-all.zip
6e125d9d7be4e09e112950703b0563324f5a05e546782e542b353db360f59b59  gnutls-build 3.8.11   gnutls-all.zip
7c1606e5acdc0be563f5a6bb19cd2fe3e1e93b30154ac22fc2f80bffcf3151c2  gnutls-build 3.8.11   nettle-all.zip
8bc37424aa98fdeac17fd00fbeea7b784a39f1f800cc7f9e0c948d3b169c6f2f  openssl-build 3.3.5   openssl-all.zip
8c118b2c04e2440ecf25ffebfa7952ebb09aba83a71378e3b9ed45dae3a6115a  lcms2-build 2.17.0    lcms2-all.zip
d5e4b6046d0a4198fb97083816348b2229071749de8c429747a9558c325a1d3a  libass-build 0.17.5   libass-all.zip
d5fb41dd3d66c6e433b389a398571b51b8d65f3f9e81f10ee61d5434a647749e  libass-build 0.17.5   libfreetype-all.zip
7ae8cf8c8b16a8b4ebc004f3368044d9baf8454398d18d9e8bc37964b04a2fe6  libass-build 0.17.5   libfribidi-all.zip
ff67179fb84a9a0f34b2ba276c4028823fecd90315cf18496be400cdfc768a3e  libass-build 0.17.5   libharfbuzz-all.zip
a7a9c0afa36e2301eec583e5575c30c1609357045d718565d06faf93abc56617  libass-build 0.17.5   libunibreak-all.zip
c0302f43258ba41d9661dea0be4a7c9c1dd59d30d284ecfbf7319157c8e8a8de  libbluray-build 1.4.0 libbluray-all.zip
5d9ca131372bc9513100dbc43a59582ad1cf7acf6136ad4e6fecd63dc0075d82  libdav1d-build 1.5.3  libdav1d-all.zip
81b85386016a012391c473674ef96e4e494fa76aef2f7b6c102a335e844644f8  libdovi-build 3.3.2   libdovi-all.zip
15a2b0d2b013074cefcfacfcb9df4ea7e5624e76decdb7c3b0556c3068a2816b  libluajit-build 2.1.0-fix libluajit-all.zip
1079da73a292e5b2cea6a02fa2208c4935ead79a98043f81708424510e0ab53f  libshaderc-build 2025.5.0 libshaderc-all.zip
8644c7a8182679dbe762b522356606220bb6d2196a5ec65511eda42ef48b3e7a  libuavs3d-build 1.2.1-fix libuavs3d-all.zip
21407ffd33ce5550f7adf0759c268ac3c8022a90f80b2a9a25e8273fd27814bb  libuchardet-build 0.0.8 libuchardet-all.zip
551bf9ee4e6fe1f9a148a6aef8eff5e5e6e0c0be9dedda2405812023d4a38c60  moltenvk-build 1.4.2  MoltenVK-all.zip (MPVKit)
9f65e1025f49c55394da475e40fbe1da8dbd10382d730ce81ebc4c5ac40104d1  moltenvk-build 1.4.1  MoltenVK-all.zip (libplacebo-build: headers only)
276c92d5576844f62958e08222955b6e73e345a08006f5c962f23e823f96be55  local                 libplacebo-all.zip (step 3's output)
```

**Other clones made by the scripts.** libplacebo-build also cloned SPIRV-Cross `vulkan-sdk-1.4.309.0`
(`2c32b6bf86f3c4a5539aa1f0bacbd59fe61759cf`). Its own static libraries are not packaged. libplacebo's
submodules are the six listed in step 3.

**PyPI build tools.** These are pinned by SHA-256 in `patches/requirements-build-tools.txt`: meson
1.9.1, cmake 3.31.6, jinja2 3.1.6 and markupsafe 3.0.4. The hashes come from PyPI's JSON API for those
exact versions: the sdist, plus the pure or macOS arm64 wheel. The `--require-hashes` install was
tested in a fresh venv. The original 2026-12-05 build venv installed the same versions without hashes.

## Patches

**To mpv** (MPVKit's own, in `Sources/BuildScripts/patch/libmpv/`):
- `0001-player-add-moltenvk-context` (adds `-Dmoltenvk` and a MoltenVK Vulkan context) **applied
  cleanly**.
- `0002-revert-build-static` (Swift build via the old frontend) **applied cleanly**.
- `0003-enable-avfoundation-ao-tvos` was **skipped**. It no longer applies to master, where
  `ao_avfoundation.m` was rewritten. Every hunk is either an `#if !TARGET_OS_IPHONE` guard or a change
  to a log string, so it does nothing on macOS.
- Note for the plan's finding D ("none in coreaudio"): 0003 does touch `ao_coreaudio_chmap.c/.h`,
  `ao_coreaudio_properties.c` and `ao_coreaudio_utils.c/.h`, but only with those iOS/tvOS guards.

**To libplacebo:** MR 962 (above). Nothing else.

**To FFmpeg:** none to the source. Before building, MPVKit's script itself rewrites
`kCVPixelBufferOpenGLESCompatibilityKey` and `kCVPixelBufferIOSurfaceOpenGLTextureCompatibilityKey`
to `kCVPixelBufferMetalCompatibilityKey` in `libavcodec/videotoolbox.c`. This is unchanged upstream
behaviour, as in MPVKit's releases.

**To the build scripts** (in `patches/*.diff`; every change is marked `mpvkit-build`):

- **`MPVKit-buildscripts.diff`:**
  - Versions: mpv `master` via `MPVKB_MPV_REF`, FFmpeg `n9.1`, libplacebo `7.401.0-mr962` (local).
  - macOS **arm64 only**.
  - `MPVKB_TOOLS_BIN` goes first on the scripts' fixed `PATH`.
  - Libsmbclient is fetched only for GPL builds.
  - `MPVKB_NO_FFPLAY`: ffplay needs Homebrew SDL2; the same library components stay enabled.
  - `MPVKB_NO_CURL` (see Deviations) and `MPVKB_SKIP_PATCHES`.
  - `libavutil/libm.h` is copied only if present. **FFmpeg n9.1 removed it, and MPVKit PR #89 as it
    stands crashes there after FFmpeg builds**: "The file “libm.h” couldn’t be opened".
- **`BuildShared.diff`:** the same `PATH` and arm64-only changes.
- **`libplacebo-build.diff`:** use the local BuildShared, whose `Package.swift` would otherwise track
  BuildShared's unpinned `main` branch. It also sets the version name `rect_samplers_fix` (it names the
  folder the script reuses) and points to the MR 962 source project, which is used only if that folder
  is missing.
- **`patches/tools/`:**
  - `brew` refuses and logs. The scripts call `brew install` for anything missing: they asked for nasm
    and sdl2 6 times each, and both were refused. Neither is needed here.
  - `wget` calls curl and logs every URL.
  - `pkg-config` is Homebrew's pkgconf with `/opt/homebrew/lib/pkgconfig` and the like removed from
    the search path. Only Homebrew's `os/mac/pkgconfig` stubs for macOS's own SDK libraries stay
    (zlib, libxml-2.0, expat, bzip2, libcurl).
- **`patches/requirements-build-tools.txt`:** the hash-pinned PyPI tools.

**What the pkg-config stand-in covered on 2026-12-05:**
- **It covered the FFmpeg and mpv builds only.** The libplacebo build (step 3) ran before the
  stand-in existed. meson used `/opt/homebrew/bin/pkg-config` (log: "Found pkg-config: YES
  (/opt/homebrew/bin/pkg-config)"), with `/opt/homebrew/lib/pkgconfig` on the search path after the
  build's own folders.
- **Nothing leaked.** meson-log.txt shows `PKG_CONFIG_LIBDIR` starting with the build's own lcms2,
  spirvcross, shaderc, vulkan and dovi folders. Every dependency (shaderc 2023.8.1, vulkan 1.4.334,
  lcms2 2.17, dovi 3.3.2) resolved there. `libplacebo.pc` names nothing else.
- The recipe now installs the stand-in in step 2, before step 3. libplacebo-build's meson cross file
  names `pkg-config` by name (`pkg-config = 'pkg-config'`), so it resolves through `PATH`. That this
  step uses the stand-in is **unverified until the next rebuild**: look for "Found pkg-config: YES
  (…/tools/bin/pkg-config)" in `dist/libplacebo-rect_samplers_fix.log`.

## Deviations from MPVKit's scripts and from the plan

1. **libplacebo is master plus MR 962, not v7.387.0 plus a patch**, because the MR doesn't apply to the
   tag. On this run the fork's branch was cloned and verified only afterwards (see the MR 962 section);
   the recipe now verifies first.
2. **libcurl is off in mpv and FFmpeg** (`MPVKB_NO_CURL`; the coordinator decided this on 2026-12-05).
   - mpv master autodetects the system libcurl. It then serves every `http(s)` URL through its own
     libcurl stream instead of FFmpeg's (manual: "Network backend (libcurl)"; `--curl-enabled`
     defaults to yes).
   - That would change the app's network path for Live TV and antenna streams. For example,
     `stream-lavf-o=max_redirects=0` is an FFmpeg option. It would also change the plan's L15/L16
     assumptions.
   - FFmpeg n9.1 also autodetects libcurl. In FFmpeg it is a protocol used only with `prefer_libcurl`,
     and it would add `-lcurl` to the link.
3. **MPVKit's patch 0003 was skipped** (it does nothing on macOS; see Patches).
4. **No ffplay.** Programs are never shipped, and the library components are unchanged.
5. **glslang 16.7.0 was built from source as a host tool.** MPVKit's script would `brew install
   glslang`. With it, FFmpeg's Vulkan filters compile as in MPVKit's own builds
   (`CONFIG_AVGBLUR_VULKAN_FILTER 1`). `spirv-headers` were not provided, so FFmpeg's "swscale SPIR-V
   backend" is off (a configure warning). Whether MPVKit's CI has it is **unverified**: check their
   build log.
6. **No `--enable-libshaderc` in FFmpeg's configure line.** This is an upstream change: FFmpeg n9.x
   removed `--enable-libshaderc` and `--enable-libglslang` (the n9.1 `configure` has neither option;
   MPVKit's script comment cites commit 062de19). Vulkan shaders are now compiled at build time with
   glslang (item 5). libshaderc is still linked for libplacebo.
7. **mpv's configuration has no `-Dcplayer=false`.** MPVKit's script adds it only when the build arch
   can't run on the build machine. On an arm64 Mac building arm64 (as in MPVKit's own macOS CI), it is
   left out.
   - So meson also built the `mpv` command-line player (`dist/libmpv/macos/scratch/arm64/mpv`, not
     packaged).
   - mpv's `meson.build` builds `libmpv` from the same `sources` whether or not `cplayer` is on
     (`library('mpv', sources, …)`). The static `Libmpv` archive is the library and nothing else; only
     the extra executable differs.

## Unverified (and how to check)

- **gpu-next through the render API with this libplacebo:** whether it works on GL 4.1 with
  VideoToolbox frames, and whether MR 962 removes mpv #18903's shader errors. Only a real render
  context can tell (step 1.2 or 2.x). Play an HEVC 10-bit file with `MPV_RENDER_PARAM_RENDERER` =
  gpu-next and `hwdec=videotoolbox`, and look for shader compile errors in the MPV log.
- **libplacebo master's own regressions:** it is unreleased (7.401.0). I didn't check upstream CI
  status for `bfdb8dec` (see the GitLab pipelines page for that commit).
- **MoltenVK versions:** MPVKit links 1.4.2, but libplacebo-build compiled against 1.4.1's headers
  (libplacebo also has its own Vulkan-Headers 1.4.345). `vo=libmpv` with OpenGL doesn't use Vulkan, so
  a mismatch would show only on a Vulkan path.
- **Step 3 of the recipe:** that it uses the pkg-config stand-in, and that its log shows no clone of
  the fork. Both hold only from the next rebuild on.

## Notes for the app

- **Never set `load-unsafe-playlists=yes` in the probe (or anywhere).** mpv master has an `env://`
  stream ("Read the environment variable as source data", `stream/stream_env.c`). Its origin is
  `STREAM_ORIGIN_DIRECT`, so a playlist from the network can't open it unless unsafe playlists are
  allowed.
- **These binaries embed this Mac's build paths**, including the user name. `mpv-configuration`
  contains the SDK path and `--cross-file=<work dir>/…/crossFile.meson`, and the other libraries carry
  similar paths. A Dev build made from them must not be attached to a public release or handed out.
- **If MMTVL Dev were ever distributed,** its third-party notices must point to these modified sources:
  - mpv `fada47d1` with MPVKit's patches 0001 and 0002;
  - libplacebo `172aff82` (master plus MR 962);
  - FFmpeg n9.1 (LGPL v3+) and MPVKit's prebuilt libraries at their tags.
  
  The relink offer must cover this package. Today's notices describe MPVKit 1.0.0.

## Time log (time box: about 4 hours)

| Rung | Start | End | Spent | Result |
|---|---|---|---|---|
| research (MPVKit, PR #89, mpv, libplacebo MR 962) and tool setup | 02:35 | 02:38 | ~5 min | |
| A: libplacebo (MR 962 head) | 02:38 | 02:39 | ~2 min | built |
| A: FFmpeg n9.1 + mpv master | 02:39 | 02:53 | ~15 min | 3 failed runs fixed (libass/zlib pkg-config, n9.1 `libm.h`, patch 0003), one re-run without libcurl |
| A: staging, link test, checksums, this file | 02:53 | 02:56 | ~3 min | done |
| **Total** | 02:35 | 02:56 | **~21 min** of the ~4 h box | rung A |
| Fix round after QA and security review (recipe, checks, notes; no rebuild) | | | | see the report |
