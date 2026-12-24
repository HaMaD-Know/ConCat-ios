#!/usr/bin/env python3
"""Puts the app's own name where the interface says "Concat".

    rename.py SOURCE NAME

The interface's strings and the folder Files shows are changed. What names
Concat itself stays: Concat Hub, its repository, its mirror and its sounds,
and the project format.
"""
import pathlib
import re
import sys

source, name = pathlib.Path(sys.argv[1]), sys.argv[2]
crate = source / "src/crates/concat"

# Keys whose Concat is the project or its services, not this app.
KEEP = {
    "settings.concatsMirror", "settings.library", "sounds.offline",
    "settings.servesConcatApiWhile", "start.notConcatProjectFolder",
}
line_pattern = re.compile(r'^(\s*"([^"]+)": ")(.*)$')
word = re.compile(r"(?<![/\w])Concat(?![/\w]| Hub)")

changed = 0
for locale in sorted((crate / "locales").glob("*.json")):
    lines = locale.read_text(encoding="utf-8").split("\n")
    for at, line in enumerate(lines):
        match = line_pattern.match(line)
        if match and match[2] not in KEEP:
            value, count = word.subn(name, match[3])
            if count:
                lines[at] = match[1] + value
                changed += count
    locale.write_text("\n".join(lines), encoding="utf-8")
if not changed:
    sys.exit("rename.py: no string named Concat; have the locales moved?")

for file, before, after in [
    ("ui/app.slint", 'title: "Concat";', f'title: "{name}";'),
    ("src/panes/start.rs", '"ios" => home("Documents/Concat"),', f'"ios" => home("Documents/{name} Projects"),'),
    ("src/ios.rs", 'format!("Concat › Exports', f'format!("{name} › Exports'),
]:
    path = crate / file
    text = path.read_text(encoding="utf-8")
    if text.count(before) != 1:
        sys.exit(f"rename.py: {file} has {text.count(before)} of {before!r}, not one")
    path.write_text(text.replace(before, after), encoding="utf-8")
print(f"{changed} strings now say {name}")
