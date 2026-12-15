#!/bin/bash

# author: schorschii

APP=$(/usr/bin/which xenity || /usr/bin/which zenity || /usr/bin/which yad)

if [[ -z "${APP}" ]]; then
	/usr/bin/echo "Need one of xenity, zenity, or yad to be installed" >&2
	exit 1
fi

for file in "$@"; do

	# start ghostscript for PDF conversion
	gs -sDEVICE=pdfwrite \
	   -dCompatibilityLevel=1.4 \
	   -dPDFSETTINGS=/ebook \
	   -dNOPAUSE -dQUIET -dBATCH \
	   -sOutputFile="$file.compressed.pdf" \
	   "$file" \
	   | "${APP}" --text "$file" \
	            --progress --auto-close --pulsate --auto-kill --no-cancel

done
