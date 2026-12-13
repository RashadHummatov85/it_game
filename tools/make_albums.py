# Generates the three Market music albums (Slow, Generic, Rock), 5 tracks each.
# Everything is original music made by code for this game and released as CC0 (public domain).
# Slow track 1 is the older "Calm Desk" (tools/make_music.py); this script makes the other 14.
#
# Usage:  python3 tools/make_albums.py OUT_DIR
# Then each OUT_DIR/<file>.wav is turned into audio/music/<file>.ogg with:
#   ffmpeg -i x.wav -c:a libvorbis -q:a 3 audio/music/x.ogg
import os
import sys
import wave

import numpy as np

SR = 44100


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)


class Mix:
    def __init__(self, seconds):
        self.n = int(seconds * SR) + SR
        self.out = np.zeros((self.n, 2), dtype=np.float32)

    def add(self, sig, start, pan=0.0, gain=1.0):
        i = int(start * SR)
        if i >= self.n or len(sig) == 0:
            return
        j = min(self.n, i + len(sig))
        s = sig[: j - i] * gain
        self.out[i:j, 0] += s * np.sqrt((1 - pan) / 2)
        self.out[i:j, 1] += s * np.sqrt((1 + pan) / 2)


def tt(dur):
    return np.arange(int(dur * SR)) / SR


def lowpass(x, cutoff, hp=0.0):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    m = 1.0 / (1.0 + (f / cutoff) ** 4)
    if hp > 0:
        m *= 1.0 - 1.0 / (1.0 + (f / hp) ** 4)
    return np.fft.irfft(X * m, len(x)).astype(np.float32)


def saw(freq, t, harmonics=18):
    s = np.zeros_like(t)
    for k in range(1, harmonics + 1):
        if freq * k > 12000:
            break
        s += np.sin(2 * np.pi * freq * k * t) / k
    return s * 0.6


# ------------------------------------------------------------------ instruments

def epiano(freq, dur):
    t = tt(dur + 0.6)
    env = np.minimum(1, t / 0.008) * np.exp(-t * 1.6)
    trem = 1 + 0.15 * np.sin(2 * np.pi * 4.5 * t)
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 3) \
        + 0.12 * np.sin(2 * np.pi * freq * 3.01 * t) * np.exp(-t * 6)
    rel = np.clip((dur + 0.6 - t) / 0.6, 0, 1)
    return (s * env * trem * rel).astype(np.float32)


def pad(freq, dur):
    t = tt(dur)
    env = np.minimum(1, t / 0.8) * np.clip((dur - t) / 1.0, 0, 1)
    s = sum(np.sin(2 * np.pi * freq * d * t) for d in (0.996, 1.0, 1.004)) / 3
    return (s * env).astype(np.float32)


def pluck(freq, dur=1.2, decay=3.0, bright=0.4):
    t = tt(dur)
    env = np.exp(-t * decay) * np.minimum(1, t / 0.004)
    s = np.sin(2 * np.pi * freq * t) + bright * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * decay * 2) \
        + bright * 0.4 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * decay * 3)
    return (s * env).astype(np.float32)


def synth_lead(freq, dur):
    t = tt(dur + 0.15)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / 0.3)
    s = saw(freq, t * vib, 10) * 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * freq * t)) * 0.3
    env = np.minimum(1, t / 0.02) * np.clip((dur + 0.15 - t) / 0.15, 0, 1) * (0.7 + 0.3 * np.exp(-t * 4))
    return (s * env).astype(np.float32)


def sub_bass(freq, dur):
    t = tt(dur)
    env = np.minimum(1, t / 0.01) * np.clip((dur - t) / 0.05, 0, 1) * (0.6 + 0.4 * np.exp(-t * 3))
    s = np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(2 * np.pi * freq * 2 * t)
    return (s * env).astype(np.float32)


def rock_bass(freq, dur):
    t = tt(dur)
    env = np.minimum(1, t / 0.005) * np.clip((dur - t) / 0.03, 0, 1) * (0.5 + 0.5 * np.exp(-t * 5))
    s = np.tanh(2.5 * (np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(2 * np.pi * freq * 2 * t)))
    return (s * env).astype(np.float32)


def kick(soft=False):
    t = tt(0.35)
    f = 50 + 90 * np.exp(-t * 30)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) * np.exp(-t * (9 if soft else 7))
    if not soft:
        s += np.random.default_rng(1).normal(0, 1, len(t)) * np.exp(-t * 200) * 0.3
    return s.astype(np.float32)


