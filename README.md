# Opera Linux FFmpeg MP4 Fix

A simple workaround for **Opera Stable on Linux** when H.264/MP4 videos fail to play with errors such as:

```text
FFmpegDemuxer: no supported streams
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
```

This fix installs a compatible `libffmpeg.so` into Opera's `lib_extra` directory.

## ⚠️ Important

This fix is **version-dependent**.

The included script currently uses:

```text
NW.js FFmpeg: 0.113.0
Chromium: 150
Architecture: Linux x86_64
```

It was tested with:

```text
Opera: 134.0.5954.56
Chromium: 150.0.7871.224
Ubuntu Linux x86_64
```

A different or newer Opera version may require a different FFmpeg build.

## Problem

Opera on some Linux installations may fail to decode H.264 video even though the video itself is valid.

For example, FFmpeg can identify the file as:

```text
Video: h264
Pixel format: yuv420p
```

while Opera reports:

```text
FFmpegDemuxer failed to create a valid/supported
video decoder configuration
```

and:

```text
FFmpegDemuxer: skipping invalid or unsupported video track
```

followed by:

```text
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
```

## Fix

The script:

1. Checks for Opera Stable.
2. Checks that the system is `x86_64`.
3. Makes sure Opera is completely closed.
4. Downloads the compatible NW.js FFmpeg package.
5. Extracts `libffmpeg.so`.
6. Creates Opera's `lib_extra` directory.
7. Installs `libffmpeg.so`.
8. Checks the installed library and its dependencies.

The library is installed at:

```text
/usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

The script does **not** replace Opera's main executable or modify Opera's original bundled files.

## Requirements

* Linux x86_64
* Opera Stable
* `wget`
* `unzip`
* `sudo`

The script expects the standard Opera installation path:

```text
/usr/lib/x86_64-linux-gnu/opera-stable/
```

## Installation

Clone the repository:

```bash
git clone https://github.com/nilesh-gore/opera-linux-ffmpeg-mp4-fix.git
cd opera-linux-ffmpeg-mp4-fix
```

Make the script executable:

```bash
chmod +x fix-opera-ffmpeg-mp4.sh
```

Run it:

```bash
./fix-opera-ffmpeg-mp4.sh
```

Enter your `sudo` password when requested.

## After Installation

Restart Opera:

```bash
opera
```

Then test the MP4/H.264 video that previously failed.

You can also test a local file:

```text
file:///path/to/video.mp4
```

## Verify

Check that `libffmpeg.so` exists:

```bash
ls -lh /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

Check for missing dependencies:

```bash
ldd /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so | grep "not found"
```

If nothing is printed, no missing shared-library dependencies were detected.

## Troubleshooting

### Opera is running

The script intentionally stops if Opera is running.

Check:

```bash
pgrep -a opera
```

Close Opera completely and run the script again.

If necessary:

```bash
killall opera
```

### Check Opera's Chromium version

If the installed FFmpeg library doesn't work, check the Chromium version bundled with Opera:

```bash
strings /usr/lib/x86_64-linux-gnu/opera-stable/opera \
  | grep -oE 'Chrome/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' \
  | sort -u
```

The FFmpeg build must be compatible with the Chromium version used by Opera.

### `head~: command not found`

If you see:

```text
Command 'head~' not found
```

there is an accidental `~` after the command.

Use:

```bash
head
```

instead of:

```bash
head~
```

## Uninstall

Remove the installed FFmpeg library:

```bash
sudo rm -f /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

Optionally remove the empty directory:

```bash
sudo rmdir /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra 2>/dev/null || true
```

Restart Opera afterward.

## Compatibility

| Component    | Tested version |
| ------------ | -------------- |
| Opera        | 134.0.5954.56  |
| Chromium     | 150.0.7871.224 |
| NW.js FFmpeg | 0.113.0        |
| Architecture | x86_64         |
| OS           | Ubuntu Linux   |

**Do not blindly use the bundled FFmpeg version with every Opera release.** Browser updates can change the Chromium version and require a different compatible `libffmpeg.so`.

## Disclaimer

This is a community workaround for Linux media playback compatibility.

The `libffmpeg.so` binary is provided by the **NW.js FFmpeg prebuilt project**, not by Opera.

Use a compatible FFmpeg build for your Opera/Chromium version.

## License

This repository contains the installation script and documentation. The downloaded `libffmpeg.so` remains subject to the licensing terms of its respective project.

---

**Repository:** `opera-linux-ffmpeg-mp4-fix`

**Script:** `fix-opera-ffmpeg-mp4.sh`
