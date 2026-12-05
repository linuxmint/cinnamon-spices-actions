# shellcheck shell=bash

VIPS_FOREIGN=""
VIPS_HEIF_FORMATS=""
BACKEND_STATE+=(VIPS_FOREIGN VIPS_HEIF_FORMATS)

vips_can_encode() {
    local dir status=0
    dir=$(mktemp -d) || return 1
    vips black "$dir/probe.$1" 16 16 > /dev/null 2>&1 || status=$?
    rm -rf -- "$dir"
    return "$status"
}

vips_probe_heif_formats() {
    local fmt
    for fmt in avif heic; do
        vips_can_encode "$fmt" && printf '%s\n' "$fmt"
    done
    return 0
}

vips_init() {
    tool_exists vips || return 0
    VIPS_FOREIGN=$(vips -l foreign 2> /dev/null)
    VIPS_HEIF_FORMATS=""
    vips_has_operation heifsave || return 0
    VIPS_HEIF_FORMATS=$(vips_probe_heif_formats)
}

vips_available() {
    [[ -n $VIPS_FOREIGN ]]
}

vips_has_operation() {
    [[ $VIPS_FOREIGN == *"($1)"* ]]
}

vips_saver() {
    case $(fmt_family "$1") in
        png) printf 'pngsave' ;;
        jpeg) printf 'jpegsave' ;;
        webp) printf 'webpsave' ;;
        tiff) printf 'tiffsave' ;;
        gif) printf 'gifsave' ;;
        jxl) printf 'jxlsave' ;;
        avif | heic) printf 'heifsave' ;;
        jp2) printf 'jp2ksave' ;;
        *) return 1 ;;
    esac
}

vips_loader() {
    case $1 in
        png) printf 'pngload' ;;
        jpeg) printf 'jpegload' ;;
        webp) printf 'webpload' ;;
        tiff) printf 'tiffload' ;;
        gif) printf 'gifload' ;;
        jxl) printf 'jxlload' ;;
        avif | heic) printf 'heifload' ;;
        jp2 | j2k) printf 'jp2kload' ;;
        svg) printf 'svgload' ;;
        *) printf 'magickload' ;;
    esac
}

vips_reads() {
    vips_has_operation "$(vips_loader "$1")"
}

vips_encodes_heif() {
    grep -qx -- "$(fmt_family "$1")" <<< "$VIPS_HEIF_FORMATS"
}

vips_writes() {
    local saver
    saver=$(vips_saver "$1") && vips_has_operation "$saver" || return 1
    [[ $saver != heifsave ]] || vips_encodes_heif "$1"
}

vips_convert() {
    run_tool vips copy "$1" "$2"
}
