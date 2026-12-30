# Notes — a simple native note-taking app for Debian 13

A lightweight GTK 3 note-taking app packaged as a real `.deb`.
Display name: **Notes**. Command: `notes`. Version: **1.2**.

## Install

```sh
sh build.sh          # produces notes_1.2_all.deb
sudo apt install ./notes_1.2_all.deb
```

Launch **Notes** from the applications menu, or run `notes` in a terminal.
You can also pass a `.md` / `.txt` file on the command line to open it as a note.

## Storage

Each note is one portable plain-text Markdown file (`*.md`) in
`$XDG_DOCUMENTS_DIR/Notes` (default `~/Documents/Notes`). The first line,
`# Title`, is the note title; everything after the blank line is the body.
Notes are saved through a private temporary file. New files use a hard link
to avoid overwriting a newly occupied name. Existing files use atomic replacement.
Use a filesystem that supports hard links. New notes directories use mode 0700,
and saved files use 0600. Existing directory permissions are unchanged. You can open, copy, sync or back up the folder
with any text editor or cloud tool.

Renaming a note in the title entry renames its file on save (with collision
handling, e.g. `My Note (2).md`).

## Features

- **Sidebar**: all notes sorted by modification time, with title, short body
  preview, and friendly timestamp; live search across titles and bodies
  (`Ctrl+F` focuses search).
- **New note** (`Ctrl+N`), **Save now** (`Ctrl+S`), **Save As / Export...**
  (`Ctrl+Shift+S`) to any `.md` or `.txt` path.
- **Import** (`Ctrl+O`) one or more `.txt` / `.md` / `.markdown` files; the first
  line becomes the title if there is no `#` heading.
- **Formatting toolbar**: bold, italic, heading, bullet list, inline code
  (Markdown syntax around the selection or cursor), plus a monospace toggle.
- **Word and character count**, saved/unsaved status, and the notes folder path
  in the status bar.
- **Debounced autosave** (900 ms after typing) plus **save on close** and save
  when switching notes.
- **Rename** (edit the title entry), **Duplicate**, and **Move to Bin** (`Delete`)
  using the system Trash via GIO/GVfs.
- **Live folder monitoring** with `Gio.FileMonitor`: notes created, edited or
  removed outside the app appear or refresh automatically; external edits to
  the open note are reloaded when you have no unsaved changes.
- **Dark/light theme sync** via the freedesktop Settings portal
  (`org.freedesktop.appearance color-scheme`) with live `SettingChanged`
  updates and `org.gnome.desktop.interface` GSettings fallback.
- **Icon**: blue rounded-square note/notepad with folded corner and pencil,
  matching the visual family of Files; ships SVG + 32/48/64/128/256 PNG sizes
  in `hicolor`.

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl+N` | New note |
| `Ctrl+S` | Save now |
| `Ctrl+Shift+S` | Save As / Export |
| `Ctrl+O` | Import files |
| `Ctrl+F` | Focus search |
| `Delete` | Move current note to Bin |

## Dependencies (Debian 13 / trixie)

`python3`, `python3-gi`, `gir1.2-gtk-3.0`, `adwaita-icon-theme`,
`gnome-themes-extra-data`, `hicolor-icon-theme`, `gvfs`, `gvfs-daemons`,
`shared-mime-info`.

`gnome-themes-extra-data` supplies the `Adwaita-dark` GTK 3 theme so dark mode
works out of the box; `gvfs`/`gvfs-daemons` provide the system Bin (Trash).

## Rebuild

```sh
sh build.sh [output-directory]
```

The script stages `pkg/` and runs `dpkg-deb --build`. Requires a POSIX shell, coreutils and `dpkg-deb`.

## Recovery and troubleshooting (unreleased)

If another editor or sync service changes, moves or deletes a note while you
have unsaved edits, Notes saves your version separately and shows its path.
Look for a file starting with `Recovered - ` in the notes folder. The sidebar
shows the original title. Compare both versions before deleting either one.
Avoid simultaneous writes as another writer can still change a file between
the final check and replacement or removal.

If saving fails, closing is cancelled. Use **Save As / Export** to copy the
buffer to another writable location. Convert non-UTF-8 imports to UTF-8 first.
If the configured Documents folder cannot be created, check
`~/Documents/Notes` and then `~/.notes`. Notes no longer uses temporary
storage as a fallback. If you previously used that fallback, check your
system temporary directory for `notes-UID` and copy any notes to permanent storage.

Run `/usr/bin/python3 -m unittest -v` with the GTK dependencies installed.

## Changes in 1.1

- Export/Save As now asks for overwrite confirmation before replacing an existing file (GTK `GtkFileChooserDialog` guidance).
- Fixed the Move to Bin error handler crashing with `AttributeError` on `OSError` instead of showing the real message.
- Directory monitoring now degrades gracefully if `Gio.File.monitor_directory()` fails instead of aborting startup.
- Monospace mode uses a CSS style class instead of the deprecated `Gtk.Widget.override_font()`.
- Removed unused `xdg-utils` dependency, guarded `postinst` cache refresh on `configure`, wired `Gtk.SearchEntry::stop-search` (Escape clears search), and handled multiple files passed via the desktop entry's `%U` field.

## Changes in 1.2

- Fixed note handling for external files, edits/removals, search selection, failed saves, and Bin operations.
- Reported unreadable imports instead of silently importing empty notes.
- Added Documents-directory fallbacks and support for creating a build output directory.

## License

GPL-3+ — see [LICENSE](LICENSE) or `/usr/share/doc/notes/copyright` after installation.
