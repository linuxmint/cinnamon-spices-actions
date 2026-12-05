#!/bin/bash
# shellcheck source-path=SCRIPTDIR

export TEXTDOMAIN="convert-image-format@el-amine-404"
export TEXTDOMAINDIR="${HOME}/.local/share/locale"

CIF_ENTRY=$(readlink -f -- "${BASH_SOURCE[0]}")
CIF_ROOT="${CIF_ENTRY%/*}"
export CIF_ENTRY CIF_ROOT

source "$CIF_ROOT/lib/text.sh"
source "$CIF_ROOT/lib/strings.sh"
source "$CIF_ROOT/lib/log.sh"
source "$CIF_ROOT/lib/tools.sh"
source "$CIF_ROOT/lib/packages.sh"
source "$CIF_ROOT/lib/files.sh"
source "$CIF_ROOT/lib/formats.sh"
source "$CIF_ROOT/lib/backends.sh"
source "$CIF_ROOT/lib/backends/magick.sh"
source "$CIF_ROOT/lib/backends/vips.sh"
source "$CIF_ROOT/lib/backends/avifenc.sh"
source "$CIF_ROOT/lib/backends/heifenc.sh"
source "$CIF_ROOT/lib/backends/jxl.sh"
source "$CIF_ROOT/lib/backends/ffmpeg.sh"
source "$CIF_ROOT/lib/backends/rsvg.sh"
source "$CIF_ROOT/lib/backends/img2pdf.sh"
source "$CIF_ROOT/lib/backends/vtracer.sh"
source "$CIF_ROOT/lib/backends/potrace.sh"
source "$CIF_ROOT/lib/convert.sh"
source "$CIF_ROOT/lib/merge.sh"
source "$CIF_ROOT/lib/pdf.sh"
source "$CIF_ROOT/lib/jobs.sh"
source "$CIF_ROOT/lib/report.sh"
source "$CIF_ROOT/lib/dialog.sh"
source "$CIF_ROOT/lib/notify.sh"
source "$CIF_ROOT/lib/install.sh"
source "$CIF_ROOT/lib/ui.sh"
source "$CIF_ROOT/lib/main.sh"

if [[ ${1:-} == --run-job ]]; then
    worker_main "$2"
else
    main "$@"
fi
