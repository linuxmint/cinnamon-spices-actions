#!/usr/bin/env python3
import os
import subprocess
import sys
import threading
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GObject, GLib

REVEAL_SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reveal-file.sh")

def parse_size(size_str):
    size_str = size_str.strip().upper()
    units = {
        "B": 1,
        "K": 1024, "KB": 1024,
        "M": 1024**2, "MB": 1024**2,
        "G": 1024**3, "GB": 1024**3,
        "T": 1024**4, "TB": 1024**4,
    }
    for unit, mult in sorted(units.items(), key=lambda x: -len(x[0])):
        if size_str.endswith(unit):
            return int(float(size_str[:-len(unit)]) * mult)
    return int(float(size_str))

def human_size(num):
    for unit in ["B", "KB", "MB", "GB", "TB"]:
        if num < 1024:
            return f"{num:.1f} {unit}"
        num /= 1024
    return f"{num:.1f} PB"

def show_message(msg_type, title, text):
    dlg = Gtk.MessageDialog(
        flags=0,
        message_type=msg_type,
        buttons=Gtk.ButtonsType.OK,
        text=title,
    )
    dlg.format_secondary_text(text)
    dlg.run()
    dlg.destroy()

def prompt_size():
    dlg = Gtk.Dialog(title="Find Large Files", flags=0)
    dlg.add_buttons(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL, Gtk.STOCK_OK, Gtk.ResponseType.OK)
    dlg.set_default_response(Gtk.ResponseType.OK)
    dlg.set_default_size(360, 120)

    box = dlg.get_content_area()
    box.set_spacing(8)
    box.set_border_width(12)

    label = Gtk.Label(label="Minimum file size (e.g., 100M, 1G, 500K):")
    label.set_xalign(0)
    entry = Gtk.Entry()
    entry.set_text("100M")
    entry.set_activates_default(True)

    box.add(label)
    box.add(entry)
    dlg.show_all()

    response = dlg.run()
    val = entry.get_text()
    dlg.destroy()
    return val if response == Gtk.ResponseType.OK else None

class ScanDialog(Gtk.Dialog):
    def __init__(self, target_dir, min_bytes):
        super().__init__(title="Searching for Large Files...", flags=0)
        self.set_default_size(460, 140)
        self.add_button(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL)

        self.target_dir = target_dir
        self.min_bytes = min_bytes
        self.results = []
        self.cancelled = False
        self.current_dir = target_dir
        self.scanned_count = 0

        box = self.get_content_area()
        box.set_spacing(8)
        box.set_border_width(12)

        self.status_label = Gtk.Label(label="Scanning folders...")
        self.status_label.set_xalign(0)
        self.status_label.set_ellipsize(2)
        box.add(self.status_label)

        self.progress = Gtk.ProgressBar()
        self.progress.set_show_text(True)
        self.progress.set_text("0 files checked | 0 matches")
        box.add(self.progress)

        self.connect("response", self.on_response)
        self.show_all()

        self.pulse_id = GLib.timeout_add(80, self.on_pulse)
        threading.Thread(target=self.worker, daemon=True).start()

    def on_response(self, dialog, response_id):
        if response_id == Gtk.ResponseType.CANCEL:
            self.cancelled = True

    def on_pulse(self):
        if self.cancelled:
            return False
        self.progress.pulse()
        self.status_label.set_text(f"Scanning: {self.current_dir}")
        self.progress.set_text(f"{self.scanned_count:,} files checked | {len(self.results)} matches")
        return True

    def worker(self):
        for dirpath, _, filenames in os.walk(self.target_dir):
            if self.cancelled:
                break
            self.current_dir = dirpath
            for f in filenames:
                if self.cancelled:
                    break
                self.scanned_count += 1
                full_path = os.path.join(dirpath, f)
                try:
                    if not os.path.islink(full_path):
                        sz = os.path.getsize(full_path)
                        if sz >= self.min_bytes:
                            self.results.append((sz, full_path))
                except OSError:
                    pass
        GLib.idle_add(self.finish_scan)

    def finish_scan(self):
        GLib.source_remove(self.pulse_id)
        self.response(Gtk.ResponseType.OK if not self.cancelled else Gtk.ResponseType.CANCEL)

