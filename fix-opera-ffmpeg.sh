#!/usr/bin/env bash
set -euo pipefail

# Opera Linux H.264 / HTML5 Video Fix
# For Opera Stable + Linux x86_64
# Chromium 150 compatible FFmpeg

OPERA_DIR="/usr/lib/x86_64-linux-gnu/opera-stable"
EXTRA_DIR="$OPERA_DIR/lib_extra"

FFMPEG_VERSION="0.113.0"
ZIP_NAME="${FFMPEG_VERSION}-linux-x64.zip"
DOWNLOAD_URL="https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases/download/${FFMPEG_VERSION}/${ZIP_NAME}"

TMP_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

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

# Make sure Opera is closed
if pgrep -x opera >/dev/null 2>&1; then
    echo "ERROR: Opera is currently running."
    echo
    echo "Please close Opera completely and run this script again."
    exit 1
fi

echo "[1/5] Downloading FFmpeg ${FFMPEG_VERSION}..."
cd "$TMP_DIR"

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

if [[ ! -f "$EXTRA_DIR/libffmpeg.so" ]]; then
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
echo
