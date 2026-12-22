# Opera Linux FFmpeg MP4 Fix

A simple workaround for **Opera Stable on Linux** when H.264/MP4 videos fail to play with errors such as:

```text
FFmpegDemuxer: no supported streams
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
```

This fix installs a compatible `libffmpeg.so` into Opera's `lib_extra` directory.

## ⚠️ Important

This fix is **version-dependent**: the FFmpeg build must match the Chromium version inside Opera.

The script detects that version and downloads the matching build. When an Opera update moves to a new Chromium version, the installed library can stop working. **If MP4 videos stop playing after an Opera update, run the script again.**

See [Compatibility](#compatibility) for tested versions.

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
3. Detects the Chromium version bundled with Opera.
4. Makes sure Opera is completely closed.
5. Finds the newest NW.js FFmpeg build for that Chromium major version.
6. Downloads it and extracts `libffmpeg.so`.
7. Creates Opera's `lib_extra` directory.
8. Installs `libffmpeg.so`, replacing any version installed earlier.
9. Checks the installed library and its dependencies.

If no matching build is available, the script stops without changing anything.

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

### Choose the FFmpeg version yourself

To skip the automatic lookup, set `FFMPEG_VERSION` to a release from [nwjs-ffmpeg-prebuilt](https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases):

```bash
FFMPEG_VERSION=0.117.0 ./fix-opera-ffmpeg-mp4.sh
```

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

### Videos stopped playing after an Opera update

The installed `libffmpeg.so` is probably too old for the new Opera version. Close Opera and run the script again:

```bash
./fix-opera-ffmpeg-mp4.sh
```

### No FFmpeg build was found

A build for your Chromium version may not be published yet. Check the [releases page](https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases) and try again later.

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

To see which NW.js version uses the same Chromium major version, check the [NW.js version list](https://nwjs.io/versions.json). The FFmpeg builds use the same version numbers as NW.js.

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

Tested on Ubuntu Linux x86_64:

| Opera         | Chromium       | NW.js FFmpeg |
| ------------- | -------------- | ------------ |
| 138.0.6044.24 | 154.0.8037.99  | 0.117.0      |
| 134.0.5954.56 | 150.0.7871.224 | 0.113.0      |

FFmpeg `0.113.0` does **not** work with Opera 138.

## Disclaimer

This is a community workaround for Linux media playback compatibility.

The `libffmpeg.so` binary is provided by the **NW.js FFmpeg prebuilt project**, not by Opera.

Use a compatible FFmpeg build for your Opera/Chromium version.

## License

This repository contains the installation script and documentation. The downloaded `libffmpeg.so` remains subject to the licensing terms of its respective project.

---

**Repository:** `opera-linux-ffmpeg-mp4-fix`

**Script:** `fix-opera-ffmpeg-mp4.sh`