class ResultsWindow(Gtk.Window):
    def __init__(self, size_input, results):
        super().__init__(title=f"Files larger than {size_input} ({len(results)} found)")
        self.set_default_size(900, 500)
        self.connect("destroy", Gtk.main_quit)
        self.connect("key-press-event", self.on_key_press)

        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        vbox.set_border_width(10)
        self.add(vbox)

        self.store = Gtk.ListStore(str, str, GObject.TYPE_INT64)
        for sz, path in results:
            self.store.append([human_size(sz), path, sz])

        self.tree = Gtk.TreeView(model=self.store)
        self.tree.get_selection().set_mode(Gtk.SelectionMode.MULTIPLE)
        self.tree.connect("row-activated", self.on_row_activated)

        renderer_size = Gtk.CellRendererText()
        renderer_size.set_property("xalign", 1.0)
        col_size = Gtk.TreeViewColumn("Size", renderer_size, text=0)
        col_size.set_min_width(100)
        self.tree.append_column(col_size)

        renderer_path = Gtk.CellRendererText()
        col_path = Gtk.TreeViewColumn("File Path", renderer_path, text=1)
        col_path.set_expand(True)
        self.tree.append_column(col_path)

        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.AUTOMATIC, Gtk.PolicyType.AUTOMATIC)
        scroll.add(self.tree)
        vbox.pack_start(scroll, True, True, 0)

        btn_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        vbox.pack_start(btn_box, False, False, 0)

        btn_open = Gtk.Button(label="Open Folder (Enter)")
        btn_open.connect("clicked", lambda w: self.open_selected())
        btn_box.pack_start(btn_open, False, False, 0)

        btn_del = Gtk.Button(label="Delete Permanently (Del)")
        btn_del.connect("clicked", lambda w: self.delete_selected())
        btn_box.pack_start(btn_del, False, False, 0)

        btn_close = Gtk.Button(label="Close (Esc)")
        btn_close.connect("clicked", lambda w: self.destroy())
        btn_box.pack_end(btn_close, False, False, 0)

    def on_row_activated(self, tree, path, column):
        self.open_selected()

    def open_selected(self):
        model, paths = self.tree.get_selection().get_selected_rows()
        if paths:
            filepath = model[paths[0]][1]
            subprocess.Popen([REVEAL_SCRIPT, filepath])

    def delete_selected(self):
        model, paths = self.tree.get_selection().get_selected_rows()
        if not paths:
            return
        filepaths = [model[p][1] for p in paths]
        preview = "\n".join(filepaths[:10]) + ("\n..." if len(filepaths) > 10 else "")

        dlg = Gtk.MessageDialog(
            transient_for=self,
            flags=0,
            message_type=Gtk.MessageType.WARNING,
            buttons=Gtk.ButtonsType.YES_NO,
            text=f"Permanently delete {len(filepaths)} file(s)?",
        )
        dlg.format_secondary_text(f"This cannot be undone.\n\n{preview}")
        resp = dlg.run()
        dlg.destroy()

        if resp == Gtk.ResponseType.YES:
            for p in reversed(paths):
                itr = model.get_iter(p)
                fp = model[itr][1]
                try:
                    os.remove(fp)
                    model.remove(itr)
                except OSError as e:
                    show_message(Gtk.MessageType.ERROR, "Delete Failed", f"{fp}\n{e}")

    def on_key_press(self, widget, event):
        if event.keyval == Gdk.KEY_Delete:
            self.delete_selected()
            return True
        elif event.keyval == Gdk.KEY_Escape:
            self.destroy()
            return True
        return False

def main():
    target_dir = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] else os.getcwd()
    if os.path.isfile(target_dir):
        target_dir = os.path.dirname(target_dir)

    size_input = prompt_size()
    if not size_input:
        return

    try:
        min_bytes = parse_size(size_input)
    except ValueError:
        show_message(Gtk.MessageType.ERROR, "Invalid Size", f"Could not understand size: {size_input}")
        return

    scan = ScanDialog(target_dir, min_bytes)
    scan.run()
    results = scan.results
    cancelled = scan.cancelled
    scan.destroy()

    if cancelled:
        return

    results.sort(reverse=True, key=lambda x: x[0])

    if not results:
        show_message(Gtk.MessageType.INFO, "Find Large Files", f"No files larger than {size_input} found in:\n{target_dir}")
        return

    win = ResultsWindow(size_input, results)
    win.show_all()
    Gtk.main()

if __name__ == "__main__":
    main()
