<div align="center">

# Opera Linux FFmpeg MP4 Fix

**Fix H.264/MP4 videos not playing in Opera on Linux**

Works with Opera Stable, Beta, Developer and GX

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
![Platform: Linux x86_64](https://img.shields.io/badge/Platform-Linux%20x86__64-blue.svg)
![Shell: Bash](https://img.shields.io/badge/Shell-Bash-4EAA25.svg)
![Opera: Stable, Beta, Developer, GX](https://img.shields.io/badge/Opera-Stable%20%7C%20Beta%20%7C%20Developer%20%7C%20GX-FF1B2D.svg)

[Quick start](#-quick-start) •
[Automatic fix](#-automatic-fix) •
[Symptoms](#-do-you-have-this-issue) •
[How it works](#-how-it-works) •
[Options](#-options) •
[Troubleshooting](#-troubleshooting) •
[Compatibility](#-compatibility)

</div>

---

Opera's Linux packages can't play H.264 video or AAC audio by themselves. This script finds your Opera, picks the `libffmpeg.so` build that matches its version, and installs it.

| | Before | After |
| --- | :---: | :---: |
| H.264 video | ❌ | ✅ |
| AAC audio | ❌ | ✅ |
| MP4 playback | ❌ | ✅ |

## 🚀 Quick start

**1.** Close Opera completely.

**2.** Download and run the script:

```bash
git clone https://github.com/nilesh-gore/opera-linux-ffmpeg-mp4-fix.git
cd opera-linux-ffmpeg-mp4-fix
bash fix-opera-ffmpeg-mp4.sh
```

**3.** Enter your `sudo` password if asked, then open Opera and try the video again.

**4.** Optional, on Debian and Ubuntu: keep it working after Opera updates.

```bash
bash fix-opera-ffmpeg-mp4.sh --auto-on
```

After step 2, you should see something like this:

```text
Opera Linux Video Codec Fix

/usr/lib/x86_64-linux-gnu/opera-stable
  ✔ Detected Chromium 154.0.8037.99
  ✔ Downloading version list     ████████████████████████ 100%
  ✔ Looking for FFmpeg 0.117.0
  ✔ Downloading FFmpeg 0.117.0   ████████████████████████ 100%
  ✔ Extracting libffmpeg.so
  ✔ Installing libffmpeg.so
  ✔ FIXED: Installed FFmpeg 0.117.0
```

> [!IMPORTANT]
> An Opera update can break this fix. Turn on the [automatic fix](#-automatic-fix), or run the script again whenever videos stop playing after an update.

## 🔄 Automatic fix

On Debian, Ubuntu and similar systems, the script can fix Opera by itself after every update. Turn it on once:

```bash
bash fix-opera-ffmpeg-mp4.sh --auto-on
```

* It runs when `apt` updates Opera, and does nothing when other packages change.
* It may also run once the first time you use `apt` after turning it on, to record your current Opera version.
* It works even if Opera is open during the update. Restart Opera afterwards.
* If no matching FFmpeg build is available yet, it tries again when you use `apt` on a later day.
* A problem with the fix never makes `apt` fail.

To see whether it is on, run the script with `--check` and read the last line.

To turn it off, run:

```bash
bash fix-opera-ffmpeg-mp4.sh --auto-off
```

This adds an `apt` hook that runs a copy of the script as root and downloads FFmpeg from the project listed under [Disclaimer](#-disclaimer). After you download a newer version of this script, run `--auto-on` again to update that copy.

Updates installed directly with `dpkg -i` are not noticed until the next time `apt` installs or removes something.

## 🔍 Do you have this issue?

This fix is for you if Opera on Linux has any of these problems:

* MP4 videos don't play, but the same videos work in another browser
* A page says the video format or codec is not supported
* H.264 video or AAC audio is reported as unsupported
* Videos stopped playing after an Opera update

You may also see one of these errors:

```text
FFmpegDemuxer: no supported streams
FFmpegDemuxer: skipping invalid or unsupported video track
FFmpegDemuxer failed to create a valid/supported video decoder configuration
DEMUXER_ERROR_NO_SUPPORTED_STREAMS
DECODER_ERROR_NOT_SUPPORTED
MEDIA_ERR_SRC_NOT_SUPPORTED
```

**Not sure?** Check without changing anything:

```bash
bash fix-opera-ffmpeg-mp4.sh --check
```

It reports `UP TO DATE` or `NEEDS FIX` for each Opera it finds.

## 📋 Requirements

* Linux x86_64
* Opera Stable, Beta, Developer or GX, installed from a `.deb` or `.rpm` package
* `wget`, `unzip` and `sudo`

**What it doesn't fix**

* The Snap and Flatpak versions of Opera, because they are read-only.
* Protected (DRM) video on sites such as Netflix. That needs Widevine, which this script doesn't install. [fix-opera-linux-ffmpeg-widevine](https://github.com/Ld-Hagen/fix-opera-linux-ffmpeg-widevine) is a separate project that does.

## 💡 How it works

The `libffmpeg.so` included with Opera's Linux packages can't decode H.264 or AAC. Opera also looks for this library in its `lib_extra` folder, so a more complete build can be added there. That build must match the Chromium version inside Opera.

For each Opera it finds, the script:

1. Detects the Chromium version.
2. Finds the newest [NW.js FFmpeg build](https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases) for that Chromium major version.
3. Skips that Opera if the same build is already installed, or if it is running.
4. Installs `libffmpeg.so` in `lib_extra` and checks the result.

Opera's own files are not changed. If no matching build is available, nothing is installed.

## 🔧 Options

| Option                   | What it does                                                  |
| ------------------------ | ------------------------------------------------------------- |
| `--check`                | Shows whether each Opera needs the fix, without changing it   |
| `--auto-on`              | Fixes Opera automatically after `apt` updates it              |
| `--auto-off`             | Turns the automatic fix off                                   |
| `--help`                 | Shows the available options                                   |
| `OPERA_DIR=/path`        | Only uses the Opera in this folder                            |
| `FFMPEG_VERSION=0.117.0` | Uses this FFmpeg build instead of finding the matching one    |

`OPERA_DIR` and `FFMPEG_VERSION` go before the command:

```bash
OPERA_DIR=/usr/lib/x86_64-linux-gnu/opera-beta bash fix-opera-ffmpeg-mp4.sh
```

`FFMPEG_VERSION` applies to every Opera the script finds. Add `OPERA_DIR` to change only one.

## 🩺 Troubleshooting

Click a problem to see how to solve it.

<details>
<summary><b>This Opera is running</b></summary>

Close every Opera window and run the script again. If Opera is still running in the background, find it with:

```bash
pgrep -a opera
```

</details>

<details>
<summary><b>No Opera installed from a .deb or .rpm package was found</b></summary>

The script looks in `/usr/lib/x86_64-linux-gnu`, `/usr/lib64`, `/usr/lib` and `/opt`. If your Opera is somewhere else, set `OPERA_DIR` to its folder.

</details>

<details>
<summary><b>No FFmpeg build is available</b></summary>

A build for your Chromium version may not be published yet. This is most likely with Opera Developer, which uses very new Chromium versions.

The script prints a command that tries the build for the previous Chromium version. It may work, but isn't guaranteed to. Otherwise, try again later.

</details>

<details>
<summary><b>Videos still don't play</b></summary>

1. Close Opera completely and open it again.
2. Run the script with `--check` and make sure it says `UP TO DATE`.
3. If it does, [open an issue](https://github.com/nilesh-gore/opera-linux-ffmpeg-mp4-fix/issues) with the `--check` output, your Linux version and the error you see.

</details>

## 🧹 Uninstall

If you turned on the automatic fix, turn it off first:

```bash
bash fix-opera-ffmpeg-mp4.sh --auto-off
```

Close Opera, then remove the added library:

```bash
sudo rm -f /usr/lib/x86_64-linux-gnu/opera-stable/lib_extra/libffmpeg.so
```

For other editions, replace `opera-stable` with `opera-beta`, `opera-developer` or `opera-gx-stable`. Opera then goes back to its own library.

## ✅ Compatibility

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

The automatic fix was tested with `apt` on Ubuntu 24.04 and Debian 12.

The `.rpm` locations have not been tested.

Other versions should work if a matching FFmpeg build exists.

## 🤝 Contributing

Did it work on your system? [Open an issue](https://github.com/nilesh-gore/opera-linux-ffmpeg-mp4-fix/issues) with your Linux version and the `--check` output, so it can be added to the table. Reports from Fedora, openSUSE and other `.rpm` systems are especially useful.

Bug reports and pull requests are welcome too.

## 📢 Disclaimer

This is a community workaround and is not affiliated with Opera. The `libffmpeg.so` binary comes from the [NW.js FFmpeg prebuilt project](https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt).

## 📄 License

The script and documentation in this repository are released under the [MIT License](LICENSE).

The downloaded `libffmpeg.so` is not part of this repository and remains subject to the licensing terms of its respective project.
