# shellcheck shell=bash

NOTIFY_ICON=image
NOTIFY_ACCEPT=accept

notify_available() {
    tool_exists notify-send
}

notify_supports_actions() {
    notify-send --help 2>&1 | grep -q -- '--action'
}

notify_escape() {
    local text="${1//&/&amp;}"
    text="${text//</&lt;}"
    printf '%s' "${text//>/&gt;}"
}

notify_send() {
    notify-send --urgency=critical --icon="$NOTIFY_ICON" --app-name="$S_APP_NAME" "$@"
}

notify_show() {
    notify_available || return 0
    notify_send "$S_APP_NAME" "$(notify_escape "$1")"
}

notify_ask() {
    local text="$1" accept_label="$2" answer
    answer=$(notify_send --action="$NOTIFY_ACCEPT=$accept_label" "$S_APP_NAME" "$(notify_escape "$text")")
    [[ $answer == "$NOTIFY_ACCEPT" ]]
}
