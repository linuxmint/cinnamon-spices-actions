# shellcheck shell=bash

PKG_KNOWN=(
    imagemagick libvips-tools libavif-bin libheif-examples libheif-plugin-x265
    libheif-plugin-aomenc libjxl-tools librsvg2-bin potrace img2pdf poppler-utils ffmpeg
)
declare -A PKG_INSTALLED=()

pkg_query_status() {
    dpkg-query -W -f='${Package} ${db:Status-Status}\n' "$@" 2> /dev/null || true
}

pkg_init() {
    local name status
    PKG_INSTALLED=()
    tool_exists dpkg-query || return 0
    while read -r name status; do
        [[ $status == installed ]] && PKG_INSTALLED[$name]=1
    done < <(pkg_query_status "${PKG_KNOWN[@]}")
    return 0
}

pkg_tools() {
    case $1 in
        imagemagick) printf '%s\n' magick convert ;;
        libvips-tools) printf '%s\n' vips ;;
        libavif-bin) printf '%s\n' avifenc ;;
        libheif-examples) printf '%s\n' heif-enc ;;
        libjxl-tools) printf '%s\n' cjxl djxl ;;
        librsvg2-bin) printf '%s\n' rsvg-convert ;;
        poppler-utils) printf '%s\n' pdftoppm pdfinfo ;;
        potrace | img2pdf | ffmpeg) printf '%s\n' "$1" ;;
    esac
}

pkg_has_tool() {
    local tool
    while read -r tool; do
        tool_exists "$tool" && return 0
    done < <(pkg_tools "$1")
    return 1
}

pkg_unverifiable() {
    ! tool_exists dpkg-query && [[ -z $(pkg_tools "$1") ]]
}

pkg_present() {
    [[ -n ${PKG_INSTALLED[$1]:-} ]] || pkg_has_tool "$1" || pkg_unverifiable "$1"
}

pkg_missing() {
    local name
    for name in "$@"; do
        pkg_present "$name" || printf '%s\n' "$name"
    done
    return 0
}

pkg_for_tool() {
    local name
    for name in "${PKG_KNOWN[@]}"; do
        if pkg_tools "$name" | grep -qx -- "$1"; then
            printf '%s' "$name"
            return 0
        fi
    done
    printf '%s' "$1"
}

pkg_for_format() {
    case $(fmt_family "$1") in
        avif) printf '%s\n' libavif-bin ;;
        heic) printf '%s\n' libheif-examples libheif-plugin-x265 ;;
        jxl) printf '%s\n' libjxl-tools ;;
        svg | svgz) printf '%s\n' potrace imagemagick ;;
        apng) printf '%s\n' ffmpeg ;;
        *) printf '%s\n' imagemagick ;;
    esac
}

pkg_for_input() {
    case $1 in
        jxl) printf '%s\n' libjxl-tools ;;
        pdf) printf '%s\n' poppler-utils ;;
        *) printf '%s\n' imagemagick ;;
    esac
}

pkg_uses_apt() {
    tool_exists apt-get
}

pkg_label() {
    local tool
    if pkg_uses_apt; then
        printf '%s' "$1"
        return 0
    fi
    tool=$(pkg_tools "$1" | head -n 1)
    printf '%s' "${tool:-$1}"
}

pkg_labels() {
    local name
    local -a labels=()
    for name in "$@"; do
        labels+=("$(pkg_label "$name")")
    done
    printf '%s' "${labels[*]}"
}

pkg_hint() {
    if pkg_uses_apt; then
        msg "$S_ERR_INSTALL_HINT" "sudo apt install $*"
    else
        msg "$S_ERR_INSTALL_PROGRAMS" "$(pkg_labels "$@")"
    fi
}

pkg_can_install() {
    pkg_uses_apt && tool_exists pkexec
}

pkg_install() {
    pkexec apt-get install -y -- "$@"
}

pkg_missing_for_format() {
    local -a needed
    mapfile -t needed < <(pkg_for_format "$1")
    pkg_missing "${needed[@]}"
}

pkg_missing_for_input() {
    local -a needed
    mapfile -t needed < <(pkg_for_input "$1")
    pkg_missing "${needed[@]}"
}
