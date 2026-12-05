# shellcheck shell=bash

msg() {
    local format="$1"
    shift
    # shellcheck disable=SC2059
    printf -- "$format" "$@"
}

trim() {
    local text="$1"
    text="${text#"${text%%[![:space:]]*}"}"
    printf '%s' "${text%"${text##*[![:space:]]}"}"
}

lines_to_text() {
    local IFS=$'\n'
    printf '%s' "$*"
}
