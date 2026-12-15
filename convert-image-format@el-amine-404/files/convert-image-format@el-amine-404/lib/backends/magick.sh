# shellcheck shell=bash

MAGICK_BIN=""
declare -A MAGICK_MODES=()
BACKEND_STATE+=(MAGICK_BIN MAGICK_MODES)

magick_find_bin() {
    if tool_exists magick; then
        printf 'magick'
    elif tool_exists convert; then
        printf 'convert'
    else
        return 1
    fi
}

magick_parse_formats() {
    awk '$1 ~ /^[A-Z0-9-]+\*?$/ {
        name = $1; sub(/\*$/, "", name)
        mode = ($2 ~ /^[r-][w-][+-]$/) ? $2 : $3
        if (mode ~ /^[r-][w-][+-]$/) print name, mode
    }'
}

magick_init() {
    local name mode
    MAGICK_BIN=$(magick_find_bin) || return 0
    while read -r name mode; do
        MAGICK_MODES[$name]=$mode
    done < <("$MAGICK_BIN" -list format 2> /dev/null | magick_parse_formats)
}

magick_available() {
    [[ -n $MAGICK_BIN ]]
}

magick_supports() {
    local mode="${MAGICK_MODES[$(fmt_coder "$1")]:-}"
    [[ $mode == *"$2"* ]]
}

magick_reads() {
    [[ $1 == other ]] || magick_supports "$1" r
}

magick_writes() {
    magick_supports "$1" w
}

magick_input() {
    local path="$1" kind="$2" fmt="$3"
    if fmt_is_animated "$kind" && fmt_is_animated "$(fmt_family "$fmt")"; then
        printf '%s' "$path"
    else
        printf '%s[0]' "$path"
    fi
}

magick_output_options() {
    case $(fmt_family "$1") in
        ico | cur) printf '%s\n' -resize '256x256>' ;;
    esac
}

magick_convert() {
    local in="$1" out="$2" fmt="$3" kind
    local -a options
    kind=$(file_kind "$in")
    mapfile -t options < <(magick_output_options "$fmt")
    run_tool "$MAGICK_BIN" "$(magick_input "$in" "$kind" "$fmt")" "${options[@]}" "$(fmt_coder "$fmt"):$out"
}

magick_frame_count() {
    "$MAGICK_BIN" "$1" -format '%n\n' info: 2> /dev/null | head -n 1
}

magick_has_deep_alpha() {
    local alpha depth
    read -r alpha depth < <("$MAGICK_BIN" "$1[0]" -format '%A %z\n' info: 2> /dev/null)
    [[ $alpha != False && $alpha != Undefined && ${depth:-8} -gt 8 ]]
}
