#!/usr/bin/env bash
set -euo pipefail

# Opera Linux H.264 / HTML5 Video Fix
# For Opera Stable + Linux x86_64
# Picks the FFmpeg build that matches Opera's Chromium version
#
# To force a specific build:
#   FFMPEG_VERSION=0.117.0 ./fix-opera-ffmpeg-mp4.sh

OPERA_DIR="/usr/lib/x86_64-linux-gnu/opera-stable"
EXTRA_DIR="$OPERA_DIR/lib_extra"

FFMPEG_VERSION="${FFMPEG_VERSION:-}"
NWJS_VERSIONS_URL="https://nwjs.io/versions.json"
RELEASES_URL="https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases/download"

TMP_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

download_url() {
    echo "${RELEASES_URL}/$1/$1-linux-x64.zip"
}

# Print the Chromium version bundled with Opera, e.g. 154.0.8037.99
detect_chromium() {
    LC_ALL=C grep -aoEm1 'Chrome/[0-9]+(\.[0-9]+){3}' "$OPERA_DIR/opera" \
        | sed -n '1s|^Chrome/||p'
}

# Print the NW.js versions built on a Chromium major version, newest first
nwjs_versions_for() {
    awk -F'"' -v major="$1" '
        $2 == "version"  { version = $4; sub(/^v/, "", version) }
        $2 == "chromium" { split($4, c, "."); if (c[1] == major) print version }
    ' "$TMP_DIR/versions.json"
}

echo "=========================================="
echo " Opera Linux Video Codec Fix"
echo "=========================================="
echo

# Check Opera
if [[ ! -x "$OPERA_DIR/opera" ]]; then
    echo "ERROR: Opera Stable was not found at:"
    echo "$OPERA_DIR"
    exit 1
fi

echo "Opera version:"
"$OPERA_DIR/opera" --version || true
echo

# Check architecture
if [[ "$(uname -m)" != "x86_64" ]]; then
    echo "ERROR: This script requires x86_64 Linux."
    exit 1
fi

CHROMIUM_VERSION="$(detect_chromium || true)"
CHROMIUM_MAJOR="${CHROMIUM_VERSION%%.*}"
echo "Chromium version: ${CHROMIUM_VERSION:-unknown}"
echo

if [[ -z "$CHROMIUM_VERSION" && -z "$FFMPEG_VERSION" ]]; then
    echo "ERROR: Could not detect Opera's Chromium version."
    echo "Set FFMPEG_VERSION to choose a build yourself."
    exit 1
fi

# Make sure Opera is closed
if pgrep -x opera >/dev/null 2>&1; then
    echo "ERROR: Opera is currently running."
    echo
    echo "Please close Opera completely and run this script again."
    exit 1
fi

cd "$TMP_DIR"

if [[ -n "$FFMPEG_VERSION" ]]; then
    echo "Using FFmpeg ${FFMPEG_VERSION} (set by FFMPEG_VERSION)."
else
    echo "Finding an FFmpeg build for Chromium ${CHROMIUM_MAJOR}..."

    if ! wget -q --timeout=30 "$NWJS_VERSIONS_URL" -O versions.json; then
        echo "ERROR: Could not download the NW.js version list:"
        echo "$NWJS_VERSIONS_URL"
        exit 1
    fi

    # Not every NW.js version has a prebuilt FFmpeg, so use the newest that does
    for version in $(nwjs_versions_for "$CHROMIUM_MAJOR"); do
        if wget -q --spider --timeout=30 "$(download_url "$version")"; then
            FFMPEG_VERSION="$version"
            break
        fi
    done

    if [[ -z "$FFMPEG_VERSION" ]]; then
        echo "ERROR: No FFmpeg build was found for Chromium ${CHROMIUM_MAJOR}."
        echo "It may not be published yet. Nothing was changed."
        exit 1
    fi

    echo "Found FFmpeg ${FFMPEG_VERSION}."
fi

ZIP_NAME="${FFMPEG_VERSION}-linux-x64.zip"
DOWNLOAD_URL="$(download_url "$FFMPEG_VERSION")"

echo
echo "[1/5] Downloading FFmpeg ${FFMPEG_VERSION}..."

wget -q --show-progress \
    "$DOWNLOAD_URL" \
    -O "$ZIP_NAME"

echo
echo "[2/5] Extracting libffmpeg.so..."

unzip -q "$ZIP_NAME"

if [[ ! -f libffmpeg.so ]]; then
    echo "ERROR: libffmpeg.so was not found."
    exit 1
fi

echo
echo "[3/5] Installing libffmpeg.so..."

sudo mkdir -p "$EXTRA_DIR"

sudo cp -f \
    libffmpeg.so \
    "$EXTRA_DIR/libffmpeg.so"

sudo chmod 755 "$EXTRA_DIR/libffmpeg.so"

echo
echo "[4/5] Verifying installation..."

if ! cmp -s libffmpeg.so "$EXTRA_DIR/libffmpeg.so"; then
    echo "ERROR: Installation failed."
    exit 1
fi

ls -lh "$EXTRA_DIR/libffmpeg.so"

echo
echo "[5/5] Checking dependencies..."

MISSING="$(ldd "$EXTRA_DIR/libffmpeg.so" 2>/dev/null | grep 'not found' || true)"

if [[ -n "$MISSING" ]]; then
    echo
    echo "WARNING: Missing dependencies:"
    echo "$MISSING"
else
    echo "All dependencies are available."
fi

echo
echo "=========================================="
echo " SUCCESS"
echo "=========================================="
echo
echo "FFmpeg codec installed at:"
echo "$EXTRA_DIR/libffmpeg.so"
echo
echo "Restart Opera and test H.264/MP4 video."
echo "Run this script again if video stops working after an Opera update."
echo
