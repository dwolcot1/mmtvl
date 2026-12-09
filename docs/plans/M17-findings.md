# M17 findings: Plex playback on the mini

Report of the spike in [M17-plex-playback-spike.md](archive/M17-plex-playback-spike.md), step 4.5.
Written 2026-12-09 (**decision: go**, the user, the same day) from the probe's records (two sittings at the TV on the Mac mini, Dev builds 54
and 55, and two runs on the dev Mac) and the user's notes. Files are named by class only. Marks:
**measured** (in a record or the log), **seen** (the user, at the TV), **inferred** (a reading of
the evidence, not checked), **not tested**.

## Summary

- **Direct play works** for every class the library has, through MMTVL's own player path
  (libmpv render API in a `CAOpenGLLayer`, D22): SDR, HDR10, Dolby Vision profiles 7 and 8.1,
  H.264, HEVC, MPEG-2, VC-1, AV1, interlaced, with first frames in 0.2–0.9 s. The user rated the
  picture, sound, subtitles and lip sync good and closed the Plex HTPC comparison with "I haven't
  seen anything that makes me regret".
- **Lossless audio arrives as 7.1 PCM over HDMI** (TrueHD, DTS-HD MA, and the beds of Atmos and
  DTS:X) with mpv's CoreAudio output, which needed our own newer mpv (Q29). No passthrough was
  tried.
- **Transcoding works** once the request names a client identity the server knows and carries its
  own HLS target. 1080p SDR converts at 4–5× with hardware decoding; **4K Dolby Vision converts in
  software at about 0.8× and stalls**, which no client change fixes: that class must direct-play.
- **D62's numbers:** 864 posters; 14.5 / 28.1 / 55.3 MB for the whole library at three sizes;
  cold fetches 115–425 ms (p50), warm 2–8 ms; decoding 0.4 ms. The user picked **grid B** (the
  windowed SwiftUI grid). Grid frame times on the mini were **not measured**.
- **Open problems for M18:** one heavy remux can't seek (its index is missing: inferred); a held
  direction in the poster grid stutters and scrolls too fast; macOS can move the sound to the
  mini's own speakers after the display wakes; the server refuses a direct-play decision when the
  chosen audio track isn't the first.

## What was tested

