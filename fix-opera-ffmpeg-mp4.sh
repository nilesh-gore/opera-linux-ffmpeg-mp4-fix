#!/usr/bin/env bash
set -euo pipefail

# Opera Linux H.264 / HTML5 Video Fix
#
# Finds every Opera edition installed from a .deb or .rpm package (Stable,
# Beta, Developer, GX) and installs the FFmpeg build that matches the
# Chromium version of each one.

NWJS_VERSIONS_URL="https://nwjs.io/versions.json"
RELEASES_URL="https://github.com/nwjs-ffmpeg-prebuilt/nwjs-ffmpeg-prebuilt/releases/download"

FFMPEG_VERSION="${FFMPEG_VERSION:-}"
OPERA_DIR="${OPERA_DIR:-}"
CHECK_ONLY=false

usage() {
    cat <<'EOF'
Usage: fix-opera-ffmpeg-mp4.sh [--check] [--help]

  --check   Show whether each Opera needs the fix, without changing anything
  --help    Show this help

Optional environment variables:
  OPERA_DIR        Only use the Opera installed in this folder
  FFMPEG_VERSION   Use this FFmpeg build instead of finding the matching one

Exit status: 0 if every Opera found is up to date or was fixed, otherwise 1.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --check) CHECK_ONLY=true ;;
        -h|--help) usage; exit 0 ;;
        *) echo "ERROR: Unknown option: $arg" >&2; usage >&2; exit 1 ;;
    esac
done

TMP_DIR="$(mktemp -d)"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

# Print the main Opera program in a folder. Its name depends on the edition.
opera_binary() {
    local name
    for name in opera "$(basename "$1")"; do
        if [[ -f "$1/$name" && -x "$1/$name" ]]; then
            echo "$1/$name"
            return 0
        fi
    done
    return 1
}

