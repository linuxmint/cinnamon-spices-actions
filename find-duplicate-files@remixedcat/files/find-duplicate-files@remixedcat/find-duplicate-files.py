#!/usr/bin/env python3
import hashlib
import os
import subprocess
import sys
import threading
from collections import defaultdict
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, Gdk, GObject, GLib

REVEAL_SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "reveal-file.sh")

def parse_size(size_str):
    size_str = size_str.strip().upper()
    if not size_str or size_str == "0":
        return 0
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

def hash_file(path, partial=False):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        if partial:
            h.update(f.read(8192))
        else:
            for chunk in iter(lambda: f.read(65536), b""):
                h.update(chunk)
    return h.hexdigest()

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

def prompt_min_size():
    dlg = Gtk.Dialog(title="Find Duplicate Files", flags=0)
    dlg.add_buttons(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL, Gtk.STOCK_OK, Gtk.ResponseType.OK)
    dlg.set_default_response(Gtk.ResponseType.OK)
    dlg.set_default_size(380, 120)

    box = dlg.get_content_area()
    box.set_spacing(8)
    box.set_border_width(12)

    label = Gtk.Label(label="Minimum file size to check (e.g., 1M, 100K, or 0 for all):")
    label.set_xalign(0)
    entry = Gtk.Entry()
    entry.set_text("1M")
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
        super().__init__(title="Searching for Duplicate Files...", flags=0)
        self.set_default_size(480, 145)
        self.add_button(Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL)

        self.target_dir = target_dir
        self.min_bytes = min_bytes
        self.duplicate_groups = []
        self.cancelled = False
        self.status_text = "Indexing file sizes..."
        self.progress_text = "0 files scanned"

        box = self.get_content_area()
        box.set_spacing(8)
        box.set_border_width(12)

        self.status_label = Gtk.Label(label=self.status_text)
        self.status_label.set_xalign(0)
        self.status_label.set_ellipsize(2)
        box.add(self.status_label)

        self.progress = Gtk.ProgressBar()
        self.progress.set_show_text(True)
        self.progress.set_text(self.progress_text)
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
        self.status_label.set_text(self.status_text)
        self.progress.set_text(self.progress_text)
        return True

    def worker(self):
        by_size = defaultdict(list)
        scanned = 0
        for dirpath, _, filenames in os.walk(self.target_dir):
            if self.cancelled:
                break
            self.status_text = f"Scanning: {dirpath}"
            for f in filenames:
                if self.cancelled:
                    break
                scanned += 1
                self.progress_text = f"Pass 1/3: {scanned:,} files indexed"
                full_path = os.path.join(dirpath, f)
                try:
                    if not os.path.islink(full_path):
                        sz = os.path.getsize(full_path)
                        if sz >= self.min_bytes and sz > 0:
                            by_size[sz].append(full_path)
                except OSError:
                    pass

        candidates = {sz: paths for sz, paths in by_size.items() if len(paths) > 1}

        by_partial = defaultdict(list)
        checked = 0
        total_candidates = sum(len(p) for p in candidates.values())
        for sz, paths in candidates.items():
            if self.cancelled:
                break
            for p in paths:
                if self.cancelled:
                    break
                checked += 1
                self.status_text = f"Quick-hashing: {os.path.basename(p)}"
                self.progress_text = f"Pass 2/3: {checked:,} / {total_candidates:,} size matches"
                try:
                    ph = hash_file(p, partial=True)
                    by_partial[(sz, ph)].append(p)
                except OSError:
                    pass

        partial_matches = {k: paths for k, paths in by_partial.items() if len(paths) > 1}

        by_full = defaultdict(list)
        checked = 0
        total_partial = sum(len(p) for p in partial_matches.values())
        for (sz, _), paths in partial_matches.items():
            if self.cancelled:
                break
            for p in paths:
                if self.cancelled:
                    break
                checked += 1
                self.status_text = f"Verifying full hash: {os.path.basename(p)}"
                self.progress_text = f"Pass 3/3: {checked:,} / {total_partial:,} candidates"
                try:
                    fh = hash_file(p, partial=False)
                    by_full[(sz, fh)].append(p)
                except OSError:
                    pass

        groups = []
        for (sz, fh), paths in by_full.items():
            if len(paths) > 1:
                groups.append((sz, fh[:10], sorted(paths)))

        groups.sort(reverse=True, key=lambda x: x[0])
        self.duplicate_groups = groups
        GLib.idle_add(self.finish_scan)

    def finish_scan(self):
        GLib.source_remove(self.pulse_id)
        self.response(Gtk.ResponseType.OK if not self.cancelled else Gtk.ResponseType.CANCEL)

