# shellcheck shell=bash

file_name() {
    printf '%s' "${1##*/}"
}

file_dir() {
    local dir="${1%/*}"
    printf '%s' "${dir:-/}"
}

file_stem() {
    local name
    name=$(file_name "$1")
    [[ $name == ?*.* ]] && name="${name%.*}"
    printf '%s' "$name"
}

file_ext() {
    local name
    name=$(file_name "$1")
    [[ $name == ?*.* ]] && printf '%s' "${name##*.}" | tr '[:upper:]' '[:lower:]'
    return 0
}

file_absolute() {
    realpath -s -- "$1"
}

file_mime() {
    file -b --mime-type -- "$1" 2> /dev/null
}

file_kind() {
    local mime
    mime=$(file_mime "$1")
    if [[ $mime == application/*gzip && $(file_ext "$1") == svgz ]]; then
        printf 'svg'
        return 0
    fi
    fmt_of_mime "$mime"
}

file_is_image() {
    [[ $(file_mime "$1") == image/* || $(file_kind "$1") == svg ]]
}

file_is_pdf() {
    [[ $(file_mime "$1") == application/pdf ]]
}

file_temp_beside() {
    mktemp --tmpdir="$(file_dir "$1")" ".cif.XXXXXX.$2"
}

file_temp_dir_beside() {
    mktemp -d --tmpdir="$(file_dir "$1")" ".cif.XXXXXX"
}

file_candidate() {
    local dir="$1" stem="$2" ext="$3" index="$4"
    if ((index == 0)); then
        printf '%s/%s.%s' "$dir" "$stem" "$ext"
    else
        printf '%s/%s_%s.%s' "$dir" "$stem" "$index" "$ext"
    fi
}

file_default_mode() {
    printf '%o' $((8#$1 & ~8#$(umask)))
}

file_apply_default_mode() {
    find "$1" -type d -exec chmod "$(file_default_mode 777)" {} + \
        -o -type f -exec chmod "$(file_default_mode 666)" {} +
}

file_claim() {
    local source="$1" target="$2"
    if ln -- "$source" "$target" 2> /dev/null; then
        rm -f -- "$source"
        return 0
    fi
    [[ -e $target ]] && return 1
    mv -n -- "$source" "$target"
    [[ ! -e $source ]]
}

file_publish() {
    local source="$1" wanted="$2" dir stem ext index=0 target
    dir=$(file_dir "$wanted")
    stem=$(file_stem "$wanted")
    ext="${wanted##*.}"
    file_apply_default_mode "$source"
    while :; do
        target=$(file_candidate "$dir" "$stem" "$ext" "$index")
        if file_claim "$source" "$target"; then
            log_line "created: $target"
            return 0
        fi
        index=$((index + 1))
    done
}

dir_publish() {
    local source="$1" wanted="$2" index=0 target
    file_apply_default_mode "$source"
    while :; do
        target="$wanted"
        ((index > 0)) && target="${wanted}_$index"
        if [[ ! -e $target ]] && mv -n -T -- "$source" "$target" && [[ ! -e $source ]]; then
            log_line "created: $target"
            return 0
        fi
        index=$((index + 1))
    done
}

file_has_svg_root() {
    head -c 4096 -- "$1" | grep -q '<svg'
}

file_verify_svg() {
    file_has_svg_root "$1"
}

file_verify_svgz() {
    gzip -t -- "$1" 2> /dev/null && gzip -dc -- "$1" | head -c 4096 | grep -q '<svg'
}

file_verify_by_mime() {
    [[ $(file_mime "$1") =~ ^$(fmt_mime_pattern "$2")$ ]]
}

file_verify() {
    local path="$1" fmt="$2"
    [[ -s $path ]] || return 1
    case $(fmt_family "$fmt") in
        svg) file_verify_svg "$path" ;;
        svgz) file_verify_svgz "$path" ;;
        *) file_verify_by_mime "$path" "$fmt" ;;
    esac
}
