# shellcheck shell=bash

cjxl_available() {
    tool_exists cjxl
}

cjxl_reads() {
    [[ $1 == png || $1 == jpeg || $1 == gif ]]
}

cjxl_writes() {
    [[ $1 == jxl ]]
}

cjxl_convert() {
    run_tool cjxl "$1" "$2"
}

djxl_available() {
    tool_exists djxl
}

djxl_reads() {
    [[ $1 == jxl ]]
}

djxl_writes() {
    [[ $1 == png ]]
}

djxl_convert() {
    run_tool djxl "$1" "$2" || run_tool djxl "$1" "$2" --bits_per_sample=8
}
