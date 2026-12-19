# shellcheck shell=bash

potrace_available() {
    tool_exists potrace && magick_available
}

potrace_reads() {
    magick_reads "$1"
}

potrace_writes() {
    [[ $1 == svg ]]
}

potrace_bitmap() {
    run_tool "$MAGICK_BIN" "$1[0]" -flatten "PBM:$2"
}

potrace_convert() {
    local bitmap status
    bitmap=$(file_temp_beside "$2" pbm) || return 1
    potrace_bitmap "$1" "$bitmap" && run_tool potrace --svg --output "$2" "$bitmap"
    status=$?
    rm -f -- "$bitmap"
    return "$status"
}
