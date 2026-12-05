# shellcheck shell=bash

img2pdf_available() {
    tool_exists img2pdf
}

img2pdf_reads() {
    case $1 in
        png | jpeg | tiff | jp2 | gif) return 0 ;;
        *) return 1 ;;
    esac
}

img2pdf_writes() {
    [[ $1 == pdf ]]
}

img2pdf_convert() {
    run_tool img2pdf "$1" --output "$2"
}
