# shellcheck shell=bash

PDF_MAX_DPI=2400

pdf_normalize_format() {
    case ${1,,} in
        '' | png) printf 'png' ;;
        jpg | jpeg) printf 'jpg' ;;
        tif | tiff) printf 'tiff' ;;
        *) return 1 ;;
    esac
}

pdf_is_positive_integer() {
    [[ $1 =~ ^[0-9]+$ ]] && ((10#$1 >= 1))
}

pdf_validate_dpi() {
    pdf_is_positive_integer "$1" && ((10#$1 <= PDF_MAX_DPI))
}

pdf_validate_pages() {
    local first="$1" last="$2"
    pdf_is_positive_integer "$first" || return 1
    [[ -z $last ]] && return 0
    pdf_is_positive_integer "$last" && ((10#$first <= 10#$last))
}

PDF_ERROR=""

pdf_settings_error() {
    PDF_ERROR="$1"
    return 1
}

pdf_parse_settings() {
    local format dpi first last
    IFS='|' read -r format dpi first last <<< "$1"
    # shellcheck disable=SC2034
    PDF_ERROR=""
    PDF_FORMAT=$(pdf_normalize_format "$(trim "$format")") || pdf_settings_error "$S_ERR_PDF_FORMAT" || return 1
    PDF_DPI=$(trim "$dpi")
    PDF_DPI="${PDF_DPI:-300}"
    pdf_validate_dpi "$PDF_DPI" || pdf_settings_error "$S_ERR_PDF_DPI" || return 1
    PDF_FIRST=$(trim "$first")
    PDF_FIRST="${PDF_FIRST:-1}"
    PDF_LAST=$(trim "$last")
    pdf_validate_pages "$PDF_FIRST" "$PDF_LAST" || pdf_settings_error "$S_ERR_PDF_PAGES" || return 1
    export PDF_FORMAT PDF_DPI PDF_FIRST PDF_LAST
}

pdf_page_count() {
    pdfinfo "$1" 2> /dev/null | awk '/^Pages:/ { print $2 }'
}

pdf_format_flag() {
    case $1 in
        jpg) printf -- '-jpeg' ;;
        tiff) printf -- '-tiff' ;;
        *) printf -- '-png' ;;
    esac
}

pdf_exceeds_document() {
    local count="$1"
    [[ -n $PDF_LAST && -n $count ]] && ((10#$PDF_LAST > count))
}

pdf_render() {
    local in="$1" dir="$2" last="$3"
    local -a range=(-f "$PDF_FIRST")
    [[ -n $last ]] && range+=(-l "$last")
    run_tool pdftoppm "$(pdf_format_flag "$PDF_FORMAT")" -r "$PDF_DPI" "${range[@]}" \
        -forcenum -sep _ "$in" "$dir/pg"
}

pdf_pages_valid() {
    local dir="$1" page found=1
    for page in "$dir"/pg_*; do
        file_verify "$page" "$PDF_FORMAT" || return 1
        found=0
    done
    return "$found"
}

pdf_render_checked() {
    pdf_render "$@" || {
        convert_fail "$(convert_tool_error pdftoppm)"
        return 1
    }
    pdf_pages_valid "$2" || convert_fail "$(msg "$S_ERR_INVALID_OUTPUT" "$PDF_FORMAT")"
}

pdf_to_images() {
    local in="$1" count dir
    # shellcheck disable=SC2034
    CONVERT_ERROR=""
    tool_exists pdftoppm || {
        convert_fail "$(tool_missing_message pdftoppm "$S_PDF_TITLE")"
        return 1
    }
    count=$(pdf_page_count "$in")
    pdf_exceeds_document "$count" && {
        convert_fail "$(msg "$S_ERR_PDF_PAGE_COUNT" "$count")"
        return 1
    }
    dir=$(file_temp_dir_beside "$in") || return 1
    if pdf_render_checked "$in" "$dir" "${PDF_LAST:-$count}"; then
        dir_publish "$dir" "$(file_dir "$in")/$(file_stem "$in")_images"
        return 0
    fi
    rm -rf -- "$dir"
    return 1
}
