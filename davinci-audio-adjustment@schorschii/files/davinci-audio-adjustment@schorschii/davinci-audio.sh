#!/bin/bash

# author: schorschii

APP=$(/usr/bin/which xenity || /usr/bin/which zenity || /usr/bin/which yad)

if [[ -z "${APP}" ]]; then
	/usr/bin/echo "Need one of xenity, zenity, or yad to be installed" >&2
	exit 1
fi

overwrite=NO
if "${APP}" --question --text="Do you want to overwrite the original file(s)?"; then
	overwrite=YES
fi

for file in "$@"; do

	filePath="file://$file"

	ffmpeg -i "$filePath" -map 0:v -map 0:a -acodec pcm_s16le -vcodec copy "$filePath.converted.mov" \
		| "${APP}" --progress --text "Please wait...\n$filePath" --auto-close --pulsate --auto-kill --no-cancel

	if [ "$overwrite" == "YES" ]; then
		rm "$file"
		mv "$file.converted.mov" "$file"
	fi

done
