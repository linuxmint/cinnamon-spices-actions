# shellcheck shell=bash

REPORT_SEPARATOR='--------------------------------------------------'
REPORT_ENTRIES=()

report_add() {
    REPORT_ENTRIES+=("$1" "$2")
}

report_is_empty() {
    ((${#REPORT_ENTRIES[@]} == 0))
}

report_render() {
    local index
    for ((index = 0; index < ${#REPORT_ENTRIES[@]}; index += 2)); do
        printf '%s\nFILE:  %s\nERROR: %s\n' "$REPORT_SEPARATOR" \
            "${REPORT_ENTRIES[index]}" "${REPORT_ENTRIES[index + 1]}"
    done
    printf '%s\n\n%s\n' "$REPORT_SEPARATOR" "$(msg "$S_LOG_LOCATION" "$LOG_FILE")"
}

report_write() {
    report_render > "$1"
}