# Print the folder of each installed Opera, without duplicates
find_operas() {
    local dir
    if [[ -n "$OPERA_DIR" ]]; then
        readlink -m "$OPERA_DIR"
        return
    fi
    for dir in /usr/lib/x86_64-linux-gnu/opera* /usr/lib64/opera* \
               /usr/lib/opera* /opt/opera* /opt/*/opera*; do
        if [[ -f "$dir/libffmpeg.so" ]] && opera_binary "$dir" >/dev/null; then
            readlink -f "$dir"
        fi
    done | sort -u
}

# Print the Chromium version inside an Opera program, e.g. 154.0.8037.99
detect_chromium() {
    LC_ALL=C grep -aoEm1 'Chrome/[0-9]+(\.[0-9]+){3}' "$1" \
        | sed -n '1s|^Chrome/||p'
}

# Show what the script is doing. Uses stderr so it is never captured as output.
step() {
    echo "-> $*" >&2
}

# Move on quickly when a download server does not respond, instead of hanging
get() {
    wget -q --connect-timeout=5 --read-timeout=30 --tries=3 "$@"
}

download_url() {
    echo "${RELEASES_URL}/$1/$1-linux-x64.zip"
}

# Print the newest FFmpeg build for a Chromium major version, or nothing
find_build() {
    local version
    if [[ ! -s "$TMP_DIR/versions.json" ]]; then
        step "Downloading the version list..."
        get --show-progress "$NWJS_VERSIONS_URL" \
            -O "$TMP_DIR/versions.json" || return 1
    fi

    # Not every NW.js version has a prebuilt FFmpeg, so use the newest that does
    for version in $(awk -F'"' -v major="$1" '
        $2 == "version"  { version = $4; sub(/^v/, "", version) }
        $2 == "chromium" { split($4, c, "."); if (c[1] == major) print version }
    ' "$TMP_DIR/versions.json"); do
        step "Checking for FFmpeg $version..."
        if get --spider "$(download_url "$version")"; then
            echo "$version"
            return 0
        fi
    done
}

# Download a build once and leave it at $TMP_DIR/<version>/libffmpeg.so
fetch_build() {
    local dir="$TMP_DIR/$1"
    [[ -f "$dir/libffmpeg.so" ]] && return 0
    mkdir -p "$dir"
    step "Downloading FFmpeg $1..."
    get --show-progress "$(download_url "$1")" -O "$dir/ffmpeg.zip" || return 1
    step "Extracting libffmpeg.so..."
    unzip -q -o "$dir/ffmpeg.zip" libffmpeg.so -d "$dir"
}

# Use sudo only when the folder needs it
run_with_access_to() {
    local dir="$1"
    shift
    if [[ -w "$dir" ]]; then "$@"; else sudo "$@"; fi
}

fix_opera() {
    local dir="$1" binary chromium version library missing nearby
    local target="$dir/lib_extra/libffmpeg.so"

    echo
    echo "== $dir"

    if ! binary="$(opera_binary "$dir")"; then
        echo "ERROR: No Opera program was found in this folder."
        return 1
    fi

    step "Detecting the Chromium version..."
    chromium="$(detect_chromium "$binary" || true)"
    echo "Chromium: ${chromium:-unknown}"

    version="$FFMPEG_VERSION"
    if [[ -z "$version" ]]; then
        if [[ -z "$chromium" ]]; then
            echo "ERROR: Could not detect the Chromium version."
            echo "Set FFMPEG_VERSION to choose a build yourself."
            return 1
        fi
        if ! version="$(find_build "${chromium%%.*}")"; then
            echo "ERROR: Could not download $NWJS_VERSIONS_URL"
            return 1
        fi
        if [[ -z "$version" ]]; then
            echo "ERROR: No FFmpeg build is available for Chromium ${chromium%%.*}."
            echo "It may not be published yet. This Opera was not changed."
            nearby="$(find_build "$((${chromium%%.*} - 1))" || true)"
            if [[ -n "$nearby" ]]; then
                echo "The build for the previous Chromium version may work. To try it:"
                echo "  OPERA_DIR=\"$dir\" FFMPEG_VERSION=$nearby bash \"$0\""
            fi
            return 1
        fi
    fi
    echo "FFmpeg:   $version"

    if ! fetch_build "$version"; then
        echo "ERROR: Could not download FFmpeg $version."
        return 1
    fi
    library="$TMP_DIR/$version/libffmpeg.so"

    step "Comparing with the installed FFmpeg..."
    if cmp -s "$library" "$target"; then
        echo "OK: This FFmpeg is already installed."
        return 0
    fi

    if $CHECK_ONLY; then
        echo "NEEDS FIX: Run this script without --check."
        return 1
    fi

    missing="$(ldd "$library" 2>/dev/null | grep 'not found' || true)"
    if [[ -n "$missing" ]]; then
        echo "ERROR: This FFmpeg needs libraries that are not installed:"
        echo "$missing"
        return 1
    fi

    if pgrep -f "^$binary( |\$)" >/dev/null 2>&1; then
        echo "ERROR: This Opera is running. Close it completely and try again."
        return 1
    fi

    step "Installing (your sudo password may be needed)..."
    if ! run_with_access_to "$dir" install -D -m 755 "$library" "$target" \
        || ! cmp -s "$library" "$target"; then
        echo "ERROR: Installation failed."
        return 1
    fi
    echo "FIXED: Installed $target"
}

echo "=========================================="
echo " Opera Linux Video Codec Fix"
echo "=========================================="

if [[ "$(uname -m)" != "x86_64" ]]; then
    echo "ERROR: This script requires x86_64 Linux."
    exit 1
fi

for tool in wget unzip; do
    if ! command -v "$tool" >/dev/null; then
        echo "ERROR: Please install '$tool' and run this script again."
        exit 1
    fi
done

step "Looking for Opera..."
mapfile -t OPERAS < <(find_operas)

if [[ ${#OPERAS[@]} -eq 0 ]]; then
    echo "ERROR: No Opera installed from a .deb or .rpm package was found."
    echo "Snap and Flatpak versions are read-only and can't be fixed this way."
    echo "If Opera is somewhere else, set OPERA_DIR to its folder."
    exit 1
fi

FAILED=0
for dir in "${OPERAS[@]}"; do
    fix_opera "$dir" || FAILED=$((FAILED + 1))
done

echo
if [[ $FAILED -gt 0 ]]; then
    echo "$FAILED of ${#OPERAS[@]} Opera installation(s) still need attention. See above."
    exit 1
fi

echo "Done. Run this script again if video stops working after an Opera update."
