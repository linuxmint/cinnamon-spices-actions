### 0.0.1

* Initial release

### 0.1.0

* new features:

1. PDF to Image Conversion
    * Added a feature that allows converting PDFs into image formats such as PNG, JPG, and TIFF.
    * Users can specify additional parameters like resolution (DPI), the range of pages to convert, and the image format.
    * Default values will be applied if the user leaves fields empty.

### 0.2.0

* New Features:

1. Merge to PDF: Added the ability to combine multiple selected images into a single PDF document.
2. Animated GIF Creation: Added the ability to merge multiple images into a single animated GIF.
3. JPEG XL Support: Added support for converting images to and from the JPEG XL (.jxl) format.
4. Better SVG Tracing: Added VTracer to convert raster images into vector graphics
5. Overwrite Protection: The script now checks if a filename exists and automatically renames the output (e.g., file_1.png) to prevent accidental data loss.
6. Error Reporting: Added a detailed error log window that displays specific failure messages if a conversion is unsuccessful.

* Improvements:

1. Dependency Checking: The script now verifies that all required tools (e.g., zenity, img2pdf) are installed before running.
2. Code Refactoring: Major cleanup of the codebase, moving logic into modular functions and improving localization handling.
3. Skipped File Summary: Users are now notified with a list of specific files that were skipped due to unsupported formats.

### 0.2.1

* Bug Fixes:

1. Translations: The "Merge into single PDF" and "Keep separate PDFs" buttons can now be translated (#822, reported by @Sordon).
2. Translations: The "Preset" VTracer option, the progress messages and the missing dependency messages can now be translated.

### 0.3.0

* Bug Fixes:

1. AVIF, HEIC, HEIF, JFI, JFIF, JIF and PJP output are real files of that format. Before, ImageMagick 6 wrote PNG data under these names.
2. JPEG XL conversion works in both directions with libjxl 0.7.
3. SVG output no longer hangs: Inkscape is no longer used. vtracer falls back to potrace on failure.
4. Merging 16-bit PNGs with transparency into a PDF works.
5. ICO and CUR output works for images larger than 256 px.
6. Failed conversions no longer leave empty or partial files.
7. File names containing `&` or `<` are shown correctly in dialogs.
8. Uppercase `.PDF` files give `name_images`, not `name.PDF_images`.
9. Invalid PDF settings show a clear message and the form opens again.
10. Tools installed in `~/.local/bin`, `~/.cargo/bin` or `/usr/local/bin` are found, and ImageMagick 7 (`magick`) is supported.
11. The action is no longer hidden in Nemo when xenity, ImageMagick or poppler-utils is missing ([xenity#1](https://github.com/xapp-project/xenity/issues/1)).

* Improvements:

1. Files are converted in parallel, one per CPU core.
2. The format list shows every format and the package a format still needs. Choosing it offers to install the package with apt, and the conversion continues after the install. The same offer is made for JPEG XL files, PDF files and merging.
3. Windows use xenity, or zenity when xenity is not installed. If neither is installed, a notification offers to install xenity.
4. On systems without apt, messages name the missing programs instead of apt packages.
5. Optional backends: libvips, avifenc, heif-enc, cjxl/djxl, rsvg-convert, ffmpeg. Each backend is checked for what it can really encode, for example libvips without a HEVC encoder does not offer HEIC.
6. Every result is checked before it is saved. Errors name the file, the reason and the log file.
7. Log file in `~/.local/state/convert-image-format/last.log`, debug mode with `CONVERT_IMAGE_FORMAT_DEBUG=1`.
8. The code is split into small modules in `lib/`.
9. README rewritten, with screenshots and the package needed for each format.
