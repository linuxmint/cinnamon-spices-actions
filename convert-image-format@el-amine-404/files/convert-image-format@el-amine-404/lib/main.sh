# shellcheck shell=bash

IMAGES=()
PDFS=()
SKIPPED=()

main_classify() {
    local path
    for path in "$@"; do
        path=$(file_absolute "$path")
        if file_is_pdf "$path"; then
            PDFS+=("$path")
        elif file_is_image "$path"; then
            IMAGES+=("$path")
        else
            SKIPPED+=("$path")
        fi
    done
}

main_format_note() {
    local -a missing
    fmt_is_writable "$1" && return 0
    mapfile -t missing < <(pkg_missing_for_format "$1")
    if ((${#missing[@]} > 0)); then
        msg "$S_FORMAT_NEEDS" "$(pkg_labels "${missing[@]}")"
    else
        printf '%s' "$S_FORMAT_UNAVAILABLE"
    fi
}

main_format_notes() {
    local fmt
    for fmt in "${FMT_TARGETS[@]}"; do
        main_format_note "$fmt"
        printf '\n'
    done
}

main_has_notes() {
    local note
    for note in "$@"; do
        [[ -n $note ]] && return 0
    done
    return 1
}

main_format_rows() {
    local layout="$1" index fmt
    local -a notes=("${@:2}")
    for index in "${!FMT_TARGETS[@]}"; do
        fmt="${FMT_TARGETS[index]}"
        printf '%s\n' FALSE "$fmt" "$(fmt_description "$fmt")"
        [[ $layout == with-notes ]] && printf '%s\n' "${notes[index]}"
    done
    return 0
}

main_choose_format() {
    local layout=plain
    local -a notes rows
    mapfile -t notes < <(main_format_notes)
    main_has_notes "${notes[@]}" && layout=with-notes
    mapfile -t rows < <(main_format_rows "$layout" "${notes[@]}")
    ui_choose_format "$layout" "${rows[@]}"
}

main_no_writer() {
    ui_error "$(msg "$S_ERR_NO_WRITER" "$1")"
    return 1
}

main_ensure_format() {
    local fmt="$1"
    local -a missing
    fmt_is_writable "$fmt" && return 0
    mapfile -t missing < <(pkg_missing_for_format "$fmt")
    ((${#missing[@]} > 0)) || main_no_writer "$fmt" || return 1
    install_offer "$(msg "$S_INSTALL_FOR_FORMAT" "$fmt")" "${missing[@]}" || return 1
    fmt_is_writable "$fmt" || main_no_writer "$fmt"
}

main_unreadable_kinds() {
    local path kind
    for path in "${IMAGES[@]}"; do
        kind=$(file_kind "$path")
        [[ $kind != other && -z $(backends_decoding "$kind") ]] && printf '%s\n' "$kind"
    done | sort -u
}

main_offer_input_packages() {
    local kind
    local -a kinds missing
    mapfile -t kinds < <(main_unreadable_kinds)
    for kind in "${kinds[@]}"; do
        mapfile -t missing < <(pkg_missing_for_input "$kind")
        ((${#missing[@]} > 0)) || continue
        install_offer "$(msg "$S_INSTALL_FOR_INPUT" "${kind^^}")" "${missing[@]}" || true
    done
}

main_ensure_merge() {
    magick_available && return 0
    install_offer "$S_INSTALL_FOR_MERGE" imagemagick && magick_available
}

main_wants_merge() {
    ((${#IMAGES[@]} > 1)) || return 1
    case $1 in
        gif) ui_confirm_gif_merge ;;
        pdf) ui_confirm_pdf_merge ;;
        *) return 1 ;;
    esac
}

main_merge_title() {
    case $1 in
        gif) printf '%s' "$S_GIF_SAVE_TITLE" ;;
        pdf) printf '%s' "$S_PDF_SAVE_TITLE" ;;
    esac
}

main_merge_default_name() {
    case $1 in
        gif) printf 'animation.gif' ;;
        pdf) printf 'merged_images.pdf' ;;
    esac
}

main_plan_merge() {
    local fmt="$1" suggestion chosen
    suggestion="$(file_dir "${IMAGES[0]}")/$(main_merge_default_name "$fmt")"
    chosen=$(ui_save_as "$(main_merge_title "$fmt")" "$suggestion") || return 0
    [[ -n $chosen ]] || return 0
    job_add merge "$fmt" "$(merge_output_path "$chosen" "$fmt")" "${IMAGES[@]}"
}

main_ask_vtracer_settings() {
    [[ $1 == svg || $1 == svgz ]] && vtracer_available || return 0
    # shellcheck disable=SC2034
    CIF_VT_SETTINGS=$(ui_vtracer_settings)
}

main_plan_conversions() {
    local fmt="$1" path
    for path in "${IMAGES[@]}"; do
        job_add image "$path" "$(file_dir "$path")/$(file_stem "$path").$fmt" "$fmt"
    done
}

main_plan_images() {
    local fmt
    ((${#IMAGES[@]} > 0)) || return 0
    main_offer_input_packages
    fmt=$(main_choose_format) && [[ -n $fmt ]] || return 1
    log_line "format: $fmt"
    main_ensure_format "$fmt" || return 1
    if main_wants_merge "$fmt"; then
        main_ensure_merge || return 1
        main_plan_merge "$fmt"
        return 0
    fi
    main_ask_vtracer_settings "$fmt" || return 1
    main_plan_conversions "$fmt"
}

main_ask_pdf_settings() {
    local settings
    while :; do
        settings=$(ui_pdf_settings) || return 1
        pdf_parse_settings "$settings" && return 0
        ui_error "$PDF_ERROR"
    done
}

main_pdf_tools_ready() {
    tool_exists pdftoppm && tool_exists pdfinfo
}

main_ensure_pdf_tools() {
    local -a missing
    main_pdf_tools_ready && return 0
    mapfile -t missing < <(pkg_missing_for_input pdf)
    install_offer "$(msg "$S_INSTALL_FOR_INPUT" PDF)" "${missing[@]}" && main_pdf_tools_ready
}

main_report_unavailable_pdfs() {
    local path
    for path in "${PDFS[@]}"; do
        report_add "$path" "$(tool_missing_message pdftoppm "$S_PDF_TITLE")"
    done
}

main_plan_pdfs() {
    local path
    ((${#PDFS[@]} > 0)) || return 0
    if ! main_ensure_pdf_tools; then
        main_report_unavailable_pdfs
        return 0
    fi
    main_ask_pdf_settings || return 1
    log_line "pdf settings: $PDF_FORMAT ${PDF_DPI}dpi pages $PDF_FIRST-${PDF_LAST:-end}"
    for path in "${PDFS[@]}"; do
        job_add pdf "$path"
    done
}

main_skipped_text() {
    local path
    printf '%s\n' "$S_ERROR_SKIPPED"
    for path in "${SKIPPED[@]}"; do
        printf '\n%s' "$(file_name "$path")"
    done
}

main_show_results() {
    jobs_collect_failures
    if ! report_is_empty; then
        report_write "$JOB_DIR/report.txt"
        ui_report "$JOB_DIR/report.txt"
    fi
    ((${#SKIPPED[@]} == 0)) || ui_warning "$(main_skipped_text)"
}

main_init() {
    tool_path_init
    log_init
    log_debug_enabled && log_enable_debug
    log_trap_errors
    backends_init
    pkg_init
    log_environment
}

main_ensure_dialog() {
    dialog_init || install_dialog_tool
}

main() {
    main_init
    main_ensure_dialog || return 1
    main_classify "$@"
    jobs_init
    trap jobs_cleanup EXIT
    main_plan_images || return 0
    main_plan_pdfs || return 0
    backends_save_state
    jobs_run
    jobs_collect_logs
    main_show_results
}

worker_main() {
    tool_path_init
    JOB_DIR="${1%/*}"
    # shellcheck disable=SC2034
    JOB_LOG="$1.log"
    log_debug_enabled && log_enable_debug
    log_trap_errors
    backends_load_state || backends_init
    job_worker "$1"
}
