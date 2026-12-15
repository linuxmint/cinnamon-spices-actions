#! /bin/bash

TEXTDOMAIN="calculate-md5sum@schorschii"
TEXTDOMAINDIR="${HOME}/.local/share/locale"

TITLE="MD5SUM"
_BUSY=$"Calculating md5sum..."
BUSY="$(/usr/bin/gettext "$_BUSY")"
APP=$(/usr/bin/which xenity || /usr/bin/which zenity || /usr/bin/which yad)

if [[ -z "${APP}" ]]; then
  /usr/bin/echo "Need one of xenity, zenity, or yad to be installed" >&2
  exit 1
fi

(
  HASH=$(/usr/bin/md5sum "$@")
  exec 1>&-
  "${APP}" --title="${TITLE}" --text-info --no-wrap --font=Monospace <<< ${HASH}
) | "${APP}" --title=MD5SUM --text="${BUSY}" --progress --auto-close --no-cancel --pulsate
