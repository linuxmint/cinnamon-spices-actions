# shellcheck shell=bash

rsvg_available() {
    tool_exists rsvg-convert
}

rsvg_reads() {
    [[ $1 == svg ]]
}

rsvg_writes() {
    [[ $1 == png || $1 == pdf ]]
}

rsvg_convert() {
    run_tool rsvg-convert -f "$3" -o "$2" "$1"
}