| | |
|---|---|
| Player | Rung A of the plan: our own LGPL libmpv from mpv master `fada47d1` (client API 2.7, the render API's `gpu-next`), FFmpeg n9.1, libplacebo 7.401.0 (master `bfdb8dec` + MR 962), libcurl off. Production MMTVL still ships MPVKit 1.0.0 (mpv 0.41). |
| Builds | MMTVL Dev 1.4.1 builds 54 and 55 (notarized), branch `m17-probe`, never merged. |
| Mac mini | macOS 27.2.1, HDMI to the AV receiver, then the TV: an SDR 1080p plasma. The display lists 60 and 50 Hz only. |
| Server | The user's Plex Media Server on the wired LAN, over https. It names `dxva2` as its hardware decoder. |
| Records | 31 playbacks on the mini (12 in the first sitting, 19 in the second), 15 on the dev Mac; poster runs on both; grid scripts on the dev Mac only. |

## Picture, by class

All direct playbacks drew with `gpu-next` at 60 Hz. "Hardware" is the client's decoder.

| Class | Hardware decode | Verdict (the user) | Notes |
|---|---|---|---|
| 1080p H.264 SDR film, 24 fps, 30–50 Mb/s | yes | good | 0 dropped frames when no option was changed. |
| 2160p HEVC HDR10, ~74 Mb/s remux | yes | good (first sitting) | Tone-mapped to SDR. Its seek test failed: see *Seeking*. |
| 2160p HEVC Dolby Vision profile 7 | yes | good | Tone-mapped to SDR; first frame 0.3–0.9 s. |
| HEVC Dolby Vision profile 8.1 | yes | good | mpv logs "Multiple Dolby Vision RPUs" at load; no visible effect. |
| 1080p "60 fps" H.264 | no (VideoToolbox refused it) | good | **Measured:** 29.97 frames per second reached the screen, so 60-frame motion wasn't confirmed; likely interlaced-type material (inferred). 6 dropped frames. |
| 1080i H.264, 29.97 | no (VideoToolbox refused it) | good | Played **without a deinterlacer** (the probe sets none); 24 dropped, 20 mistimed. |
| 1080p MPEG-2 | no (software) | good | 0 dropped. |
| 1080p VC-1 | no (software) | good | 0 dropped. |
| 1080p AV1, ~2.7 Mb/s | yes | good | Two short stalls (0.4 s in all) while seeking by hand. |
| HLG, Dolby Vision profiles 5 and 8.4 | – | **not tested** | The library has no such file ("20 of 23 classes have files"). Profile 5 is the one the old renderer shows green and purple. |

**Against Plex HTPC:** the six-file side-by-side (Part C) was not run. The user closed it:
nothing seen in two sittings made them prefer Plex HTPC.

**Picture options (second sitting, one Dolby Vision 7 file):**

- **Renderer** (`gpu-next`, `gpu`, default): no visible difference (seen). The records can't show
  one either: each switch reloads the file and resets the counters. Every switch to `gpu` logged
  one OpenGL `INVALID_FRAMEBUFFER_OPERATION`. The default is `gpu-next`.
- **Target peak** (auto, 100, 203): auto and 203 look the same, 100 is brighter; no preference
  (seen). No brightness measure exists. 25 changes in 50 s cost 125 dropped frames: each change
  rebuilds the tone mapping (inferred). The setting stayed at 100 for the rest of the sitting.
- **Tone-mapping curve** (first sitting, all 12): auto is best (seen). Fast changes stalled
  drawing for 0.4 s with two audio underruns.
- **Interpolation:** no clear difference (seen). Drops appeared in the playbacks where it was
  toggled, but those were also the software-decoded ones; nothing attributes them.

On this TV the options give the user nothing to choose by. **For M18:** ship "auto" everywhere and
put renderer, target peak and curve in an advanced menu during playback or under Settings → Plex
(the user's request), changed one step at a time, never animated.

## Sound

| Source | What left the mini (measured) | Verdict |
|---|---|---|
| TrueHD 7.1, TrueHD Atmos | 8-channel PCM over HDMI, layout 7.1 | good |
| DTS-HD MA 5.1 / 7.1 | 8-channel PCM, 7.1 (5.1 sources in a 7.1 layout) | good |
| DTS:X (DTS-HD MA core) | 8-channel PCM, 7.1 | good |
| E-AC-3, E-AC-3 Atmos, AC-3 5.1, DTS 5.1 | 8-channel PCM, 7.1 | good |
| Stereo (AC-3 2.0, DTS 2.0) | 2-channel PCM | good |

- `current-ao` was `coreaudio` in every record: mpv 0.41's macOS 27 fault (Q29) is gone in this
  build.
- Atmos and DTS:X objects are not rendered: the bed plays (inferred from the decoder; the 7.1
  output is measured).
- **Lip sync: good** (seen).
- **Not tested:** passthrough of AC-3 and DTS (no playback selected it; `audio-spdif` was empty in
  every record); the speaker walk (the build's FFmpeg has no `lavfi` input; the user dropped it);
  what the receiver's display showed (not reported), so "the receiver got 7.1 PCM in the right
  channel order" rests on the mini's output record and the user's "audio seems fine".
- **Fault found:** in the first sitting the display's wake moved macOS's default output to the
  mini's built-in speakers, and two playbacks went there in stereo until the user chose the HDMI
  output. In the second sitting all 19 playbacks went to HDMI. **For M18:** name the HDMI device
  for Plex playback instead of following the default, or warn when the output isn't HDMI.

## 24 fps film

The display offers no 24 Hz mode, so no mode switch was possible or tested. 24 fps on 60 Hz:
"fine" (seen), with and without interpolation. **For M18:** no refresh-rate switching on this
setup; keep interpolation off by default.

## Subtitles

- PGS, SRT and ASS: good (seen). Brightness over tone-mapped HDR was not judged apart.
- **Sidecar subtitles: not tested.** The probe never loads a sidecar file, so that class's
  playback showed only embedded tracks. M18 must add the server's sidecar streams itself.

## Start, seek and resume

- **First frame, direct play:** 160–911 ms on the mini (measured, 28 playbacks).
- **Resume from 40 %:** 340 ms (AV1 1080p) and 631 ms (Dolby Vision 8.1).
- **Seeks by hand, direct play:** 22–123 ms for 1080p files; 47–678 ms for 4K Dolby Vision 7 at
  ~67 Mb/s.
- **The seek test** ran clean on the dev Mac (20 seeks, median 323 ms, slowest 814 ms).
- **On the mini, the seek test on the heavy HDR10 remux failed:** none of four seeks finished
  within the probe's 15 s limit, and no frame was drawn after the first one (inferred from the
  draw count). The user saw it as "really slow". At load mpv reported that this file's MKV index
  (Cues) isn't where the file says it is; no other file logs that, and another 4K file at a
  similar bitrate seeks in under a second. **Inferred:** without an index mpv reads forward
  through the file to the target. Check with `mkvinfo` on the file, or mpv `-v`. **For M18:** a
  seek needs a timeout and a way out (stay at the old position, or restart at the offset), and
  such files may need remuxing on the server.
- **Stalls in direct play:** 3 of 19 playbacks in the second sitting (1.3 s, 2.6 s, 0.4 s), all
  with many seeks by hand; stalls aren't time-stamped, so they can't be tied to the seeks.

## Transcoding

**The decision request.** MMTVL's own identity (platform "macOS") gets **400**: the server has no
client profile for it. With `X-Plex-Client-Profile-Name: Generic`, or platform `Chrome`, it
answers 200, but can convert only when the request also carries an HLS target in the query:
`X-Plex-Client-Profile-Extra` =
`add-transcode-target(type=videoProfile&context=streaming&protocol=hls&container=mpegts&videoCodec=h264&audioCodec=aac,ac3,eac3&replace=true)`,
percent-encoded, the same on the decision and on `start.m3u8`. A 200 is not a success: read the
codes. General 1001 with transcode 1001 means it can convert; 1000 / 1000 means direct play (with
an `add-direct-play-profile`); 2000 / 3000 / 4005 means neither. The grammar is proprietary; the
sources were the plex-api crate and forum threads, confirmed on the user's server.

**The three checks on a 1080p H.264 SDR file (~48 Mb/s, TrueHD 7.1), all worked (seen and
measured):**

| | 1080p 8 Mb/s | AC-3 audio | No container change |
|---|---|---|---|
| Video / audio | converted / E-AC-3 | copied / AC-3 | copied / E-AC-3 |
| Server speed, mean | 5.3× | 10.9× | 4.5× |
| Hardware on the server | decode `dxva2`, no encoder named | none named | none named |
| First frame | 0.7 s | 1.0 s | 1.5 s |
| Stalls | 0 | 0 | 0 |
| Seeks (inside mpv's cache) | 26–38 ms | – | 31–38 ms |

Every session was stopped and the server answered 200 (log).

**4K HEVC Dolby Vision 7, ~69 Mb/s, to 1080p 8 Mb/s (dev Mac run):** first frame 2.6 s, **8
stalls, 10.5 s in 143 s**, server speed 0.83× with no hardware engine named, never more than 4 s
ahead of playback; one seek took 5.3 s. **Proven:** the server's conversion is the limit, not the
client or the network (the same file direct-plays in 0.3 s). **Likely:** it decodes and tone-maps
in software. Hardware transcoding is a server setting: the user's call.

**For M18:** always direct-play what the mini can decode (everything tested); seek in a transcode
by restarting the session at the offset; send the server timeline and ping while playing (the
probe was read-only and sent none; what real clients send is **unverified**); tell the server
which audio stream is selected, because three files' direct decisions were refused (4005: "not
the first audio stream") and the probe played them anyway.

## D62: posters and the grid

**Posters (measured on the mini, second sitting; the whole library, 864 items, no failure):**

| Size requested | At a time | Cold p50 / p95 | Warm p50 / p95 | Whole library |
|---|---|---|---|---|
| 218 × 327 | 4 | 115 / 270 ms | 2.0 / 2.4 ms | 14.5 MB |
| 326 × 489 | 8 | 134 / 311 ms | 2.7 / 3.7 ms | 28.1 MB |
| 488 × 732 | 16 | 425 / 852 ms | 7.9 / 11.5 ms | 55.3 MB |

- About 17 / 33 / 64 KB per poster. D62's estimate (40 KB a poster) holds at the middle size;
  keeping the whole library on disk costs tens of MB, not hundreds.
- **Concurrency:** 8 at a time was the fastest wall time (17.5 s for the library, against 30.5 s
  at 4); at 16 the server's per-poster time triples. Use 8.
- **Decode:** 0.4 ms p50, thumbnail or full; about 250 MB if every poster were held decoded,
  which is why D62 holds only a window.
- Once the server has made a size, it answers in 2–8 ms: the first sitting's "cold" pass was
  really warm for that reason.

**The grid (Q45).** The user tried all three by hand on the mini: **only grid B, the windowed
SwiftUI grid, works well**; every margin (1, 2, 4) was fine. Their complaints about B: holding a
direction looks like a stutter, the scroll is too fast to see what passes, and the animation
could be smoother.

- **Not measured on the mini:** no grid script ran, so there are no frame times, blank-cell counts
  or memory figures from the TV. The only script numbers are the dev Mac's, at margin 1: all three
  grids held 16.67 ms at p99 (frames over 1.5×: lazy 1, windowed 0, collection view 10) at
  59–64 MiB, with blank cells seen in all three (619 / 726 / 503 samples).
- **So D62's margin and memory limit are not answered** by measurement: no setting was shown to
  keep blank cells at 0. M18's QA has to measure them on the mini, as D62 already requires.
- **The stutter's cause is a hypothesis:** each row change starts a new 0.3 s spring animation and
  the grid doesn't know a press is a repeat, so a held key gives start-stop motion. **For M18:**
  constant-speed scrolling while a key is held, with a speed cap; log frame intervals during a
  held scroll to confirm.
- **Does it need 59.94 Hz?** No: the interface draws at the display's 60 Hz either way.

## Answers to the master plan's questions

| Question | Answer |
|---|---|
| **Q41** HDR and Dolby Vision tone-mapped to SDR through the render API | **Yes for HDR10, DV 7 and DV 8.1** with `gpu-next` and VideoToolbox, at 4K with 0 dropped frames when options are left alone; "auto" looks best. DV 5, DV 8.4 and HLG: not answered, no files. Against Plex HTPC: not compared side by side; the user has no regrets. |
| **Q42** Lossless audio | **Yes as 7.1 PCM** over HDMI with mpv's CoreAudio output (TrueHD, DTS-HD MA). Channel order by speaker: not answered (no speaker walk; the user hears nothing wrong). Bitstreaming: not tested. |
| **Q29** mpv ≥ 0.42 on macOS 27 | Confirmed fixed in our build: `coreaudio` in every record, no channel-layout error. |
| **Q45** SwiftUI grid or `NSCollectionView` | **SwiftUI, windowed (grid B)**, by the user's hand test on the mini; the collection view had the most late frames on the dev Mac. Frame times on the mini: not answered, no script ran. |
| **D62's numbers** | Above. Sizes, fetch times, concurrency (8) and decode times: answered. Margin and memory limit: not answered. |
| 24 fps on 60 Hz | Fine to the user; no 24 Hz mode exists on this display. |
| Subtitles | PGS, SRT, ASS good. Sidecar: not answered, the probe doesn't load them. |
| Seeking and resume | Fast, except one remux with a broken index, which can't seek. |
| What the server does when it must transcode | Works with the right request; fast for 1080p SDR; too slow for 4K Dolby Vision on this server. |

## What couldn't be tested, and why

- HLG, Dolby Vision 5 and 8.4: no files in the library.
- Sidecar subtitles, deinterlacing, passthrough: the probe doesn't do them.
- The speaker walk: no `lavfi` input in the build; dropped by the user.
- The receiver's display during playback: not reported.
- Grid scripts, the Plex HTPC side-by-side and the DTS-HD MA repeat: not run; the last two closed
  by the user.
- True 60 fps video: the library's "60p" file delivers 29.97 frames per second.
- The server's dashboard after the transcode checks: not looked at; the stop requests answered 200.

## What M18 must decide

1. **Which mpv ships (Q47).** Everything good in this report came from our own build of mpv
   master with `gpu-next` and the CoreAudio fix. MPVKit 1.0.0 (mpv 0.41) has neither. Shipping the
   client means shipping our own LGPL libmpv, or waiting for an MPVKit release with mpv 0.43; and
   it moves Live TV to the same mpv, which needs its own re-test.
2. **The client identity and profile** sent to the server (the Generic profile plus our own HLS
   target worked), and timeline reporting.
3. **Direct play first**, with a transcode only when asked for (bitrate limits, remote use).
4. **The audio device:** follow macOS's default or pin HDMI.
5. **Picture options:** "auto" by default; an advanced menu for the rest.
6. **The grid:** grid B, with a held-key scroll designed and measured on the mini.
7. **Seek failures:** a timeout and a recovery path.
8. **A deinterlacer** for interlaced files, and software decoding for what VideoToolbox refuses.
9. **Refresh-rate switching:** nothing to do on this display.
10. **Sign-in (JWT):** not touched by the spike; the existing plex.tv link sign-in was used.

## Measurement gaps in the probe

Records carry no build number; stalls aren't time-stamped; counters reset when the renderer
reloads; a seek that times out is only a missing value; nothing is sampled while a seek is open;
the transcode stop's result is only in the log; zero-speed readings from the server aren't
counted apart; there is no audio-underrun counter. mpv also prints `h264: sps_id 1 out of range`
about once a second on two H.264 files, with no dropped frames.
