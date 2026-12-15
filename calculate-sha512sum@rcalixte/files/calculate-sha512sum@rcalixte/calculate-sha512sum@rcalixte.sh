#! /bin/bash

TEXTDOMAIN="calculate-sha512sum@rcalixte"
TEXTDOMAINDIR="${HOME}/.local/share/locale"
_BUSY=$"Calculating sha512sum for"
BUSY="$(/usr/bin/gettext "$_BUSY")"
BASENAME="$(/usr/bin/basename -a "$@" | /usr/bin/tr '\n' ' ')"
TITLE="SHA512SUM: ${BASENAME}"
APP=$(/usr/bin/which xenity || /usr/bin/which zenity || /usr/bin/which yad)

if [[ -z "${APP}" ]]; then
  /usr/bin/echo "Need one of xenity, zenity, or yad to be installed" >&2
  exit 1
fi

(
  HASH=$(/usr/bin/sha512sum "$@")
  exec 1>&-
  "${APP}" --title="${TITLE}" --info --text="${HASH}" --no-wrap
) | "${APP}" --title="${BUSY}: ${BASENAME%% }..." --progress --auto-close --no-cancel --pulsate
