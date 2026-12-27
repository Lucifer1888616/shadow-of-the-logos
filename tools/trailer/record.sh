#!/bin/sh
# Records build/trailer/ganja-man-trailer.mp4. Needs godot, flite, ffmpeg and a
# display (xvfb-run is used when present).
set -e
cd "$(dirname "$0")/../.."
OUT="$PWD/build/trailer"
mkdir -p "$OUT/vo"
python3 tools/trailer/make_voice.py "$OUT/vo"
godot --headless --path . --import >/dev/null 2>&1
if command -v xvfb-run >/dev/null; then
	xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy \
		--fixed-fps 30 --write-movie "$OUT/raw.avi" tools/trailer/trailer.tscn -- "$OUT/vo"
else
	godot --path . --fixed-fps 30 --write-movie "$OUT/raw.avi" tools/trailer/trailer.tscn -- "$OUT/vo"
fi
ffmpeg -y -loglevel error -i "$OUT/raw.avi" -c:v libx264 -preset slow -crf 29 -pix_fmt yuv420p \
	-af "loudnorm=I=-16:TP=-1.5" -ar 44100 -c:a aac -b:a 160k -movflags +faststart "$OUT/ganja-man-trailer.mp4"
