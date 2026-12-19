# shellcheck shell=bash

MERGE_GIF_DELAY=20
MERGE_INPUTS=()
MERGE_TEMP_FILES=()

merge_cleanup() {
    ((${#MERGE_TEMP_FILES[@]})) && rm -f -- "${MERGE_TEMP_FILES[@]}"
    MERGE_TEMP_FILES=()
}

merge_is_ready() {
    local in="$1" fmt="$2" kind
    kind=$(file_kind "$in")
    magick_reads "$kind" || return 1
    [[ $fmt == gif ]] && return 0
    img2pdf_reads "$kind" && ! magick_has_deep_alpha "$in"
}

merge_reduce_depth() {
    magick_has_deep_alpha "$1" || return 0
    run_tool "$MAGICK_BIN" "$1" -depth 8 "PNG:$1"
}

merge_render_png() {
    local in="$1" png="$2" kind
    kind=$(file_kind "$in")
    if magick_reads "$kind"; then
        run_tool "$MAGICK_BIN" "${in}[0]" -depth 8 "PNG:$png"
    else
        convert_decode_to_png "$in" "$kind" "$png" && merge_reduce_depth "$png"
    fi
}

merge_prepare_input() {
    local in="$1" fmt="$2" png
    if merge_is_ready "$in" "$fmt"; then
        MERGE_INPUTS+=("$in")
        return 0
    fi
    png=$(file_temp_beside "$in" png) || return 1
    MERGE_TEMP_FILES+=("$png")
    merge_render_png "$in" "$png" && MERGE_INPUTS+=("$png")
}

merge_prepare_inputs() {
    local fmt="$1" path
    shift
    MERGE_INPUTS=()
    for path in "$@"; do
        merge_prepare_input "$path" "$fmt" || return 1
    done
}

merge_first_frames() {
    local path
    for path in "$@"; do
        printf '%s[0]\n' "$path"
    done
}

merge_gif() {
    local out="$1" frames
    mapfile -t frames < <(merge_first_frames "${MERGE_INPUTS[@]}")
    run_tool "$MAGICK_BIN" -delay "$MERGE_GIF_DELAY" -loop 0 "${frames[@]}" "GIF:$out"
}

merge_pdf_with_img2pdf() {
    img2pdf_available && run_tool img2pdf "${MERGE_INPUTS[@]}" --output "$1"
}

merge_pdf_with_magick() {
    local out="$1" frames
    mapfile -t frames < <(merge_first_frames "${MERGE_INPUTS[@]}")
    run_tool "$MAGICK_BIN" "${frames[@]}" "PDF:$out"
}

merge_build() {
    case $1 in
        gif) merge_gif "$2" ;;
        pdf) merge_pdf_with_img2pdf "$2" || merge_pdf_with_magick "$2" ;;
    esac
}

merge_publish() {
    local temp="$1" wanted="$2" fmt="$3"
    if file_verify "$temp" "$fmt"; then
        file_publish "$temp" "$wanted"
        return 0
    fi
    rm -f -- "$temp"
    [[ -n $CONVERT_ERROR ]] || convert_fail "$(convert_tool_error "$fmt")"
    return 1
}

merge_into() {
    local fmt="$1" wanted="$2" temp
    shift 2
    CONVERT_ERROR=""
    magick_available || {
        convert_fail "$(tool_missing_message convert "$fmt")"
        return 1
    }
    temp=$(file_temp_beside "$wanted" "$fmt") || return 1
    merge_prepare_inputs "$fmt" "$@" && merge_build "$fmt" "$temp"
    merge_cleanup
    merge_publish "$temp" "$wanted" "$fmt"
}

merge_output_path() {
    local chosen="$1" fmt="$2"
    [[ $(file_ext "$chosen") == "$fmt" ]] || chosen="$chosen.$fmt"
    printf '%s' "$chosen"
}
