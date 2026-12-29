#!/bin/bash
# Packs the game like a release and tries it out with the release engine.
#   run.sh GODOT WORKING_FOLDER
set -e
cd "$(dirname "$0")/../.."
work=$2/check_release
rm -rf "$work"; mkdir -p "$work/src/builds/windows" "$work/home"
tar --exclude=./builds --exclude=./.git -cf - . | tar -C "$work/src" -xf -
cp tools/check_release/check.gd "$work/src/release_check.gd"
python3 - "$work/src/project.godot" <<'P'
import sys
path = sys.argv[1]
text = open(path).read()
line = 'ReleaseCheck="*res://release_check.gd"\n'
text = text.replace('[autoload]\n', '[autoload]\n\n' + line, 1) if '[autoload]' in text else text.replace('[display]', '[autoload]\n\n' + line + '\n[display]', 1)
open(path, 'w').write(text)
P
"$1" --headless --path "$work/src" --export-pack Windows "$work/game.pck" > "$work/export.txt" 2>&1
cp ~/.local/share/godot/export_templates/4.8.stable/linux_release.x86_64 "$work/game"
chmod +x "$work/game"
cd "$work"
HOME=$work/home timeout 90 ./game --headless --fixed-fps 60 2>&1 | grep -v "at exit\|cleanup\|clear (" | tail -n +3
# 139 is a crash, even when it is only while closing.
echo "closed with ${PIPESTATUS[0]}"
