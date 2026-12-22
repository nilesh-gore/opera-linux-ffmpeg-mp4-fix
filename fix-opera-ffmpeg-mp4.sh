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
AUTO=false
ACTION=fix

# Used by the automatic fix after Opera updates
AUTO_SCRIPT="/usr/local/lib/opera-ffmpeg-fix/fix-opera-ffmpeg-mp4.sh"
AUTO_STATE="/var/lib/opera-ffmpeg-fix/state"
APT_HOOK="/etc/apt/apt.conf.d/99opera-ffmpeg-fix"

usage() {
    cat <<'EOF'
Usage: fix-opera-ffmpeg-mp4.sh [--check | --auto-on | --auto-off | --help]

  --check      Show whether each Opera needs the fix, without changing anything
  --auto-on    Fix Opera automatically after apt updates it (Debian/Ubuntu)
  --auto-off   Turn the automatic fix off
  --help       Show this help

Optional environment variables:
  OPERA_DIR        Only use the Opera installed in this folder
  FFMPEG_VERSION   Use this FFmpeg build instead of finding the matching one

Exit status: 0 if every Opera found is up to date or was fixed, otherwise 1.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --check) CHECK_ONLY=true ;;
        --auto-on) ACTION=auto_on ;;
        --auto-off) ACTION=auto_off ;;
        --auto) AUTO=true ;;  # Used by the apt hook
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

# Use colours and a live display only in a terminal
FANCY=false
GREEN="" RED="" CYAN="" BOLD="" DIM="" RESET=""
if [[ -t 1 && -t 2 && "${TERM:-dumb}" != "dumb" ]]; then
    FANCY=true
    if [[ -z "${NO_COLOR:-}" ]]; then
        GREEN=$'\e[32m' RED=$'\e[31m' CYAN=$'\e[36m'
        BOLD=$'\e[1m' DIM=$'\e[2m' RESET=$'\e[0m'
    fi
fi

if [[ "$(locale charmap 2>/dev/null)" == "UTF-8" ]]; then
    TICK="✔" CROSS="✖" BAR_FULL="█" BAR_EMPTY="░"
    SPINNER=("⠋" "⠙" "⠹" "⠸" "⠼" "⠴" "⠦" "⠧" "⠇" "⠏")
else
    TICK="+" CROSS="x" BAR_FULL="#" BAR_EMPTY="-"
    SPINNER=("|" "/" "-" "\\")
fi

ok()    { echo "  ${GREEN}${TICK}${RESET} $*"; }
error() { echo "  ${RED}${CROSS} ERROR:${RESET} $*"; }
note()  { echo "    $*"; }

# Redraw the current line: draw_step <icon> <label> <percent, or -1 for no bar>
draw_step() {
    local width=24 filled i bar="" rest=""
    if [[ $3 -lt 0 ]]; then
        printf '\r\e[K  %s %s' "$1" "$2" >&2
        return
    fi
    filled=$(($3 * width / 100))
    for ((i = 0; i < width; i++)); do
        if ((i < filled)); then bar+="$BAR_FULL"; else rest+="$BAR_EMPTY"; fi
    done
    printf '\r\e[K  %s %-28s %s%s%s%s%s %3d%%' "$1" "$2" \
        "$CYAN" "$bar" "$RESET$DIM" "$rest" "$RESET" "$3" >&2
}

