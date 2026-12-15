PDF COMPRESSOR
==============

Compresses the images in the selected PDF files.

DESCRIPTION
-----------

This action compresses the images in the selected PDF files and saves it with suffix ".compressed". This is useful for PDF files with large embedded images, e.g. to send them via email.

It is intentionally kept simple for quick usage.

DEPENDENCIES
------------

The following programs must be installed and available:

* `python3`, `python3-urllib3`, `ghostscript` for PDF processing
* `xenity`, `zenity`, or `yad` for progress dialog
