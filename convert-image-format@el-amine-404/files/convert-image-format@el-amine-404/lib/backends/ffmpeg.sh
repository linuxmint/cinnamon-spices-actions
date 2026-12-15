# shellcheck shell=bash

ffmpeg_available() {
    tool_exists ffmpeg
}

ffmpeg_reads() {
    [[ $1 != other && $1 != svg ]]
}

ffmpeg_writes() {
    [[ $1 == apng ]]
}

ffmpeg_convert() {
    run_tool ffmpeg -nostdin -y -loglevel error -i "$1" -plays 0 -f apng "$2"
}
