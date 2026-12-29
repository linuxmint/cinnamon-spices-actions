PRETTY WALLPAPER
================

Turns any image into a wallpaper that fits your main screen, without cropping or distorting it.

DESCRIPTION
-----------

Right-click an image in Nemo and choose "Set as pretty wallpaper". The action then:

* scales the image down to fit the main screen (small images keep their original size)
* fills the rest of the screen with a strongly blurred copy of the image
* adds a drop shadow around the image
* saves the result as a new PNG in the folder `Wallpaper` or `Wallpapers` inside your pictures folder
* sets it as the Cinnamon wallpaper

The original image is never changed. The new files are named `pretty_<name>-<timestamp>.png`, so they are listed together and do not overwrite each other.

An existing `Wallpaper` or `Wallpapers` folder is used no matter how it is capitalized. If there is none, `Wallpaper` is created.

If the Cinnamon background slideshow is running, it is turned off. Otherwise it would replace the new wallpaper.

Images with more than about 179 megapixels are not supported.

DEPENDENCIES
------------

The following packages must be installed:

* `python3-pil` and `python3-numpy` for image processing
* `python3-gi` for formats such as SVG and HEIC, together with `librsvg2-common` (SVG) and `heif-gdk-pixbuf` (HEIC)
* `x11-xserver-utils` for `xrandr`, to get the size of the main screen
* `xdg-user-dirs` to find the pictures folder
* `libnotify-bin` to show error messages