class DuplicatesWindow(Gtk.Window):
    def __init__(self, groups):
        total_dupes = sum(len(g[2]) - 1 for g in groups)
        wasted = sum(g[0] * (len(g[2]) - 1) for g in groups)
        super().__init__(title=f"Duplicate Files ({len(groups)} groups, {total_dupes} extra copies — {human_size(wasted)} reclaimable)")
        self.set_default_size(980, 540)
        self.connect("destroy", Gtk.main_quit)
        self.connect("key-press-event", self.on_key_press)

        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        vbox.set_border_width(10)
        self.add(vbox)

        self.store = Gtk.ListStore(str, str, str, GObject.TYPE_INT64)
        for idx, (sz, short_hash, paths) in enumerate(groups, start=1):
            grp_label = f"#{idx} ({len(paths)} copies)"
            for p in paths:
                self.store.append([grp_label, human_size(sz), p, sz])

        self.tree = Gtk.TreeView(model=self.store)
        self.tree.get_selection().set_mode(Gtk.SelectionMode.MULTIPLE)
        self.tree.connect("row-activated", self.on_row_activated)

        col_grp = Gtk.TreeViewColumn("Group", Gtk.CellRendererText(), text=0)
        col_grp.set_min_width(115)
        self.tree.append_column(col_grp)

        renderer_size = Gtk.CellRendererText()
        renderer_size.set_property("xalign", 1.0)
        col_size = Gtk.TreeViewColumn("Size", renderer_size, text=1)
        col_size.set_min_width(95)
        self.tree.append_column(col_size)

        col_path = Gtk.TreeViewColumn("File Path", Gtk.CellRendererText(), text=2)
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

        btn_auto = Gtk.Button(label="Select All Copies (Keep 1st)")
        btn_auto.connect("clicked", lambda w: self.select_extra_copies())
        btn_box.pack_start(btn_auto, False, False, 0)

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
            filepath = model[paths[0]][2]
            subprocess.Popen([REVEAL_SCRIPT, filepath])

    def select_extra_copies(self):
        selection = self.tree.get_selection()
        selection.unselect_all()
        seen_groups = set()
        for idx, row in enumerate(self.store):
            grp = row[0]
            if grp in seen_groups:
                selection.select_path(Gtk.TreePath(idx))
            else:
                seen_groups.add(grp)

    def delete_selected(self):
        model, paths = self.tree.get_selection().get_selected_rows()
        if not paths:
            return
        filepaths = [model[p][2] for p in paths]
        preview = "\n".join(filepaths[:10]) + ("\n..." if len(filepaths) > 10 else "")

        dlg = Gtk.MessageDialog(
            transient_for=self,
            flags=0,
            message_type=Gtk.MessageType.WARNING,
            buttons=Gtk.ButtonsType.YES_NO,
            text=f"Permanently delete {len(filepaths)} selected duplicate(s)?",
        )
        dlg.format_secondary_text(f"This cannot be undone.\n\n{preview}")
        resp = dlg.run()
        dlg.destroy()

        if resp == Gtk.ResponseType.YES:
            for p in reversed(paths):
                itr = model.get_iter(p)
                fp = model[itr][2]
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

    size_input = prompt_min_size()
    if size_input is None:
        return

    try:
        min_bytes = parse_size(size_input)
    except ValueError:
        show_message(Gtk.MessageType.ERROR, "Invalid Size", f"Cannot parse: {size_input}")
        return

    scan = ScanDialog(target_dir, min_bytes)
    scan.run()
    groups = scan.duplicate_groups
    cancelled = scan.cancelled
    scan.destroy()

    if cancelled:
        return

    if not groups:
        show_message(Gtk.MessageType.INFO, "Find Duplicate Files", f"No duplicate files found in:\n{target_dir}")
        return

    win = DuplicatesWindow(groups)
    win.show_all()
    Gtk.main()

if __name__ == "__main__":
    main()
