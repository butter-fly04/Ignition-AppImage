#!/usr/bin/env python3
"""Adapt Ignition's generated GJS launcher to run from an AppImage mount."""

from pathlib import Path
import sys

if len(sys.argv) != 2:
    sys.exit("usage: fix-launcher.py <path-to-launcher>")

path = Path(sys.argv[1])
if not path.is_file():
    sys.exit(f"error: launcher not found: {path}")

text = path.read_text(encoding="utf-8")

# The upstream shebang points at the build machine's absolute gjs path.
# Resolve gjs through PATH so AppRun finds the bundled interpreter.
lines = text.splitlines(keepends=True)
if not lines or not lines[0].startswith("#!"):
    sys.exit(f"error: unexpected launcher format in {path}")
lines[0] = "#!/usr/bin/env -S gjs -m\n"
text = "".join(lines)

glib_import = 'import GLib from "gi://GLib?version=2.0"\n'
if glib_import not in text:
    gio_import = 'import Gio from "gi://Gio?version=2.0"\n'
    if gio_import not in text:
        sys.exit(f"error: Gio import not found in {path}")
    text = text.replace(gio_import, gio_import + glib_import, 1)

replacements = (
    (
        '\tprefix: "/usr",',
        '\tprefix: (GLib.getenv("SHARUN_DIR") ?? "/usr"),',
    ),
    (
        '\tlibdir: "/usr/lib",',
        '\tlibdir: (GLib.getenv("SHARUN_DIR") ?? "/usr") + "/lib",',
    ),
    (
        '\tdatadir: "/usr/share",',
        '\tdatadir: (GLib.getenv("SHARUN_DIR") ?? "/usr") + "/share",',
    ),
)

for old, new in replacements:
    count = text.count(old)
    if count != 1:
        sys.exit(f"error: expected one {old.strip()!r} in {path}, found {count}")
    text = text.replace(old, new)

if text.count("SHARUN_DIR") != 3:
    sys.exit(f"error: unexpected SHARUN_DIR count in {path}")

path.write_text(text, encoding="utf-8")
print(f"Patched Ignition launcher: {path}")
