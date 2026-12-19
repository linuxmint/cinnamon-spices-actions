# shellcheck shell=bash

JOB_DIR=""
JOB_COUNT=0
JOB_FIELDS=()

jobs_init() {
    JOB_DIR=$(mktemp -d "${TMPDIR:-/tmp}/convert-image-format.XXXXXX")
}

jobs_cleanup() {
    [[ -n $JOB_DIR ]] && rm -rf -- "$JOB_DIR"
    return 0
}

job_path() {
    printf '%s/%05d.job' "$JOB_DIR" "$1"
}

job_add() {
    JOB_COUNT=$((JOB_COUNT + 1))
    printf '%s\0' "$@" > "$(job_path "$JOB_COUNT")"
    log_line "job $JOB_COUNT: $*"
}

job_read() {
    mapfile -d '' -t JOB_FIELDS < "$1"
}

job_subject() {
    case ${JOB_FIELDS[0]} in
        merge) file_name "${JOB_FIELDS[2]}" ;;
        *) file_name "${JOB_FIELDS[1]}" ;;
    esac
}

job_progress_label() {
    case $1 in
        pdf) msg "$S_PROGRESS_EXTRACTING_PDF" "$2" ;;
        *) msg "$S_PROGRESS_CONVERTING" "$2" ;;
    esac
}

job_execute() {
    local kind="$1"
    shift
    case $kind in
        image) convert_file "$@" ;;
        pdf) pdf_to_images "$@" ;;
        merge) merge_into "$@" ;;
        *) convert_fail "unknown job kind: $kind" ;;
    esac
}

job_record_result() {
    local path="$1" status="$2"
    ((status == 0)) && return 0
    printf '%s' "${CONVERT_ERROR:-exit status $status}" > "$path.error"
}

job_worker() {
    local path="$1" status=0
    # shellcheck disable=SC2034
    JOB_LOG="$path.log"
    job_read "$path"
    log_line "start: ${JOB_FIELDS[*]}"
    job_execute "${JOB_FIELDS[@]}" || status=$?
    job_record_result "$path" "$status"
    printf '%s\t%s\n' "${JOB_FIELDS[0]}" "$(job_subject)"
}

jobs_parallelism() {
    local wanted
    wanted="${CONVERT_IMAGE_FORMAT_JOBS:-$(nproc 2> /dev/null || printf 1)}"
    ((wanted > JOB_COUNT)) && wanted=$JOB_COUNT
    ((wanted < 1)) && wanted=1
    printf '%s' "$wanted"
}

jobs_spawn() {
    printf '%s\0' "$JOB_DIR"/*.job |
        xargs -0 -n 1 -P "$(jobs_parallelism)" "$BASH" "$CIF_ENTRY" --run-job
}

jobs_progress() {
    local total="$1" done=0 kind subject
    while IFS=$'\t' read -r kind subject; do
        done=$((done + 1))
        printf '# %s\n%s\n' "$(job_progress_label "$kind" "$subject")" $((done * 100 / total))
    done
}

jobs_run() {
    ((JOB_COUNT > 0)) || return 0
    export CIF_VT_SETTINGS PDF_FORMAT PDF_DPI PDF_FIRST PDF_LAST
    jobs_spawn | jobs_progress "$JOB_COUNT" | ui_progress
}

jobs_collect_logs() {
    local path
    for path in "$JOB_DIR"/*.job; do
        [[ -e $path ]] && log_append_file "$path.log"
    done
    return 0
}

jobs_collect_failures() {
    local path
    for path in "$JOB_DIR"/*.job; do
        [[ -f $path.error ]] || continue
        job_read "$path"
        report_add "$(job_subject)" "$(< "$path.error")"
    done
    return 0
}
