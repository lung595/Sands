#!/bin/sh
# docs/images/pour.gif: the Island pour on the made-up wallpaper of pour.qml.
# One second of the Island at rest, the ring, the sand out and settled, Stop
# at 6.5 s and the sand back up, until the window goes (1.75 s after Stop).
# 12 frames a second, 720 px wide, looping. Each frame is its own run of
# pour.qml, ten at a time (about a minute). Needs qml-qt6, a GPU scene graph
# (OpenGL) and ffmpeg.
# Usage: scripts/preview/pour-gif.sh [out.gif]   (default: out/pour.gif)
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
out=${1:-$root/out/pour.gif}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$(dirname "$out")" "$work/f" "$work/seq"
# Absolute, as the frames are made from this script's folder
out=$(cd "$(dirname "$out")" && pwd)/$(basename "$out")
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_SCALE_FACTOR=1.5
cd "$here" || exit 1

# Frame n is the picture n/12 s after the ring
seq 0 98 | xargs -P 10 -I{} sh -c 'qml-qt6 -I imports pour.qml -- backdrop width=1200 "$1/f/$(printf %03d {}).png" "$(awk "BEGIN { print {} / 12 }")" 6.5 >/dev/null 2>&1' sh "$work"
[ "$(ls "$work/f" | wc -l)" -eq 99 ] || { echo "pour-gif: some frames failed" >&2; exit 1; }

# The Island at rest for a second, then the alert
i=0
for n in 0 0 0 0 0 0 0 0 0 0 0 0 $(seq 1 98); do
    ln -s "$work/f/$(printf %03d "$n").png" "$work/seq/$(printf %03d "$i").png"
    i=$((i + 1))
done
ffmpeg -v error -y -framerate 12 -i "$work/seq/%03d.png" \
    -vf "scale=720:-1:flags=lanczos,split[a][b];[a]palettegen=stats_mode=full[p];[b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle" \
    -loop 0 "$out" && echo "$out"