def snare(rng, soft=False):
    t = tt(0.25)
    n = rng.normal(0, 1, len(t))
    s = n * np.exp(-t * (22 if soft else 16)) * 0.7 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25) * 0.6
    return lowpass(s.astype(np.float32), 5000 if soft else 9000, hp=180)


def hat(rng, open_=False):
    t = tt(0.3 if open_ else 0.06)
    s = rng.normal(0, 1, len(t)) * np.exp(-t * (14 if open_ else 70))
    return lowpass(s.astype(np.float32), 16000, hp=7000)


def crash(rng):
    t = tt(1.8)
    s = rng.normal(0, 1, len(t)) * np.exp(-t * 2.2)
    return lowpass(s.astype(np.float32), 14000, hp=4000)


_guitar_cache = {}


def guitar(root, dur, muted=False, drive=6.0):
    """Distorted power chord: root + fifth + octave."""
    k = (root, round(dur, 4), muted, drive)
    if k not in _guitar_cache:
        _guitar_cache[k] = _guitar(root, dur, muted, drive)
    return _guitar_cache[k]


def _guitar(root, dur, muted, drive):
    t = tt(dur + 0.05)
    s = np.zeros_like(t)
    for m, g in ((root, 1.0), (root + 7, 0.8), (root + 12, 0.5)):
        f = midi(m)
        s += g * (saw(f * 0.998, t, 12) + saw(f * 1.003, t, 12)) / 2
    s = np.tanh(drive * s)
    if muted:
        env = np.minimum(1, t / 0.003) * np.exp(-t * 14)
    else:
        env = np.minimum(1, t / 0.004) * (0.75 + 0.25 * np.exp(-t * 3)) * np.clip((dur + 0.05 - t) / 0.05, 0, 1)
    return lowpass((s * env).astype(np.float32), 2800 if muted else 4200, hp=90)


def lead_guitar(freq, dur):
    t = tt(dur + 0.1)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 6 * t) * np.clip(t / 0.25 - 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * vib) / SR
    s = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)
    s = np.tanh(4 * s)
    env = np.minimum(1, t / 0.006) * np.clip((dur + 0.1 - t) / 0.1, 0, 1) * (0.8 + 0.2 * np.exp(-t * 3))
    return lowpass((s * env).astype(np.float32), 3800, hp=200)


# ------------------------------------------------------------------ music theory

MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]


