"""Renders every sound in assets/audio for Borrowed Bravery.

All audio is synthesised from scratch by tools/audiokit.py (no samples, no
third-party recordings), so it is original and reproducible:

    python3 tools/make_audio.py          # needs numpy, scipy, soundfile

Sound effects are 16-bit mono WAV; the music loop is stereo Ogg Vorbis. The
four layers: tap (interface, jumps, pushes), success (a button, a cheese flag,
a bridge, a room finished), failure (caught, a fall - short and gentle) and
ambience (a plucky little adventure tune).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import audiokit as ak

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
KEY = 62  # D4
fx = ak.SFX(key=KEY, voice="pizz", scale="major")
hi = ak.SFX(key=KEY + 12, voice="marimba", scale="major")
low = ak.SFX(key=KEY - 12, voice="pluck", scale="major")
bell = ak.SFX(key=KEY + 12, voice="bell", scale="major")


def mono(parts):
    return ak._mono(parts)


SOUNDS = {
    "tap": (low.tap(), dict(loud_db=-20)),
    "back": (low.back(), dict(loud_db=-20)),
    "toggle_on": (low.toggle(True), dict(loud_db=-20, max_len=0.25)),
    "toggle_off": (low.toggle(False), dict(loud_db=-20, max_len=0.25)),
    "jump": (hi.jump(), dict(loud_db=-23, max_len=0.25)),
    "land": (low.land(), dict(loud_db=-24, max_len=0.2)),
    "button": (hi.coin(), dict(loud_db=-18, max_len=0.5, verb=0.15)),
    "flag": (mono([(hi.pickup(0), 0.0, 0.0), (hi.pickup(2), 0.08, -1.0), (hi.pickup(4), 0.16, -2.0), (bell.chime(7), 0.24, -5.0)]), dict(loud_db=-16, max_len=1.0, verb=0.25)),
    "push": (low.thud(), dict(loud_db=-21, max_len=0.3)),
    "thud": (mono([(low.thud(), 0.0, 0.0), (low.clank(), 0.05, -6.0)]), dict(loud_db=-18, max_len=0.6, verb=0.2)),
    "slide": (low.zip(), dict(loud_db=-21, max_len=0.5)),
    "alert": (fx.warning(), dict(loud_db=-18, max_len=0.6)),
    "clang": (hi.clink(), dict(loud_db=-17, max_len=0.6, verb=0.2)),
    "caught": (low.lose(), dict(loud_db=-19, max_len=1.0, verb=0.2)),
    "fall": (low.drop(), dict(loud_db=-20, max_len=0.6)),
    "craft": (hi.unlock(), dict(loud_db=-16, max_len=1.2, verb=0.3)),
    "win": (bell.win(), dict(loud_db=-14, verb=0.35)),
    "nope": (low.error(), dict(loud_db=-22, max_len=0.35)),
}

THEME = dict(
    bpm=112, root=50, mode="major", bars=16, seed=1818, prog=[0, 4, 5, 3, 0, 4, 3, 4],
    reverb=dict(decay=1.1, bright=0.5, wet_db=-13), peak_db=-5.0,
    tracks=[
        dict(type="pad", gain=-29, send=0.4, kw=dict(cutoff=1300.0)),
        dict(type="bass", pattern="walk", gain=-16),
        dict(type="arp", inst="pizz", pattern="sparse", gain=-21, oct=1, send=0.2),
        dict(type="melody", inst="marimba", style="sing", gain=-18, oct=1, send=0.25),
        dict(type="drums", pattern="march", gain=-24),
    ],
)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (raw, opts) in SOUNDS.items():
        x = ak.finish_sfx(raw, **opts)
        assert np.isfinite(x).all() and len(x) > 200, name
        ak.save_wav(os.path.join(OUT, name + ".wav"), x)
        st = ak.stats(x)
        print(f"{name:16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f}")
    song = ak.Song(THEME).render()
    assert np.isfinite(song).all()
    ak.save_ogg(os.path.join(OUT, "theme.ogg"), song)
    print("theme", ak.stats(song))


if __name__ == "__main__":
    main()
