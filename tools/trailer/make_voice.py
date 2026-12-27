#!/usr/bin/env python3
"""Records the trailer's voices with the flite synthesizer (apt install flite)."""
import subprocess, sys
from pathlib import Path

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "build/trailer/vo")
# id: (voice, text). Spellings are for the synthesizer's benefit.
LINES = {
    "warn": ("ad", "Warning! The following commercial is extremely radical!"),
    "thieves": ("ad", "Are you tired of men in brown coats, stealing your plants?"),
    "voss": ("ad", "Is an evil doctor turning your brain into black resin?"),
    "then": ("ad", "Then you need..."),
    "name": ("ad", "Gahn juh Man!"),
    "head": ("ad", "A shaved head!"),
    "eyes": ("ad", "Blue eyes!"),
    "skull": ("ad", "Half, a, skull!"),
    "swing": ("ad", "Swing across town on genuine cannabis rope!"),
    "smoke": ("ad", "Please do not smoke the rope."),
    "fight": ("ad", "Punch guys! Kick guys! Tie up every guy at once!"),
    "goddess": ("ad", "Blessed by the goddess, Min Hah pee!"),
    "arms": ("ad", "Seven arms! That is five more than the leading brand!"),
    "throne": ("her", "The herb is not a throne. The looking is yours."),
    "deep": ("ad", "Whoa. That is, really deep."),
    "ganja": ("ad", "And, gahn juh!"),
    "g1": ("ad", "It's in the story!"),
    "g2": ("ad", "It's in the basement!"),
    "g3": ("ad", "It's on the roof!"),
    "g4": ("ad", "It's on his shirt!"),
    "boss": ("ad", "Battle the Iron Jackal! He brought a scale!"),
    "buy": ("ad", "Gahn juh Man! Available now!"),
    "fine": ("fast", "Missions sixteen through twenty not included, because they do not exist yet. For adults only. Do not operate heavy rope."),
}
VOICES = {
    "ad": ("rms", 0.86, "asetrate=16000*1.04,aresample=22050,acompressor=threshold=-20dB:ratio=6:makeup=8,treble=g=5"),
    "fast": ("rms", 0.6, "acompressor=threshold=-20dB:ratio=6:makeup=8,treble=g=4"),
    "her": ("slt", 1.15, "asetrate=16000*0.9,aresample=22050,aecho=0.8:0.8:90|170:0.45|0.25"),
}

OUT.mkdir(parents=True, exist_ok=True)
for key, (who, text) in LINES.items():
    voice, stretch, fx = VOICES[who]
    raw = OUT / f"_{key}.wav"
    subprocess.run(["flite", "-voice", voice, "--setf", f"duration_stretch={stretch}", "-t", text, "-o", str(raw)], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw), "-af", fx + ",alimiter=limit=0.95",
                    "-ar", "22050", "-ac", "1", "-c:a", "pcm_s16le", str(OUT / f"{key}.wav")], check=True)
    raw.unlink()
