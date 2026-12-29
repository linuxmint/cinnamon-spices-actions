#!/usr/bin/python3
"""Turn an image into a wallpaper for the main screen.

The undistorted image is centered, with a drop shadow, on top of a strongly
blurred copy of itself that fills the screen.
"""
import gettext
import io
import locale
import os
import re
import subprocess
import sys
from datetime import datetime
from pathlib import Path

UUID = "pretty-wallpaper@count1k"
try:
    locale.setlocale(locale.LC_ALL, "")
except locale.Error:
    pass
gettext.bindtextdomain(UUID, os.path.expanduser("~/.local/share/locale"))
gettext.textdomain(UUID)
_ = gettext.gettext


def notify_error(message):
    title = _("Could not create the wallpaper")
    print(f"{title}: {message}", file=sys.stderr)
    subprocess.run(["notify-send", "-i", "dialog-error", "--", title, message], check=False)


try:
    import numpy as np
    from PIL import Image, ImageCms, ImageFilter, ImageOps
except ImportError:
    notify_error(_("Please install these packages:") + " python3-pil python3-numpy")
    sys.exit(1)

BLUR = 200 / 2560          # sigma of the background blur, relative to the screen width
SHADOW_BLUR = 28 / 2560    # sigma of the shadow, relative to the screen width
SHADOW_OPACITY = 0.75
BLUR_WORK_WIDTH = 320      # the blur is computed on a small copy, which is much faster


def primary_screen_size():
    out = subprocess.run(["xrandr", "--query"], capture_output=True, text=True, check=True).stdout
    geometry = r"(\d+)x(\d+)\+\d+\+\d+"
    match = (re.search(rf"^\S+ connected primary {geometry}", out, re.M)
             or re.search(rf"^\S+ connected {geometry}", out, re.M))
    if not match:
        raise RuntimeError("xrandr: no active screen found")
    return int(match[1]), int(match[2])


def set_wallpaper(path):
    schema = "org.cinnamon.desktop.background"

    def gset(*args):
        subprocess.run(["gsettings", "set", *args], check=True)

    # A running slideshow would replace the new wallpaper.
    gset(f"{schema}.slideshow", "slideshow-enabled", "false")
    gset(schema, "picture-options", "zoom")
    gset(schema, "picture-uri", path.as_uri())


def load_image(path):
    """Load the image upright, in sRGB, as RGBA."""
    try:
        # Transpose before loading: Pillow 9.0 fails on TIFF otherwise.
        img = ImageOps.exif_transpose(Image.open(path))
        img.load()
    except Image.UnidentifiedImageError:
        img = load_with_gdkpixbuf(path)  # HEIC, SVG etc.

    if img.mode.startswith("I"):  # 16 bit grayscale
        img = Image.fromarray((np.asarray(img).astype(np.uint32) >> 8).clip(0, 255).astype(np.uint8))

    icc = img.info.get("icc_profile")
    if icc and img.mode in ("RGB", "RGBA", "CMYK"):
        try:
            img = ImageCms.profileToProfile(
                img, ImageCms.ImageCmsProfile(io.BytesIO(icc)), ImageCms.createProfile("sRGB"),
                outputMode="RGBA" if img.mode == "RGBA" else "RGB")
        except (ImageCms.PyCMSError, OSError):
            pass  # broken profile: keep the colors as they are
    return img.convert("RGBA")


def load_with_gdkpixbuf(path):
    import gi
    gi.require_version("GdkPixbuf", "2.0")
    from gi.repository import GdkPixbuf
    pixbuf = GdkPixbuf.Pixbuf.new_from_file(str(path)).apply_embedded_orientation()
    mode = "RGBA" if pixbuf.get_has_alpha() else "RGB"
    return Image.frombytes(mode, (pixbuf.get_width(), pixbuf.get_height()),
                           pixbuf.get_pixels(), "raw", mode, pixbuf.get_rowstride())


