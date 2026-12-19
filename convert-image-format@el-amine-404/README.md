# Convert Image Format

Convert images to other formats, merge images into a PDF or GIF, and turn PDF pages into images, from the Nemo right-click menu.

![Right-click menu and format list](./screenshots/hero.jpg)

## Usage

1. Select one or more images or PDF files in Nemo.
2. Right-click and choose **Convert image(s) to another format**.
3. Pick the target format (images) or the page settings (PDF).

Results are written next to the original files. Existing files are never overwritten: `photo.png` becomes `photo_1.png` if needed.

| Selection | Result |
| :--- | :--- |
| Images, any target format | One converted file per image |
| Several images, target `pdf` | One merged PDF, or one PDF per image |
| Several images, target `gif` | One animated GIF, or one GIF per image |
| Animated GIF, non-animated target | One file per frame: `name_frame_00000.png`, ... |
| PDF | A folder `name_images/` with `pg_1.png`, `pg_2.png`, ... |

## Supported formats

`imagemagick` is enough for most formats. The others need the package in the **Extra package** column. You do not need to install it in advance: the action offers to install it when you choose the format.

`libvips-tools` is optional. When installed, conversions are faster.

### Image conversion

| Format | Description | Extra package |
| :--- | :--- | :--- |
| `apng` | Animated Portable Network Graphics | `ffmpeg` |
| `avif` | AV1 Image File Format | `libavif-bin` |
| `bmp` | Bitmap | |
| `gif` | Graphics Interchange Format | |
| `heic`, `heif` | High Efficiency Image Coding / Format | `libheif-examples`, `libheif-plugin-x265` |
| `ico`, `cur` | Microsoft Icon | |
| `jpg`, `jpeg`, `pjpeg`, `pjp`, `jpe`, `jfi`, `jfif`, `jif` | JPEG | |
| `jp2`, `j2k` | JPEG 2000 | |
| `jxl` | JPEG XL | `libjxl-tools`, also to open `.jxl` files |
| `pdf` | Portable Document Format | \*\* |
| `png` | Portable Network Graphics | |
| `svg`, `svgz` | Scalable Vector Graphics, plain or compressed | `potrace` \* |
| `tiff`, `tif` | Tagged Image File Format | |
| `webp` | WebP | |

\* `potrace` traces the image in black and white. When `vtracer` is installed, it is used instead: it traces in color and shows its tracing options. To open `.svg` files, `librsvg2-bin` gives more accurate results.

\*\* Optional: with `img2pdf` installed, images are put into the PDF without quality loss.

### PDF to images

| Format | Description | Extra package |
| :--- | :--- | :--- |
| `png`, `jpg`, `tiff` | One image per page | `poppler-utils` |

Settings: image format, resolution in DPI (default 300), first and last page. Empty fields use the defaults.

![PDF settings](./screenshots/pdf-settings.png)

## Installing packages

When a format or a selected file needs a missing package, the action asks to install it, then continues the conversion. Your password is required.

![Install prompt](./screenshots/install.png)

To install everything at once:

```sh
sudo apt install xenity imagemagick ffmpeg libavif-bin libheif-examples libheif-plugin-x265 libjxl-tools potrace poppler-utils libvips-tools img2pdf librsvg2-bin
```

Good to know:

- Windows are shown with `xenity`, or with `zenity` when `xenity` is missing. If neither is installed, a notification offers to install `xenity`.
- On distributions without `apt`, the action names the missing programs. Install them with your package manager.
- Programs installed another way are found too: in `PATH`, `~/.local/bin`, `~/bin`, `~/.cargo/bin` and `/usr/local/bin`.
- ImageMagick 7 (`magick`) is used when present, otherwise ImageMagick 6 (`convert`).

## Troubleshooting

| Problem | Solution |
| :--- | :--- |
| A conversion failed | The error dialog names the file and the reason. Details are in the log |
| A format says "Not available" | Its packages are installed, but no tool can write it. Report an issue with the log |
| Something else went wrong | Run again with debug output, then report an issue with the log |

Log file (replaced on every run):

```text
~/.local/state/convert-image-format/last.log
```

Debug output, from a terminal:

```sh
CONVERT_IMAGE_FORMAT_DEBUG=1 ~/.local/share/nemo/actions/convert-image-format@el-amine-404/convert-image-format.sh image.png
```

| Variable | Default | Effect |
| :--- | :--- | :--- |
| `CONVERT_IMAGE_FORMAT_DEBUG` | `0` | `1` writes a full trace to the log |
| `CONVERT_IMAGE_FORMAT_JOBS` | CPU count | Number of files converted in parallel |
| `CONVERT_IMAGE_FORMAT_TIMEOUT` | `300` | Seconds before a single tool call is stopped |

## Contributing

Contributions are welcome. To report a bug or suggest a feature, open an issue on the [cinnamon-spices-actions repository](https://github.com/linuxmint/cinnamon-spices-actions/issues) and attach the log. Pull requests go to the same repository.

### Code layout

The code is in `files/convert-image-format@el-amine-404/`. Each file has one job:

| File | Job |
| :--- | :--- |
| `convert-image-format.sh` | Entry point, loads the modules |
| `lib/main.sh` | One run: sort the selected files, ask the user, plan the jobs, show the result |
| `lib/formats.sh` | Target formats, and which backends write or read each one, best first |
| `lib/backends/*.sh` | One file per external tool |
| `lib/backends.sh` | Picks the first available backend |
| `lib/convert.sh`, `lib/merge.sh`, `lib/pdf.sh` | Image conversion, merging, PDF pages |
| `lib/jobs.sh` | Runs the conversions in parallel |
| `lib/packages.sh` | The apt package behind each tool and format |
| `lib/install.sh` | Offers and runs package installs |
| `lib/ui.sh` | Every window the user sees |
| `lib/dialog.sh` | Picks `xenity` or `zenity` |
| `lib/notify.sh` | Desktop notifications |
| `lib/strings.sh` | Every translatable text |
| `lib/log.sh`, `lib/report.sh` | Log file and error report |
| `lib/tools.sh`, `lib/files.sh`, `lib/text.sh` | Helpers for tools, paths and text |

### Adding a tool

1. Create `lib/backends/<name>.sh` with `<name>_available`, `<name>_reads`, `<name>_writes` and `<name>_convert`. Add `<name>_init` if it needs a check at startup. `lib/backends/avifenc.sh` is a short example.
2. Add `<name>` to `BACKENDS` in `lib/backends.sh`, and source the file in `convert-image-format.sh`.
3. Add `<name>` to `fmt_writers` or `fmt_decoders` in `lib/formats.sh`, in order of preference.
4. Add its package to `PKG_KNOWN` and `pkg_tools` in `lib/packages.sh`.

### Checks before a pull request

User-facing text goes in `lib/strings.sh` as `$"..."`. From the repository root:

```sh
./cinnamon-spices-makepot convert-image-format@el-amine-404
shellcheck -x convert-image-format@el-amine-404/files/convert-image-format@el-amine-404/convert-image-format.sh
./validate-spice convert-image-format@el-amine-404
./test-spice convert-image-format@el-amine-404
```