def chord(key, mode, degree, size=4):
    sc = MAJOR if mode == "major" else MINOR
    notes = []
    for i in range(size):
        d = degree + 2 * i
        notes.append(key + sc[d % 7] + 12 * (d // 7))
    return notes


def scale_notes(key, mode, lo, hi):
    sc = MAJOR if mode == "major" else MINOR
    out = []
    for o in range(-2, 4):
        for s in sc:
            m = key + s + 12 * o
            if lo <= m <= hi:
                out.append(m)
    return sorted(out)


def make_motif(rng, notes, chord_tones, beats, density):
    """A short melody: list of (beat offset, length in beats, midi)."""
    motif = []
    pos = 0.0
    idx = rng.integers(len(notes) // 3, 2 * len(notes) // 3)
    while pos < beats - 0.01:
        length = rng.choice([0.5, 0.5, 1.0, 1.0, 1.5, 2.0])
        length = min(length, beats - pos)
        if rng.random() < density:
            idx = int(np.clip(idx + rng.choice([-2, -1, -1, 0, 1, 1, 2, 3, -3]), 0, len(notes) - 1))
            m = notes[idx]
            if pos == int(pos) and rng.random() < 0.6:  # land on chord tones on the beat
                m = min(chord_tones, key=lambda c: abs(c - m))
            motif.append((pos, length, m))
        pos += length
    return motif



# ------------------------------------------------------------------ styles

def render_slow(p):
    rng = np.random.default_rng(p["seed"])
    bpm, key, mode, prog = p["bpm"], p["key"], p["mode"], p["prog"]
    beat = 60 / bpm
    bar = beat * 4
    bars = 32
    mix = Mix(bars * bar + 3)
    swing = beat * 0.08
    mel_notes = scale_notes(key + 12, mode, key + 10, key + 29)
    motifs = []
    for b in range(bars):
        deg = prog[b % len(prog)]
        ct = chord(key, mode, deg)
        st = b * bar
        for k, m in enumerate(ct):
            mix.add(epiano(midi(m), bar * 0.9), st + k * 0.012, pan=(k - 1.5) * 0.25, gain=0.07)
        if p.get("pad"):
            for m in ct[:3]:
                mix.add(pad(midi(m + 12), bar + 0.5), st, gain=0.025)
        root = key + (MAJOR if mode == "major" else MINOR)[deg % 7] - 24
        mix.add(sub_bass(midi(root), beat * 1.8), st, gain=0.2)
        mix.add(sub_bass(midi(root), beat * 1.2), st + beat * 2.5, gain=0.14)
        if b >= 4 and b < bars - 2:  # lazy lo-fi drums
            for q in range(4):
                if q in (0, 2) or (q == 3 and rng.random() < 0.3):
                    mix.add(kick(soft=True), st + q * beat + (beat * 0.5 if q == 3 else 0), gain=0.32)
                if q in (1, 3):
                    mix.add(snare(rng, soft=True), st + q * beat, gain=0.14)
            for e in range(8):
                mix.add(hat(rng), st + e * beat / 2 + (swing if e % 2 else 0), pan=0.3, gain=0.05 + 0.03 * (e % 2 == 0))
        if b >= 8 and b < bars - 2:
            section = (b - 8) // 8
            phrase = (b - 8) % 4
            while len(motifs) <= section * 4 + phrase:
                c2 = chord(key + 12, mode, prog[len(motifs) % len(prog)])
                motifs.append(make_motif(rng, mel_notes, c2, 4, p.get("density", 0.55)))
            # Repeat the first phrase pair later so the tune feels like a song.
            mot = motifs[(section % 2) * 4 + phrase] if section >= 2 else motifs[section * 4 + phrase]
            for (o, ln, m) in mot:
                mix.add(pluck(midi(m), ln * beat + 0.8, decay=2.4, bright=0.3), st + o * beat + (swing if o % 1 else 0),
                        pan=0.15, gain=0.11)
    # Vinyl crackle and hiss.
    noise = rng.normal(0, 1, mix.n).astype(np.float32)
    hiss = lowpass(noise, 3000) * 0.006
    crackle = (rng.random(mix.n) < 0.00008).astype(np.float32) * rng.normal(0, 0.08, mix.n).astype(np.float32)
    for ch in range(2):
        mix.out[:, ch] += hiss + crackle
        mix.out[:, ch] = lowpass(mix.out[:, ch], 6500)
    return mix


def render_generic(p):
    rng = np.random.default_rng(p["seed"])
    bpm, key, mode, prog = p["bpm"], p["key"], p["mode"], p["prog"]
    beat = 60 / bpm
    bar = beat * 4
    bars = 40
    mix = Mix(bars * bar + 3)
    mel_notes = scale_notes(key + 12, mode, key + 12, key + 31)
    verse_m = [make_motif(rng, mel_notes, chord(key + 12, mode, prog[i % len(prog)]), 4, 0.7) for i in range(4)]
    chorus_m = [make_motif(rng, mel_notes[2:], chord(key + 12, mode, prog[i % len(prog)]), 4, 0.8) for i in range(4)]
    arp_pat = p.get("arp", [0, 2, 1, 3, 2, 1, 3, 2])
    for b in range(bars):
        deg = prog[b % len(prog)]
        ct = chord(key + 12, mode, deg)
        st = b * bar
        part = "intro" if b < 4 else "verse" if b < 12 else "chorus" if b < 20 else "break" if b < 24 \
            else "verse" if b < 28 else "chorus" if b < 36 else "outro"
        # Plucky arpeggio in 16ths/8ths.
        step = beat / 2
        for e in range(8):
            m = ct[arp_pat[e % len(arp_pat)] % 4]
            mix.add(pluck(midi(m), 0.4, decay=7, bright=0.6), st + e * step, pan=-0.3 + 0.6 * (e % 2), gain=0.075)
        if part in ("chorus", "break"):
            for m in ct[:3]:
                mix.add(pad(midi(m), bar + 0.3), st, gain=0.035)
        root = key + (MAJOR if mode == "major" else MINOR)[deg % 7] - 12
        if part != "intro":
            for e in range(8):
                if e % 2 == 1 or part == "chorus":
                    mix.add(sub_bass(midi(root), step * 0.9), st + e * step, gain=0.17)
        if part not in ("intro", "break", "outro") or (part == "outro" and b < bars - 2):
            for q in range(4):
                mix.add(kick(), st + q * beat, gain=0.42)
                if q in (1, 3):
                    mix.add(snare(rng), st + q * beat, gain=0.2)
                    mix.add(snare(rng), st + q * beat + 0.012, pan=0.4, gain=0.08)  # clap-ish double
                mix.add(hat(rng, open_=True), st + q * beat + beat / 2, pan=0.35, gain=0.06)
            if part == "chorus":
                for s16 in range(16):
                    mix.add(hat(rng), st + s16 * beat / 4, pan=-0.3, gain=0.03)
        if part in ("verse", "chorus"):
            mot = (verse_m if part == "verse" else chorus_m)[b % 4]
            for (o, ln, m) in mot:
                mix.add(synth_lead(midi(m), ln * beat * 0.9), st + o * beat, gain=0.07 if part == "verse" else 0.085)
        if b in (4, 12, 24, 28):
            mix.add(crash(rng), st, gain=0.05)
    for ch in range(2):
        mix.out[:, ch] = lowpass(mix.out[:, ch], 11000, hp=30)
    return mix


def render_rock(p):
    rng = np.random.default_rng(p["seed"])
    bpm, key, prog = p["bpm"], p["key"], p["prog"]
    beat = 60 / bpm
    bar = beat * 4
    bars = 44
    mix = Mix(bars * bar + 3)
    roots = [key + r for r in prog]  # semitone offsets from the key (rock uses power chords)
    pent = [0, 3, 5, 7, 10]
    lead_notes = sorted({key + 12 + s + 12 * o for s in pent for o in range(0, 2)})
    solo = [make_motif(rng, lead_notes, [key + 12 + r for r in (0, 7)], 4, 0.85) for _ in range(4)]
    riff = p.get("riff", [0, 0, 1, 0, 0, 1, 0, 1])  # 1 = open hit, 0 = palm-muted chug
    for b in range(bars):
        r = roots[b % len(roots)]
        st = b * bar
        part = "intro" if b < 4 else "verse" if b < 12 else "chorus" if b < 20 else "verse" if b < 28 \
            else "solo" if b < 36 else "chorus" if b < 42 else "end"
        step = beat / 2
        if part == "intro":
            if b < 2:
                mix.add(guitar(r, bar * 0.95), st, pan=-0.5, gain=0.13)
                mix.add(guitar(r, bar * 0.95), st + 0.01, pan=0.5, gain=0.13)
            else:
                for e in range(8):
                    mix.add(guitar(r, step, muted=not riff[e]), st + e * step, pan=-0.5, gain=0.13)
                    mix.add(guitar(r, step, muted=not riff[e]), st + e * step + 0.008, pan=0.5, gain=0.13)
        elif part == "verse":
            for e in range(8):
                mix.add(guitar(r, step, muted=not riff[e]), st + e * step, pan=-0.6, gain=0.12)
                mix.add(guitar(r, step, muted=not riff[e]), st + e * step + 0.008, pan=0.6, gain=0.12)
        elif part in ("chorus", "solo"):
            for e in range(0, 8, 2 if part == "chorus" else 1):
                ln = step * (2 if part == "chorus" else 1)
                mix.add(guitar(r, ln), st + e * step, pan=-0.6, gain=0.12)
                mix.add(guitar(r, ln), st + e * step + 0.01, pan=0.6, gain=0.12)
        elif part == "end":
            if b == bars - 2:
                mix.add(guitar(roots[0], bar * 2), st, pan=-0.5, gain=0.14)
                mix.add(guitar(roots[0], bar * 2), st + 0.01, pan=0.5, gain=0.14)
        # Bass follows the guitar in eighths.
        if part not in ("intro",) or b >= 2:
            if part != "end":
                for e in range(8):
                    mix.add(rock_bass(midi(r - 24), step * 0.9), st + e * step, gain=0.12)
            elif b == bars - 2:
                mix.add(rock_bass(midi(roots[0] - 24), bar * 2), st, gain=0.12)
        # Drums.
        if b >= 2 and part != "end":
            for e in range(8):
                if e in (0, 4) or (e == 5 and part != "verse") or (e == 3 and rng.random() < 0.4):
                    mix.add(kick(), st + e * step, gain=0.48)
                if e in (2, 6):
                    mix.add(snare(rng), st + e * step, gain=0.3)
                mix.add(hat(rng, open_=part in ("chorus", "solo") and e % 2 == 0), st + e * step, pan=0.3,
                        gain=0.05 if part in ("chorus", "solo") else 0.06)
            if b % 8 == 7:  # fill
                for s16 in range(8, 16):
                    mix.add(snare(rng), st + s16 * beat / 4, pan=-0.2 + 0.05 * s16 / 2, gain=0.12 + 0.015 * (s16 - 8))
        if part == "end" and b == bars - 2:
            mix.add(kick(), st, gain=0.5)
            mix.add(crash(rng), st, gain=0.12)
        if b in (4, 12, 20, 28, 36) or (part == "chorus" and b % 4 == 0):
            mix.add(crash(rng), st, pan=-0.3, gain=0.09)
        if part == "solo" or (part == "chorus" and b >= 36):
            mot = solo[b % 4] if part == "solo" else solo[(b + 1) % 4]
            for (o, ln, m) in mot:
                mix.add(lead_guitar(midi(m), ln * beat * 0.95), st + o * beat, pan=0.1, gain=0.075)
    for ch in range(2):
        mix.out[:, ch] = lowpass(mix.out[:, ch], 10000, hp=35)
    return mix


def finish(mix, path):
    out = mix.out
    # Trim trailing silence and fade.
    energy = np.abs(out).max(axis=1)
    last = np.nonzero(energy > 1e-3)[0]
    out = out[: (last[-1] + int(0.3 * SR)) if len(last) else len(out)]
    f = int(0.02 * SR)
    out[:f] *= np.linspace(0, 1, f)[:, None]
    g = int(1.5 * SR)
    out[-g:] *= np.linspace(1, 0, g)[:, None] ** 2
    out = np.tanh(out / (np.max(np.abs(out)) * 0.9) * 1.1) * 0.85  # gentle limiter
    data = (out * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    return len(out) / SR


C, D, E, F, G, A, B = 48, 50, 52, 53, 55, 57, 59
TRACKS = [
    # Slow (lo-fi). prog = scale degrees (0 = I).
    ("slow_rainy_queue", render_slow, dict(seed=11, bpm=70, key=D, mode="major", prog=[0, 5, 1, 4], pad=True)),
    ("slow_coffee_break", render_slow, dict(seed=12, bpm=74, key=F, mode="major", prog=[3, 2, 1, 4], density=0.5)),
    ("slow_night_shift", render_slow, dict(seed=13, bpm=66, key=A - 12, mode="minor", prog=[0, 5, 2, 6], pad=True)),
    ("slow_server_hum", render_slow, dict(seed=14, bpm=72, key=E - 12, mode="minor", prog=[0, 3, 6, 2], density=0.45)),
    # Generic (upbeat office pop).
    ("generic_open_office", render_generic, dict(seed=21, bpm=118, key=C, mode="major", prog=[0, 4, 5, 3])),
    ("generic_inbox_zero", render_generic, dict(seed=22, bpm=122, key=G - 12, mode="major", prog=[5, 3, 0, 4], arp=[0, 1, 2, 3, 2, 1, 0, 2])),
    ("generic_sync_meeting", render_generic, dict(seed=23, bpm=114, key=A - 12, mode="minor", prog=[0, 5, 2, 6])),
    ("generic_fresh_login", render_generic, dict(seed=24, bpm=124, key=E - 12, mode="major", prog=[0, 5, 3, 4], arp=[0, 3, 2, 3, 1, 3, 2, 3])),
    ("generic_cloud_nine", render_generic, dict(seed=25, bpm=120, key=F, mode="major", prog=[3, 4, 2, 5])),
    # Rock. prog = semitone offsets for power chords.
    ("rock_server_room", render_rock, dict(seed=31, bpm=140, key=E - 12, prog=[0, 0, 3, 5])),
    ("rock_reboot", render_rock, dict(seed=32, bpm=150, key=A - 12, prog=[0, 7, 5, 3], riff=[1, 0, 0, 1, 0, 0, 1, 0])),
    ("rock_critical_ticket", render_rock, dict(seed=33, bpm=132, key=D - 12, prog=[0, 10, 8, 7])),
    ("rock_overtime", render_rock, dict(seed=34, bpm=144, key=G - 12, prog=[0, 3, 10, 5], riff=[1, 0, 1, 0, 0, 1, 0, 0])),
    ("rock_firewall", render_rock, dict(seed=35, bpm=156, key=E - 12, prog=[0, 5, 3, 0], riff=[1, 1, 0, 0, 1, 0, 1, 0])),
]

if __name__ == "__main__":
    out_dir = sys.argv[1]
    only = sys.argv[2:]
    os.makedirs(out_dir, exist_ok=True)
    for name, fn, params in TRACKS:
        if only and name not in only:
            continue
        secs = finish(fn(params), os.path.join(out_dir, name + ".wav"))
        print(f"{name}: {secs:.0f} s", flush=True)
