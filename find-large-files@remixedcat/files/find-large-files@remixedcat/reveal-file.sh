#!/bin/sh
TARGET="$1"
[ -z "$TARGET" ] && exit 1
DIR="$(dirname "$TARGET")"
if command -v nemo >/dev/null 2>&1; then
    nemo "$TARGET" >/dev/null 2>&1 &
else
    xdg-open "$DIR" >/dev/null 2>&1 &
fi
