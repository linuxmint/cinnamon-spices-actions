# shellcheck shell=bash

BACKENDS=(magick vips avifenc heifenc cjxl djxl ffmpeg rsvg img2pdf vtracer potrace)
BACKEND_STATE=()

backend_has_function() {
    declare -F -- "$1" > /dev/null
}

backends_init() {
    local backend
    for backend in "${BACKENDS[@]}"; do
        backend_has_function "${backend}_init" && "${backend}_init"
    done
    return 0
}

backends_state_file() {
    printf '%s/backends.state' "$JOB_DIR"
}

backends_save_state() {
    declare -p "${BACKEND_STATE[@]}" | sed -E 's/^declare -(-|([a-zA-Z]+)) /declare -g\2 /' > "$(backends_state_file)"
}

backends_load_state() {
    local state
    state=$(backends_state_file)
    [[ -r $state ]] || return 1
    # shellcheck source=/dev/null
    source "$state"
}

backend_available() {
    "${1}_available"
}

backend_reads() {
    "${1}_reads" "$2"
}

backend_writes() {
    "${1}_writes" "$2"
}

backend_convert() {
    "${1}_convert" "$2" "$3" "$4"
}

backend_can_write() {
    backend_available "$1" && backend_writes "$1" "$2"
}

backends_writing() {
    local backend
    while read -r backend; do
        backend_can_write "$backend" "$1" && printf '%s\n' "$backend"
    done < <(fmt_writers "$1")
    return 0
}

backends_decoding() {
    local backend
    while read -r backend; do
        backend_can_write "$backend" png && backend_reads "$backend" "$1" && printf '%s\n' "$backend"
    done < <(fmt_decoders "$1")
    return 0
}

fmt_is_writable() {
    case $1 in
        svgz) tool_exists gzip && fmt_is_writable svg ;;
        *) [[ -n $(backends_writing "$1") ]] ;;
    esac
}

fmts_writable() {
    local fmt
    for fmt in "${FMT_TARGETS[@]}"; do
        fmt_is_writable "$fmt" && printf '%s\n' "$fmt"
    done
    return 0
}
