# shellcheck shell=bash

CONVERT_ERROR=""

convert_fail() {
    CONVERT_ERROR="$1"
    log_line "error: $1"
    return 1
}

convert_tool_error() {
    if tool_timed_out; then
        msg "$S_ERR_TIMEOUT" "$TOOL_TIMEOUT"
    else
        printf '%s: %s' "$1" "$(tail -n 3 <<< "$TOOL_OUTPUT")"
    fi
}

convert_attempt() {
    local backend="$1" in="$2" out="$3" fmt="$4"
    if ! backend_convert "$backend" "$in" "$out" "$fmt"; then
        convert_fail "$(convert_tool_error "$backend")"
        return 1
    fi
    file_verify "$out" "$fmt" && return 0
    log_line "$backend wrote $(file_mime "$out"), expected $fmt"
    convert_fail "$(msg "$S_ERR_INVALID_OUTPUT" "$fmt")"
}

convert_decode_to_png() {
    local in="$1" kind="$2" png="$3" decoder
    while read -r decoder; do
        convert_attempt "$decoder" "$in" "$png" png && return 0
    done < <(backends_decoding "$kind")
    return 1
}

convert_through_png() {
    local writer="$1" in="$2" kind="$3" out="$4" fmt="$5" png status
    backend_reads "$writer" png || return 1
    png=$(file_temp_beside "$out" png) || return 1
    convert_decode_to_png "$in" "$kind" "$png" && convert_attempt "$writer" "$png" "$out" "$fmt"
    status=$?
    rm -f -- "$png"
    return "$status"
}

convert_with_writer() {
    local writer="$1" in="$2" kind="$3" out="$4" fmt="$5"
    if backend_reads "$writer" "$kind"; then
        convert_attempt "$writer" "$in" "$out" "$fmt"
    else
        convert_through_png "$@"
    fi
}

convert_with_any_writer() {
    local in="$1" out="$2" fmt="$3" kind writer
    kind=$(file_kind "$in")
    while read -r writer; do
        convert_with_writer "$writer" "$in" "$kind" "$out" "$fmt" && return 0
    done < <(backends_writing "$fmt")
    [[ -n $CONVERT_ERROR ]] || convert_fail "$(msg "$S_ERR_NO_WRITER" "$fmt")"
    return 1
}

convert_gzip() {
    gzip -9 -n -c -- "$1" > "$2"
}

convert_to_svgz() {
    local in="$1" out="$2" svg status
    svg=$(file_temp_beside "$out" svg) || return 1
    convert_with_any_writer "$in" "$svg" svg && convert_gzip "$svg" "$out" && file_verify "$out" svgz
    status=$?
    rm -f -- "$svg"
    return "$status"
}

convert_to_temp() {
    case $3 in
        svgz) convert_to_svgz "$@" ;;
        *) convert_with_any_writer "$@" ;;
    esac
}

convert_image() {
    local in="$1" wanted="$2" fmt="$3" temp
    CONVERT_ERROR=""
    temp=$(file_temp_beside "$wanted" "$(fmt_temp_ext "$fmt")") || return 1
    if convert_to_temp "$in" "$temp" "$fmt"; then
        file_publish "$temp" "$wanted"
        return 0
    fi
    rm -f -- "$temp"
    return 1
}

convert_is_frame_split() {
    local in="$1" fmt="$2"
    [[ $(file_kind "$in") == gif ]] && ! fmt_is_animated "$(fmt_family "$fmt")" &&
        magick_available && (($(magick_frame_count "$in") > 1))
}

convert_frames_to_dir() {
    local in="$1" dir="$2" fmt="$3"
    run_tool "$MAGICK_BIN" "$in" -coalesce "$(fmt_coder "$fmt"):$dir/frame_%05d.$(fmt_temp_ext "$fmt")"
}

convert_publish_frames() {
    local dir="$1" wanted_stem="$2" fmt="$3" frame number
    for frame in "$dir"/frame_*; do
        file_verify "$frame" "$fmt" || return 1
    done
    for frame in "$dir"/frame_*; do
        number=$(file_stem "$frame")
        file_publish "$frame" "${wanted_stem}_${number}.$fmt"
    done
}

convert_gif_frames() {
    local in="$1" wanted="$2" fmt="$3" dir status
    CONVERT_ERROR=""
    dir=$(file_temp_dir_beside "$wanted") || return 1
    if convert_frames_to_dir "$in" "$dir" "$fmt"; then
        convert_publish_frames "$dir" "${wanted%.*}" "$fmt" || convert_fail "$(msg "$S_ERR_INVALID_OUTPUT" "$fmt")"
    else
        convert_fail "$(convert_tool_error "$MAGICK_BIN")"
    fi
    status=$?
    rm -rf -- "$dir"
    return "$status"
}

convert_file() {
    if convert_is_frame_split "$1" "$3"; then
        convert_gif_frames "$@"
    else
        convert_image "$@"
    fi
}
