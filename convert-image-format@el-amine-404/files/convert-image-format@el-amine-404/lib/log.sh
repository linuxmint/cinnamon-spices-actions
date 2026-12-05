# shellcheck shell=bash

LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/convert-image-format"
LOG_FILE="$LOG_DIR/last.log"

log_init() {
    mkdir -p -- "$LOG_DIR"
    : > "$LOG_FILE"
}

log_target() {
    printf '%s' "${JOB_LOG:-$LOG_FILE}"
}

log_line() {
    printf '%(%H:%M:%S)T %s\n' -1 "$*" >> "$(log_target)"
}

log_block() {
    local label="$1" text="$2"
    [[ -n $text ]] || return 0
    printf '%s\n' "$text" | sed "s/^/    $label| /" >> "$(log_target)"
}

log_append_file() {
    [[ -s $1 ]] && cat -- "$1" >> "$LOG_FILE"
    return 0
}

log_environment() {
    local tool
    log_line "convert-image-format $(action_version)"
    log_line "system: $(uname -srm)"
    log_line "bash: $BASH_VERSION"
    log_line "PATH: $PATH"
    for tool in "${KNOWN_TOOLS[@]}"; do
        log_line "tool $tool: $(tool_describe "$tool")"
    done
}

log_on_unexpected_error() {
    log_line "unexpected failure (exit $1) at ${2##*/}:$3: $4"
}

log_trap_errors() {
    set -o errtrace
    trap 'log_on_unexpected_error "$?" "${BASH_SOURCE[0]}" "$LINENO" "$BASH_COMMAND"' ERR
}

log_debug_enabled() {
    [[ ${CONVERT_IMAGE_FORMAT_DEBUG:-0} == 1 ]]
}

log_enable_debug() {
    exec {BASH_XTRACEFD}>> "$(log_target)"
    set -x
}

action_version() {
    sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$CIF_ROOT/metadata.json"
}