def gaussian_blur(arr, sigma):
    """Gaussian blur in floating point; edges are extended so they do not darken."""
    radius = int(3 * sigma + 0.5)
    x = np.arange(-radius, radius + 1)
    kernel = np.exp(-x**2 / (2 * sigma**2))
    kernel /= kernel.sum()
    for axis in (0, 1):
        pad = [(0, 0)] * arr.ndim
        pad[axis] = (radius, radius)
        arr = np.apply_along_axis(np.convolve, axis, np.pad(arr, pad, mode="edge"), kernel, "valid")
    return arr


def blurred_background(img, size):
    """Return the blurred image, covering `size`, as a float array."""
    width, height = size
    # Transparent areas get the average color of the image.
    pixels = np.asarray(img.resize((64, 64), Image.BOX), dtype=float)
    alpha = pixels[..., 3:]
    mean = (pixels[..., :3] * alpha).sum((0, 1)) / max(alpha.sum(), 1)
    flat = Image.new("RGBA", img.size, tuple(int(c) for c in mean) + (255,))
    flat.alpha_composite(img)

    work = (BLUR_WORK_WIDTH, max(1, round(BLUR_WORK_WIDTH * height / width)))
    small = ImageOps.fit(flat.convert("RGB"), work, Image.LANCZOS)
    blurred = gaussian_blur(np.asarray(small, dtype=float), BLUR * work[0])
    return np.stack([
        np.asarray(Image.fromarray(blurred[..., c].astype(np.float32)).resize(size, Image.BICUBIC))
        for c in range(3)], axis=-1)


def compose(img, size):
    width, height = size
    canvas = blurred_background(img, size)

    # Fit to the screen, but never enlarge.
    scale = min(width / img.width, height / img.height, 1)
    if scale < 1:
        img = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))),
                         Image.LANCZOS)
    left, top = (width - img.width) // 2, (height - img.height) // 2

    layer = Image.new("RGBA", size)
    layer.paste(img, (left, top))
    shadow = layer.getchannel("A").filter(ImageFilter.GaussianBlur(SHADOW_BLUR * width))
    canvas *= 1 - SHADOW_OPACITY * np.asarray(shadow, dtype=np.float32)[..., None] / 255
    # Slight noise prevents visible banding in the smooth gradients.
    canvas += np.random.default_rng(0).uniform(-0.5, 0.5, canvas.shape)

    result = Image.fromarray(canvas.round().clip(0, 255).astype(np.uint8)).convert("RGBA")
    result.alpha_composite(layer)
    return result.convert("RGB")


def wallpaper_dir():
    try:
        out = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip()
    except FileNotFoundError:
        out = ""
    pictures = Path(out or Path.home())
    if pictures == Path.home():  # no pictures folder configured
        pictures = Path.home() / "Pictures"
    if pictures.is_dir():
        # Use an existing folder, whatever its case; "Wallpaper" is preferred.
        found = [p for p in pictures.iterdir()
                 if p.name.lower() in ("wallpaper", "wallpapers") and p.is_dir()]
        if found:
            return min(found, key=lambda p: (p.name != "Wallpaper", p.name))
    return pictures / "Wallpaper"


def create_target(folder, stem):
    """Create a new, empty file without ever overwriting an existing one."""
    stem = os.fsencode(stem)[:100].decode("utf-8", "ignore")  # file names are limited to 255 bytes
    name = f"pretty_{stem}-{datetime.now():%Y%m%d-%H%M%S}"
    target, number = folder / f"{name}.png", 2
    while True:
        try:
            target.touch(exist_ok=False)
            return target
        except FileExistsError:
            target, number = folder / f"{name}-{number}.png", number + 1


def main():
    source = Path(sys.argv[1])
    result = compose(load_image(source), primary_screen_size())
    folder = wallpaper_dir()
    folder.mkdir(parents=True, exist_ok=True)
    target = create_target(folder, source.stem)
    try:
        result.save(target)
        set_wallpaper(target.resolve())
    except Exception:
        target.unlink(missing_ok=True)  # do not leave an unused file behind
        raise


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        notify_error(str(error) or type(error).__name__)
        sys.exit(1)
