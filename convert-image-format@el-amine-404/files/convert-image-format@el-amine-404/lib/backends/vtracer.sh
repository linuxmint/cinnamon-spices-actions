# shellcheck shell=bash

VTRACER_FLAGS=(
    --colormode --color_precision --preset --hierarchical --filter_speckle
    --gradient_step --mode --corner_threshold --segment_length --splice_threshold
)

vtracer_available() {
    tool_exists vtracer
}

vtracer_reads() {
    case $1 in
        png | jpeg | gif | bmp | tiff | webp) return 0 ;;
        *) return 1 ;;
    esac
}

vtracer_writes() {
    [[ $1 == svg ]]
}

vtracer_options() {
    local -a values
    local index value
    IFS='|' read -r -a values <<< "${CIF_VT_SETTINGS:-}"
    for index in "${!VTRACER_FLAGS[@]}"; do
        value=$(trim "${values[index]:-}")
        [[ -n $value ]] && printf '%s\n%s\n' "${VTRACER_FLAGS[index]}" "$value"
    done
    return 0
}

vtracer_convert() {
    local -a options
    mapfile -t options < <(vtracer_options)
    run_tool vtracer --input "$1" --output "$2" "${options[@]}"
}
