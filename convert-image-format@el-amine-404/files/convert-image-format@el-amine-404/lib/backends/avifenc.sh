# shellcheck shell=bash

avifenc_available() {
    tool_exists avifenc
}

avifenc_reads() {
    [[ $1 == png || $1 == jpeg ]]
}

avifenc_writes() {
    [[ $(fmt_family "$1") == avif ]]
}

avifenc_convert() {
    run_tool avifenc "$1" "$2"
}
