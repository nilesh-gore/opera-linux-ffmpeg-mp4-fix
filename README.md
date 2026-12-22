# Opera Linux FFmpeg MP4 Fix

Fix **H.264/MP4 videos not playing in Opera on Linux**. Works with Opera Stable, Beta, Developer and GX.

## Do you have this issue?

This fix is for you if Opera on Linux has any of these problems:

* MP4 videos don't play, but the same videos work in another browser
* A page says the video format or codec is not supported
* H.264 video or AAC audio is reported as unsupported
* Videos stopped playing after an Opera update

You may also see errors such as:

```text
FFmpegDemuxer: no supported streams
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
DECODER_ERROR_NOT_SUPPORTED
MEDIA_ERR_SRC_NOT_SUPPORTED
```

To check, [download the script](#installation) and run it with `--check`. It changes nothing.

This fix installs a compatible `libffmpeg.so` into Opera's `lib_extra` directory.

## ⚠️ Important

This fix is **version-dependent**: the FFmpeg build must match the Chromium version inside Opera.

The script finds every Opera edition you have installed, detects its Chromium version and installs the matching build. When an Opera update moves to a new Chromium version, the installed library can stop working. **If MP4 videos stop playing after an Opera update, run the script again.**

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

For each Opera it finds, the script:

1. Detects the Chromium version bundled with that Opera.
2. Finds the newest NW.js FFmpeg build for that Chromium major version.
3. Skips that Opera if the same build is already installed.
4. Makes sure that Opera is closed.
5. Installs `libffmpeg.so` in its `lib_extra` folder and checks the result.

If no matching build is available, that Opera is left unchanged.

For Opera Stable, the library is installed at:

```text
/usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

The script does **not** replace Opera's main executable or modify Opera's original bundled files.

## Requirements

* Linux x86_64
* Opera Stable, Beta, Developer or GX, installed from a `.deb` or `.rpm` package
* `wget`
* `unzip`
* `sudo`

The Snap and Flatpak versions of Opera are read-only, so this script can't fix them.

The script looks for Opera in `/usr/lib/x86_64-linux-gnu`, `/usr/lib64`, `/usr/lib` and `/opt`. If yours is somewhere else, set `OPERA_DIR`:

```bash
OPERA_DIR=/path/to/opera ./fix-opera-ffmpeg-mp4.sh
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

### Check without changing anything

```bash
./fix-opera-ffmpeg-mp4.sh --check
```

This shows whether each Opera is up to date or needs the fix.

### Choose the FFmpeg version yourself

To skip the automatic lookup, set `FFMPEG_VERSION` to a release from [nwjs-ffmpeg-prebuilt](https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases):

```bash
FFMPEG_VERSION=0.117.0 ./fix-opera-ffmpeg-mp4.sh
```

This applies to every Opera the script finds. Add `OPERA_DIR` to change only one.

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

The commands below are for Opera Stable. For other editions, replace `opera-stable` with `opera-beta`, `opera-developer` or `opera-gx-stable`.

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

### No FFmpeg build is available

A build for your Chromium version may not be published yet. This is most likely with Opera Developer, which uses very new Chromium versions.

The script prints a command that tries the build for the previous Chromium version. It may work, but isn't guaranteed to. Otherwise, check the [releases page](https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases) and try again later.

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

| Edition   | Opera         | Chromium       | NW.js FFmpeg |
| --------- | ------------- | -------------- | ------------ |
| Stable    | 142.0.6098.63 | 159.0.8154.108 | 0.122.0      |
| Stable    | 138.0.6044.24 | 154.0.8037.99  | 0.117.0      |
| Stable    | 134.0.5954.56 | 150.0.7871.224 | 0.113.0      |
| GX        | 142.0.6098.68 | 159.0.8154.108 | 0.122.0      |
| Beta      | 126.0.5750.30 | 142.0.7444.265 | 0.105.0      |
| Developer | 143.0.6113.0  | 160.0.8186.1   | 0.122.0 (\*) |

(\*) No Chromium 160 build was available, so this is the build for Chromium 159, chosen with `FFMPEG_VERSION`.

An old build may not work with a newer Opera. For example, FFmpeg `0.113.0` does **not** work with Opera 138.

The `.rpm` locations have not been tested.

## Disclaimer

This is a community workaround for Linux media playback compatibility.

The `libffmpeg.so` binary is provided by the **NW.js FFmpeg prebuilt project**, not by Opera.

Use a compatible FFmpeg build for your Opera/Chromium version.

## License

The script and documentation in this repository are released under the [MIT License](LICENSE).

The downloaded `libffmpeg.so` is not part of this repository and remains subject to the licensing terms of its respective project.

---

**Repository:** `opera-linux-ffmpeg-mp4-fix`

**Script:** `fix-opera-ffmpeg-mp4.sh`
