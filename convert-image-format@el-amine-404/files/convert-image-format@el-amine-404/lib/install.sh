# shellcheck shell=bash

INSTALL_DISMISSED_STATUS=126

install_question() {
    printf '%s\n\n%s\n\n%s' "$1" "${*:2}" "$S_INSTALL_ASK"
}

install_manual_text() {
    printf '%s\n\n%s' "$1" "$(pkg_hint "${@:2}")"
}

install_log_path() {
    printf '%s/install.log' "$LOG_DIR"
}

install_failure_text() {
    printf '%s\n\n%s\n\n%s\n\n%s' "$S_INSTALL_FAILED" "$(tail -n 3 -- "$(install_log_path)")" \
        "$(pkg_hint "$@")" "$(msg "$S_LOG_LOCATION" "$LOG_FILE")"
}

install_failed() {
    (($1 != 0 && $1 != INSTALL_DISMISSED_STATUS))
}

install_record() {
    log_append_file "$(install_log_path)"
    log_line "install exit: $1"
}

install_start() {
    log_line "install: $*"
    pkg_install "$@" > "$(install_log_path)" 2>&1
}

install_run() {
    local pid status=0
    install_start "$@" &
    pid=$!
    ui_wait_for "$pid" "$(msg "$S_INSTALL_PROGRESS" "$*")"
    wait "$pid" || status=$?
    install_record "$status"
    if install_failed "$status"; then
        ui_error "$(install_failure_text "$@")"
    fi
    return "$status"
}

install_refresh() {
    hash -r
    backends_init
    pkg_init
}

install_offer() {
    local reason="$1"
    local -a packages
    shift
    mapfile -t packages < <(pkg_missing "$@")
    ((${#packages[@]} > 0)) || return 1
    if ! pkg_can_install; then
        ui_error "$(install_manual_text "$reason" "${packages[@]}")"
        return 1
    fi
    ui_confirm_install "$(install_question "$reason" "${packages[@]}")" || return 1
    install_run "${packages[@]}" || return 1
    install_refresh
}

install_dialog_manual_text() {
    if pkg_uses_apt; then
        install_manual_text "$S_DIALOG_REQUIRED" "$DIALOG_PACKAGE"
    else
        printf '%s' "$S_DIALOG_REQUIRED"
    fi
}

install_dialog_can_offer() {
    pkg_can_install && notify_available && notify_supports_actions
}

install_dialog_package() {
    local status=0
    install_start "$DIALOG_PACKAGE" || status=$?
    install_record "$status"
    if install_failed "$status"; then
        notify_show "$(install_failure_text "$DIALOG_PACKAGE")"
    fi
    return "$status"
}

install_dialog_tool() {
    log_line "dialog: neither ${DIALOG_TOOLS[*]} found"
    if ! install_dialog_can_offer; then
        notify_show "$(install_dialog_manual_text)"
        return 1
    fi
    notify_ask "$S_DIALOG_REQUIRED $S_DIALOG_INSTALL_ASK" "$S_INSTALL_OK" || return 1
    install_dialog_package || return 1
    hash -r
    dialog_init
}
