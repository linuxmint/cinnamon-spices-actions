# shellcheck shell=bash

TOOL_TIMEOUT="${CONVERT_IMAGE_FORMAT_TIMEOUT:-300}"
TOOL_OUTPUT=""
TOOL_STATUS=0

# shellcheck disable=SC2034
KNOWN_TOOLS=(
    xenity zenity notify-send pkexec apt-get file magick convert vips avifenc heif-enc cjxl djxl
    rsvg-convert vtracer potrace img2pdf pdftoppm pdfinfo ffmpeg gzip
)

USER_TOOL_DIRS=("$HOME/.local/bin" "$HOME/bin" "$HOME/.cargo/bin")
SYSTEM_TOOL_DIRS=(/usr/local/bin /usr/bin /bin /snap/bin)

path_contains() {
    [[ ":$PATH:" == *":$1:"* ]]
}

path_prepend() {
    [[ -d $1 ]] && ! path_contains "$1" && PATH="$1:$PATH"
    return 0
}

path_append() {
    [[ -d $1 ]] && ! path_contains "$1" && PATH="$PATH:$1"
    return 0
}

tool_path_init() {
    local dir
    for dir in "${USER_TOOL_DIRS[@]}"; do
        path_prepend "$dir"
    done
    for dir in "${SYSTEM_TOOL_DIRS[@]}"; do
        path_append "$dir"
    done
    export PATH
}

tool_exists() {
    command -v -- "$1" > /dev/null 2>&1
}

tool_describe() {
    command -v -- "$1" 2> /dev/null || printf 'not found'
}

tool_missing_message() {
    printf '%s\n%s' "$(msg "$S_ERR_MISSING_TOOL" "$1" "$2")" "$(pkg_hint "$(pkg_for_tool "$1")")"
}

tool_timed_out() {
    [[ $TOOL_STATUS == 124 || $TOOL_STATUS == 137 ]]
}

run_tool() {
    TOOL_STATUS=0
    log_line "run: $*"
    TOOL_OUTPUT=$(timeout --kill-after=10 "$TOOL_TIMEOUT" "$@" 2>&1 < /dev/null) || TOOL_STATUS=$?
    log_block out "$TOOL_OUTPUT"
    log_line "exit: $TOOL_STATUS"
    return "$TOOL_STATUS"
}