# Run a command while showing its progress: run_step <label> <command...>
# Shows a bar when the command prints percentages, otherwise a spinner.
run_step() {
    local label="$1" part="" output="" percent=-1 frame=0 status=0 fd pid
    shift

    if ! $FANCY; then
        echo "  -> $label" >&2
        "$@"
        return
    fi

    exec {fd}< <("$@" 2>&1)
    pid=$!
    while true; do
        draw_step "${CYAN}${SPINNER[frame++ % ${#SPINNER[@]}]}${RESET}" "$label" "$percent"
        status=0
        IFS= read -r -t 0.1 -u "$fd" part || status=$?
        output+="$part"
        if [[ "$part" =~ ([0-9]+)% ]] && ((10#${BASH_REMATCH[1]} > percent)); then
            percent=$((10#${BASH_REMATCH[1]}))
        fi
        if [[ $status -eq 0 ]]; then
            output+=$'\n'
        elif [[ $status -le 128 ]]; then
            break
        fi
    done
    exec {fd}<&-

    status=0
    wait "$pid" || status=$?
    if [[ $status -eq 0 ]]; then
        draw_step "${GREEN}${TICK}${RESET}" "$label" "$percent"
        echo >&2
    else
        draw_step "${RED}${CROSS}${RESET}" "$label" "$percent"
        echo >&2
        grep -v '%' <<<"$output" | sed '/^ *$/d; s/^/    /' >&2 || true
    fi
    return "$status"
}

# Move on quickly when a download server does not respond, instead of hanging
get() {
    wget -q --connect-timeout=5 --read-timeout=30 --tries=3 "$@"
}

# Download a file and print percentages for run_step to draw
get_file() {
    if $FANCY; then
        get --show-progress --progress=dot "$1" -O "$2"
    else
        get "$1" -O "$2"
    fi
}

download_url() {
    echo "${RELEASES_URL}/$1/$1-linux-x64.zip"
}

# Print the newest FFmpeg build for a Chromium major version, or nothing
find_build() {
    local version
    if [[ ! -s "$TMP_DIR/versions.json" ]]; then
        run_step "Downloading version list" \
            get_file "$NWJS_VERSIONS_URL" "$TMP_DIR/versions.json" || return 1
    fi

    # Not every NW.js version has a prebuilt FFmpeg, so use the newest that does
    for version in $(awk -F'"' -v major="$1" '
        $2 == "version"  { version = $4; sub(/^v/, "", version) }
        $2 == "chromium" { split($4, c, "."); if (c[1] == major) print version }
    ' "$TMP_DIR/versions.json"); do
        if run_step "Looking for FFmpeg $version" get --spider "$(download_url "$version")"; then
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
    run_step "Downloading FFmpeg $1" \
        get_file "$(download_url "$1")" "$dir/ffmpeg.zip" || return 1
    run_step "Extracting libffmpeg.so" \
        unzip -q -o "$dir/ffmpeg.zip" libffmpeg.so -d "$dir"
}

# Use sudo only when the folder needs it
run_with_access_to() {
    local dir="$1"
    shift
    if [[ -w "$dir" ]]; then "$@"; else sudo "$@"; fi
}

as_root() {
    if [[ $EUID -eq 0 ]]; then "$@"; else sudo "$@"; fi
}

# Run this script's --auto mode whenever apt has changed packages. It exits
# at once if Opera has not changed, and can never make apt fail.
auto_on() {
    local source="${BASH_SOURCE[0]}"

    if [[ ! -d "$(dirname "$APT_HOOK")" ]]; then
        error "The automatic fix needs apt (Debian, Ubuntu and similar systems)."
        return 1
    fi

    cat >"$TMP_DIR/hook" <<EOF
// Installs the matching FFmpeg after Opera updates.
// Turn off with: fix-opera-ffmpeg-mp4.sh --auto-off
DPkg::Post-Invoke { "if [ -x $AUTO_SCRIPT ]; then timeout --foreground 300 $AUTO_SCRIPT --auto || true; fi"; };
EOF

    # Root must run its own copy, which other users can't edit
    if ! as_root install -D -o root -g root -m 755 "$source" "$AUTO_SCRIPT" \
        || ! as_root install -o root -g root -m 644 "$TMP_DIR/hook" "$APT_HOOK"; then
        error "Could not turn on the automatic fix."
        return 1
    fi
    ok "${GREEN}AUTO-FIX ON:${RESET} Opera will be fixed after each apt update of Opera"
    note "Turn it off with --auto-off."
}

auto_off() {
    if ! as_root rm -f "$APT_HOOK" "$AUTO_SCRIPT" "$AUTO_STATE"; then
        error "Could not turn off the automatic fix."
        return 1
    fi
    as_root rmdir "$(dirname "$AUTO_SCRIPT")" "$(dirname "$AUTO_STATE")" 2>/dev/null || true
    ok "AUTO-FIX OFF: The FFmpeg already installed in Opera was kept"
}

# Print what identifies the installed Operas and their FFmpeg, to notice changes
fingerprint() {
    local dir
    for dir in "${OPERAS[@]}"; do
        stat -c '%n %s %Y' "$(opera_binary "$dir")" "$dir/lib_extra/libffmpeg.so" 2>/dev/null || true
    done | cksum
}

fix_opera() {
    local dir="$1" binary chromium version library missing nearby
    local target="$dir/lib_extra/libffmpeg.so"

    echo
    echo "${BOLD}$dir${RESET}"

    if ! binary="$(opera_binary "$dir")"; then
        error "No Opera program was found in this folder."
        return 1
    fi

    chromium="$(detect_chromium "$binary" || true)"
    [[ -n "$chromium" ]] && ok "Detected Chromium $chromium"

    version="$FFMPEG_VERSION"
    if [[ -z "$version" ]]; then
        if [[ -z "$chromium" ]]; then
            error "Could not detect the Chromium version."
            note "Set FFMPEG_VERSION to choose a build yourself."
            return 1
        fi
        if ! version="$(find_build "${chromium%%.*}")"; then
            error "Could not download $NWJS_VERSIONS_URL"
            return 1
        fi
        if [[ -z "$version" ]]; then
            error "No FFmpeg build is available for Chromium ${chromium%%.*}."
            note "It may not be published yet. This Opera was not changed."
            nearby="$(find_build "$((${chromium%%.*} - 1))" || true)"
            if [[ -n "$nearby" ]]; then
                note "The build for the previous Chromium version may work. To try it:"
                note "  OPERA_DIR=\"$dir\" FFMPEG_VERSION=$nearby bash \"$0\""
            fi
            return 1
        fi
    fi

    if ! fetch_build "$version"; then
        error "Could not download FFmpeg $version."
        return 1
    fi
    library="$TMP_DIR/$version/libffmpeg.so"

    if cmp -s "$library" "$target"; then
        ok "${GREEN}UP TO DATE:${RESET} FFmpeg $version is already installed"
        return 0
    fi

    if $CHECK_ONLY; then
        echo "  ${RED}${CROSS} NEEDS FIX:${RESET} Run this script without --check."
        return 1
    fi

    missing="$(ldd "$library" 2>/dev/null | grep 'not found' || true)"
    if [[ -n "$missing" ]]; then
        error "This FFmpeg needs libraries that are not installed:"
        note "$missing"
        return 1
    fi

    # After an update Opera is often still open. Replacing the file is safe then,
    # because "install" creates a new one and the running Opera keeps the old one.
    if ! $AUTO && pgrep -f "^$binary( |\$)" >/dev/null 2>&1; then
        error "This Opera is running. Close it completely and try again."
        return 1
    fi

    # Ask for the password first, so the prompt does not mix with the progress
    if [[ ! -w "$dir" ]] && ! sudo -v; then
        error "Administrator access is needed to install FFmpeg."
        return 1
    fi

    if ! run_step "Installing libffmpeg.so" \
        run_with_access_to "$dir" install -D -m 755 "$library" "$target" \
        || ! cmp -s "$library" "$target"; then
        error "Installation failed."
        return 1
    fi
    ok "${GREEN}FIXED:${RESET} Installed FFmpeg $version"
    note "$target"
}

if [[ $ACTION != fix ]]; then
    echo
    "$ACTION"
    exit
fi

mapfile -t OPERAS < <(find_operas)

if $AUTO; then
    # Stay silent unless Opera changed. After a failure, try again the next day.
    [[ ${#OPERAS[@]} -gt 0 ]] || exit 0
    saved="$(cat "$AUTO_STATE" 2>/dev/null || true)"
    current="$(fingerprint)"
    if [[ "$saved" == "$current" || "$saved" == "$current failed $(date +%F)" ]]; then
        exit 0
    fi
fi

echo
echo "${BOLD}Opera Linux Video Codec Fix${RESET}"

if [[ "$(uname -m)" != "x86_64" ]]; then
    error "This script requires x86_64 Linux."
    exit 1
fi

for tool in wget unzip; do
    if ! command -v "$tool" >/dev/null; then
        error "Please install '$tool' and run this script again."
        exit 1
    fi
done

if [[ ${#OPERAS[@]} -eq 0 ]]; then
    error "No Opera installed from a .deb or .rpm package was found."
    echo "Snap and Flatpak versions are read-only and can't be fixed this way."
    echo "If Opera is somewhere else, set OPERA_DIR to its folder."
    exit 1
fi

FAILED=0
for dir in "${OPERAS[@]}"; do
    fix_opera "$dir" || FAILED=$((FAILED + 1))
done

if $AUTO; then
    current="$(fingerprint)"
    [[ $FAILED -eq 0 ]] || current+=" failed $(date +%F)"
    mkdir -p "$(dirname "$AUTO_STATE")"
    echo "$current" >"$AUTO_STATE"
fi

echo
if [[ $FAILED -gt 0 ]]; then
    echo "$FAILED of ${#OPERAS[@]} Opera installation(s) still need attention. See above."
    exit 1
fi

if $AUTO; then
    echo "Done. If Opera is open, restart it."
elif [[ ! -f "$APT_HOOK" ]]; then
    echo "Done. Run this script again if video stops working after an Opera update."
    if [[ -d "$(dirname "$APT_HOOK")" ]]; then
        echo "To do that automatically, run it once with --auto-on."
    fi
elif cmp -s "${BASH_SOURCE[0]}" "$AUTO_SCRIPT"; then
    echo "Done. The automatic fix after Opera updates is on."
else
    echo "Done. The automatic fix is on, but uses a different version of this script."
    echo "Run this script with --auto-on to update it."
fi
