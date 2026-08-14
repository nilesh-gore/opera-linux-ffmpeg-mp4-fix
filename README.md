# README — Opera Linux H.264 / HTML5 Video Fix

## Opera H.264 / HTML5 Video Codec Fix for Linux

This project provides a simple workaround for **Opera Stable on Linux** when H.264/MP4 videos fail to play with errors such as:

```text
FFmpegDemuxer: no supported streams
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
```

It installs a compatible `libffmpeg.so` into Opera's `lib_extra` directory so Opera can use the FFmpeg codec library for supported media formats.

---

## ⚠️ Important

This fix is **version-dependent**.

The included script currently uses:

```text
NW.js FFmpeg: 0.113.0
Chromium: 150
Architecture: Linux x86_64
```

It was tested with an Opera installation reporting:

```text
Opera: 134.0.5954.56
Chromium/Chrome: 150.0.7871.224
```

Because Opera and Chromium are updated frequently, a different Opera version may require a different `libffmpeg.so`.

**Do not assume this exact FFmpeg library is compatible with every future Opera release.**

---

## The Problem

Some Linux installations of Opera may be unable to decode certain proprietary media codecs, particularly H.264.

For example, Opera may display an error similar to:

```text
FFmpegDemuxer failed to create a valid/supported
video decoder configuration
```

followed by:

```text
FFmpegDemuxer: skipping invalid or unsupported video track
```

and:

```text
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
```

The video itself may be perfectly valid.

For example, FFmpeg may successfully identify it as:

```text
Video: h264
Pixel format: yuv420p
```

while Opera's media pipeline refuses to decode it.

---

## What This Fix Does

The script:

1. Checks that Opera Stable is installed.
2. Checks that Opera is not currently running.
3. Downloads the required NW.js FFmpeg package.
4. Extracts `libffmpeg.so`.
5. Creates Opera's:

```text
lib_extra
```

directory if necessary.
6. Installs:

```text
libffmpeg.so
```

into:

```text
/usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/
```

7. Checks the installed library and its dependencies.

It **does not replace Opera's main executable** or modify Opera's original bundled files.

---

## Requirements

This version expects:

* Linux
* 64-bit x86 (`x86_64`)
* Opera Stable installed from the standard Linux package
* `wget`
* `unzip`
* `sudo`

The standard Opera installation path is expected to be:

```text
/usr/lib/x86_64-linux-gnu/opera-stable/
```

---

## Installation

Download or copy the script:

```bash
chmod +x fix-opera-video.sh
```

Run:

```bash
./fix-opera-video.sh
```

The script will ask for your `sudo` password when necessary.

---

## After Installation

Completely close Opera and start it again:

```bash
opera
```

Then test the video that previously failed.

You can also test an H.264 MP4 file directly:

```text
file:///path/to/video.mp4
```

---

## Verify the Installation

Check that the library exists:

```bash
ls -lh /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

You should see a file around a few megabytes in size.

You can also check its dependencies:

```bash
ldd /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so | grep "not found"
```

If nothing is printed, there are no missing shared-library dependencies reported by `ldd`.

---

## Troubleshooting

### Opera is still running

The script intentionally refuses to modify the installation while Opera is running.

Close Opera completely and run the script again.

You can check with:

```bash
pgrep -a opera
```

If necessary:

```bash
killall opera
```

---

### `libffmpeg.so` is installed but video still doesn't work

Check your Opera version:

```bash
/usr/lib/x86_64-linux-gnu/opera-stable/opera --version
```

Then check the Chromium version embedded in Opera:

```bash
strings /usr/lib/x86_64-linux-gnu/opera-stable/opera \
  | grep -oE 'Chrome/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' \
  | sort -u
```

The FFmpeg library needs to be compatible with the Chromium version used by Opera.

---

### `head~: command not found`

If you see:

```text
Command 'head~' not found
```

you accidentally typed `~` after `head`.

Use:

```bash
head
```

not:

```bash
head~
```

---

## Uninstall / Revert

The fix can be removed without reinstalling Opera:

```bash
sudo rm -f /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

If the directory is empty afterward:

```bash
sudo rmdir /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra 2>/dev/null || true
```

Restart Opera.

---

## Disclaimer

This is a community workaround for Linux media playback compatibility.

The `libffmpeg.so` binary is provided by the **NW.js FFmpeg prebuilt project**, not by Opera.

Use a codec binary appropriate for your browser/Chromium version. Installing an incompatible library can cause media playback problems or other unexpected behavior.

---

## Credits

* **Opera** — browser
* **FFmpeg** — multimedia framework
* **NW.js FFmpeg prebuilt** — provides the prebuilt `libffmpeg.so`

The current script downloads:

```text
0.113.0-linux-x64.zip
```

from the NW.js FFmpeg prebuilt releases.

---

## License / Distribution

This README describes the installation procedure and workaround. Check the licenses of Opera, FFmpeg, NW.js, and the distributed `libffmpeg.so` before redistributing binaries themselves.
