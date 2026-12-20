#!/bin/bash
# Create a website shortcut (.desktop launcher) in the folder Nemo passes as $1.
# The shortcut opens the URL in the user's default browser (xdg-open).

TEXTDOMAIN="web-shortcut@rerem8433"
TEXTDOMAINDIR="${XDG_DATA_HOME:-$HOME/.local/share}/locale"
export TEXTDOMAIN TEXTDOMAINDIR

# gettext is part of gettext-base (always installed on Linux Mint); fall back to English.
if ! command -v gettext >/dev/null 2>&1; then
    gettext() { printf '%s' "$1"; }
fi

TITLE=$(gettext "Website shortcut")

error() {
    zenity --error --title="$TITLE" --text="$1"
}

target_dir="${1:-}"

if [[ -z "$target_dir" || ! -d "$target_dir" ]]; then
    error "$(gettext "Unable to determine the destination folder.")"
    exit 1
fi

if [[ ! -w "$target_dir" ]]; then
    error "$(gettext "This folder is not writable.")"
    exit 1
fi

# URL
url=$(zenity --entry \
    --title="$TITLE" \
    --text="$(gettext "Website address:")" \
    --entry-text="https://" \
    --width=500) || exit 0

url="${url//$'\r'/}"
url="${url//$'\n'/}"
url="${url#"${url%%[![:space:]]*}"}"
url="${url%"${url##*[![:space:]]}"}"

[[ "$url" != *"://"* ]] && url="https://$url"

if [[ ! "$url" =~ ^https?://[^[:space:]/]+[^[:space:]]*$ ]]; then
    error "$(gettext "Invalid web address.")"
    exit 1
fi

# Name
name=$(zenity --entry \
    --title="$TITLE" \
    --text="$(gettext "Shortcut name:")" \
    --width=500) || exit 0

[[ -z "${name//[[:space:]]/}" ]] && exit 0

if [[ "$name" == *$'\n'* || "$name" == *$'\r'* ]]; then
    error "$(gettext "The name contains forbidden characters.")"
    exit 1
fi

# File name
slug=$(printf '%s' "$name" |
    iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null |
    tr '[:upper:]' '[:lower:]' |
    sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g')

[[ -z "$slug" ]] && slug="website"

file="$target_dir/$slug.desktop"

if [[ -e "$file" || -L "$file" ]]; then
    zenity --question \
        --title="$TITLE" \
        --text="$(gettext "This shortcut already exists.\nDo you want to replace it?")" \
        --ok-label="$(gettext "Replace")" \
        --cancel-label="$(gettext "Cancel")" || exit 0
fi

# Desktop Entry string value: escape backslashes and control characters.
escape_value() {
    local s="$1"
    s=${s//\\/\\\\}
    s=${s//$'\t'/\\t}
    printf '%s' "$s"
}

# URL for the Exec key: percent-encode every character that has a meaning in
# Exec quoting ("  `  $  \) and double % (field codes), so no escaping is needed.
exec_url() {
    local s="$1"
    s=${s//\"/%22}
    s=${s//\`/%60}
    s=${s//\$/%24}
    s=${s//\\/%5C}
    s=${s//%/%%}
    printf '%s' "$s"
}

safe_name=$(escape_value "$name")
safe_comment=$(escape_value "$url")
safe_url=$(exec_url "$url")

tmpfile=$(mktemp "$target_dir/.web-shortcut-XXXXXX") || {
    error "$(gettext "Unable to create the shortcut.")"
    exit 1
}

cat > "$tmpfile" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=$safe_name
Comment=$safe_comment
Exec=xdg-open "$safe_url"
Icon=web-browser
Terminal=false
Categories=Network;
EOF

chmod 755 "$tmpfile"

if ! mv -f -- "$tmpfile" "$file"; then
    rm -f -- "$tmpfile"
    error "$(gettext "Unable to create the shortcut.")"
    exit 1
fi

# Let Nemo launch it without the "untrusted launcher" prompt.
gio set "$file" metadata::trusted true 2>/dev/null || true

zenity --info --no-markup \
    --title="$TITLE" \
    --text="$(printf "$(gettext "Shortcut created in:\n%s")" "$target_dir")"
