#!/bin/sh
# Build the real Debian package: notes_1.2_all.deb
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$ROOT}"
PKG="$ROOT/pkg"

rm -rf "$PKG"
mkdir -p "$OUT"
mkdir -p "$PKG/DEBIAN" \
         "$PKG/usr/bin" \
         "$PKG/usr/share/applications" \
         "$PKG/usr/share/icons/hicolor/scalable/apps" \
         "$PKG/usr/share/doc/notes"

# Application
install -m 0755 "$ROOT/notes" "$PKG/usr/bin/notes"

# Desktop entry and icons
install -m 0644 "$ROOT/notes.desktop" "$PKG/usr/share/applications/notes.desktop"
install -m 0644 "$ROOT/notes.svg" "$PKG/usr/share/icons/hicolor/scalable/apps/notes.svg"
for size in 32 48 64 128 256; do
    if [ -f "$ROOT/notes-$size.png" ]; then
        mkdir -p "$PKG/usr/share/icons/hicolor/${size}x${size}/apps"
        install -m 0644 "$ROOT/notes-$size.png" "$PKG/usr/share/icons/hicolor/${size}x${size}/apps/notes.png"
    fi
done

# Control metadata
cat > "$PKG/DEBIAN/control" <<'EOF'
Package: notes
Version: 1.2
Section: office
Priority: optional
Architecture: all
Depends: python3 (>= 3.11), python3-gi, gir1.2-gtk-3.0, adwaita-icon-theme, gnome-themes-extra-data, hicolor-icon-theme, gvfs, gvfs-daemons, shared-mime-info
Maintainer: aliasaf-web <aliasaf-web@users.noreply.github.com>
Homepage: https://github.com/aliasaf-web/notes
Vcs-Git: https://github.com/aliasaf-web/notes.git
Vcs-Browser: https://github.com/aliasaf-web/notes
Description: Simple native note-taking app for Debian
 A lightweight GTK 3 notes app named "Notes" that stores each note as a
 portable plain-text Markdown file in ~/Documents/Notes (or
 $XDG_DOCUMENTS_DIR/Notes).
 .
 Includes a searchable sidebar, formatting toolbar, monospace mode,
 word and character count, debounced autosave and save on close,
 import of .md/.txt files, export with Save As, rename, duplicate,
 Move to Bin (system Trash), live folder monitoring, and automatic
 dark/light theme sync.
EOF

cat > "$PKG/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
    fi
    if command -v update-icon-caches >/dev/null 2>&1; then
        update-icon-caches /usr/share/icons/hicolor >/dev/null 2>&1 || true
    elif command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
    fi
fi
EOF
chmod 0755 "$PKG/DEBIAN/postinst"

cat > "$PKG/DEBIAN/postrm" <<'EOF'
#!/bin/sh
set -e
case "$1" in
    remove|purge|disappear)
        if command -v update-desktop-database >/dev/null 2>&1; then
            update-desktop-database -q /usr/share/applications >/dev/null 2>&1 || true
        fi
        if command -v update-icon-caches >/dev/null 2>&1; then
            update-icon-caches /usr/share/icons/hicolor >/dev/null 2>&1 || true
        elif command -v gtk-update-icon-cache >/dev/null 2>&1; then
            gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
        fi
        ;;
esac
EOF
chmod 0755 "$PKG/DEBIAN/postrm"

cat > "$PKG/usr/share/doc/notes/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: notes
Source: https://github.com/aliasaf-web/notes

Files: *
Copyright: 2026 aliasaf-web
License: GPL-3+
 This program is free software: you can redistribute it and/or modify
 it under the terms of the GNU General Public License as published by
 the Free Software Foundation, either version 3 of the License, or
 (at your option) any later version.
 .
 This program is distributed in the hope that it will be useful,
 but WITHOUT ANY WARRANTY; without even the implied warranty of
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 GNU General Public License for more details.
 .
 On Debian systems, the complete text of the GNU General Public
 License version 3 can be found in /usr/share/common-licenses/GPL-3.
EOF

dpkg-deb --root-owner-group --build "$PKG" "$OUT/notes_1.2_all.deb"
echo "Built: $OUT/notes_1.2_all.deb"
