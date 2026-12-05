# shellcheck shell=bash

HEIFENC_CODECS=""
BACKEND_STATE+=(HEIFENC_CODECS)

heifenc_parse_codecs() {
    awk '/encoders:$/ { section = $1 } /^- / && section { print section }' | sort -u
}

heifenc_init() {
    tool_exists heif-enc || return 0
    HEIFENC_CODECS=$(heif-enc --list-encoders 2> /dev/null | heifenc_parse_codecs)
}

heifenc_available() {
    [[ -n $HEIFENC_CODECS ]]
}

heifenc_codec() {
    case $(fmt_family "$1") in
        avif) printf 'AVIF' ;;
        heic) printf 'HEIC' ;;
        *) return 1 ;;
    esac
}

heifenc_reads() {
    [[ $1 == png || $1 == jpeg ]]
}

heifenc_writes() {
    local codec
    codec=$(heifenc_codec "$1") && grep -qx -- "$codec" <<< "$HEIFENC_CODECS"
}

heifenc_convert() {
    local -a options=()
    [[ $(heifenc_codec "$3") == AVIF ]] && options=(-A)
    run_tool heif-enc "${options[@]}" -o "$2" "$1"
}
