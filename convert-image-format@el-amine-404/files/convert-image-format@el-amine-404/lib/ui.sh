# shellcheck shell=bash

ui_format_columns() {
    printf '%s\n' --column="$S_COLUMN_SELECT" --column="$S_COLUMN_FORMAT" --column="$S_COLUMN_DESCRIPTION"
    [[ $1 == with-notes ]] && printf '%s\n' --column="$S_COLUMN_NOTE"
    return 0
}

ui_format_width() {
    if [[ $1 == with-notes ]]; then printf '780'; else printf '600'; fi
}

ui_choose_format() {
    local layout="$1"
    local -a columns
    shift
    mapfile -t columns < <(ui_format_columns "$layout")
    dialog --list --radiolist \
        --title="$S_FORMAT_TITLE" --text="$S_FORMAT_PROMPT" \
        --height=520 --width="$(ui_format_width "$layout")" \
        "${columns[@]}" "$@"
}

ui_confirm_install() {
    dialog --question --no-markup --title="$S_INSTALL_TITLE" --text="$1" --width=420 \
        --ok-label="$S_INSTALL_OK" --cancel-label="$S_INSTALL_CANCEL"
}

ui_wait_for() {
    while kill -0 "$1" 2> /dev/null; do
        sleep 0.5
    done | dialog --progress --pulsate --auto-close --no-cancel \
        --title="$S_INSTALL_TITLE" --text="$2" --width=420
}

ui_confirm_gif_merge() {
    dialog --question --text="$S_GIF_MERGE_PROMPT"
}

ui_confirm_pdf_merge() {
    dialog --question --text="$S_PDF_MERGE_PROMPT" \
        --ok-label="$S_PDF_MERGE_OK" --cancel-label="$S_PDF_MERGE_CANCEL"
}

ui_save_as() {
    dialog --file-selection --save --confirm-overwrite --title="$1" --filename="$2"
}

ui_vtracer_settings() {
    dialog --forms --title="$S_VT_TITLE" --text="$S_VT_TEXT" --separator='|' \
        --add-combo="$S_VT_COLOR_MODE" --combo-values='|color|bw' \
        --add-combo="$S_VT_COLOR_PRECISION" --combo-values='|1|2|3|4|5|6|7|8' \
        --add-combo="$S_VT_PRESET" --combo-values='|bw|poster|photo' \
        --add-combo="$S_VT_CLUSTERING" --combo-values='|stacked|cutout' \
        --add-entry="$S_VT_SPECKLE_FILTER" \
        --add-entry="$S_VT_GRADIENT_STEP" \
        --add-combo="$S_VT_CURVE_MODE" --combo-values='|spline|polygon|pixel' \
        --add-entry="$S_VT_CORNER_THRESHOLD" \
        --add-entry="$S_VT_SEGMENT_LENGTH" \
        --add-entry="$S_VT_SPLICE_THRESHOLD"
}

ui_pdf_settings() {
    dialog --forms --title="$S_PDF_TITLE" --text="$S_PDF_PROMPT" --separator='|' \
        --add-combo="$S_PDF_FORMAT" --combo-values='png|jpg|tiff' \
        --add-entry="$S_PDF_DPI" \
        --add-entry="$S_PDF_FIRST_PAGE" \
        --add-entry="$S_PDF_LAST_PAGE"
}

ui_progress() {
    dialog --progress --title="$S_PROGRESS_TITLE" --text="$S_PROGRESS_TEXT" \
        --percentage=0 --auto-close --no-cancel
}

ui_report() {
    dialog --text-info --title="$S_ERROR_TITLE" --filename="$1" \
        --width=700 --height=450 --font=Monospace
}

ui_warning() {
    dialog --warning --no-markup --title="$S_ERROR_TITLE" --text="$1" --width=400
}

ui_error() {
    dialog --error --no-markup --title="$S_ERROR_TITLE" --text="$1" --width=400
}
