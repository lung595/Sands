#!/bin/sh
# Recompiles the shaders after editing one (Qt 6 "qsb" tool). The compiled
# .qsb files are committed so the plugin works without it.
cd "$(dirname "$0")" || exit 1
QSB=${QSB:-$(command -v qsb || command -v qsb-qt6 || echo /usr/lib64/qt6/bin/qsb)}
for f in *.frag *.vert; do
    "$QSB" --qt6 -o "$f.qsb" "$f" || exit 1
done
