# shellcheck shell=bash

# shellcheck disable=SC2034
DIALOG_TOOLS=(xenity zenity)
DIALOG_PACKAGE=xenity
DIALOG_TOOL=""

dialog_find() {
    local tool
    for tool in "${DIALOG_TOOLS[@]}"; do
        if tool_exists "$tool"; then
            printf '%s' "$tool"
            return 0
        fi
    done
    return 1
}

dialog_init() {
    DIALOG_TOOL=$(dialog_find)
}

dialog() {
    "$DIALOG_TOOL" "$@"
}
