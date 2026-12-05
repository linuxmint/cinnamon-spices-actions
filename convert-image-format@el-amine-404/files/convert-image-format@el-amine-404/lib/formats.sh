# shellcheck shell=bash

# shellcheck disable=SC2034
FMT_TARGETS=(
    apng avif bmp cur gif heic heif ico j2k jfi jfif jif jp2 jpe jpeg jpg
    jxl pjp pjpeg pdf png svg svgz tif tiff webp
)

fmt_description() {
    case $1 in
        apng) printf 'Animated Portable Network Graphics' ;;
        avif) printf 'AV1 Image File Format' ;;
        bmp) printf 'Bitmap' ;;
        cur | ico) printf 'Microsoft Icon' ;;
        gif) printf 'Graphics Interchange Format' ;;
        heic) printf 'High Efficiency Image Coding' ;;
        heif) printf 'High Efficiency Image Format' ;;
        j2k) printf 'JPEG 2000 Code Stream' ;;
        jp2) printf 'JPEG 2000 Image' ;;
        jxl) printf 'JPEG XL Image Coding System' ;;
        pdf) printf 'Portable Document Format' ;;
        png) printf 'Portable Network Graphics' ;;
        svg) printf 'plaintext Scalable Vector Graphics' ;;
        svgz) printf 'compressed Scalable Vector Graphics' ;;
        tif | tiff) printf 'Tagged Image File Format' ;;
        webp) printf 'Web Picture format' ;;
        *) printf 'JPEG (Joint Photographic Experts Group)' ;;
    esac
}

fmt_family() {
    case $1 in
        jpg | jpeg | jpe | jfi | jfif | jif | pjp | pjpeg) printf 'jpeg' ;;
        tif | tiff) printf 'tiff' ;;
        heic | heif) printf 'heic' ;;
        *) printf '%s' "$1" ;;
    esac
}

fmt_temp_ext() {
    case $(fmt_family "$1") in
        jpeg) printf 'jpg' ;;
        *) fmt_family "$1" ;;
    esac
}

fmt_coder() {
    case $1 in
        heif) printf 'HEIF' ;;
        *) fmt_family "$1" | tr '[:lower:]' '[:upper:]' ;;
    esac
}

fmt_mime_pattern() {
    case $(fmt_family "$1") in
        apng) printf 'image/(png|apng)' ;;
        bmp) printf 'image/(bmp|x-ms-bmp)' ;;
        ico | cur) printf 'image/(vnd\.microsoft\.icon|x-icon|x-win-bitmap)' ;;
        heic) printf 'image/hei[cf](-sequence)?' ;;
        j2k) printf 'image/(x-jp2-codestream|j2k|jp2)' ;;
        pdf) printf 'application/pdf' ;;
        *) printf 'image/%s' "$(fmt_family "$1")" ;;
    esac
}

fmt_of_mime() {
    case $1 in
        image/png | image/apng) printf 'png' ;;
        image/jpeg) printf 'jpeg' ;;
        image/gif) printf 'gif' ;;
        image/webp) printf 'webp' ;;
        image/tiff) printf 'tiff' ;;
        image/bmp | image/x-ms-bmp) printf 'bmp' ;;
        image/jxl) printf 'jxl' ;;
        image/avif) printf 'avif' ;;
        image/heic* | image/heif*) printf 'heic' ;;
        image/svg+xml) printf 'svg' ;;
        image/vnd.adobe.photoshop) printf 'psd' ;;
        image/vnd.microsoft.icon | image/x-icon) printf 'ico' ;;
        image/jp2) printf 'jp2' ;;
        image/x-jp2-codestream) printf 'j2k' ;;
        *) printf 'other' ;;
    esac
}

fmt_is_animated() {
    case $1 in
        gif | apng | webp) return 0 ;;
        *) return 1 ;;
    esac
}

fmt_writers() {
    case $(fmt_family "$1") in
        avif) printf '%s\n' avifenc heifenc vips magick ;;
        heic) printf '%s\n' heifenc vips magick ;;
        jxl) printf '%s\n' cjxl vips magick ;;
        svg) printf '%s\n' vtracer potrace ;;
        apng) printf '%s\n' ffmpeg ;;
        pdf) printf '%s\n' rsvg img2pdf magick ;;
        ico | cur | bmp) printf '%s\n' magick ;;
        j2k | jp2) printf '%s\n' magick vips ;;
        *) printf '%s\n' vips magick ;;
    esac
}

fmt_decoders() {
    case $1 in
        jxl) printf '%s\n' djxl vips magick ;;
        svg) printf '%s\n' rsvg vips magick ;;
        *) printf '%s\n' vips magick ;;
    esac
}
