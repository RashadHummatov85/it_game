# Generates a calm, slow lo-fi style loop. Original music made by code for this game (CC0).
# Usage: python3 tools/make_music.py out.wav  then  ffmpeg -i out.wav -c:a libvorbis -q:a 4 audio/music/calm_desk.ogg
import numpy as np, wave, sys
SR = 44100
BPM = 66
beat = 60 / BPM
bars = 32
bar_len = beat * 4
total = bars * bar_len
n = int(total * SR)
out = np.zeros((n, 2))
rng = np.random.default_rng(7)

def midi(m): return 440 * 2 ** ((m - 69) / 12)

def add(sig, start, pan=0.0, gain=1.0):
    i = int(start * SR)
    j = min(n, i + len(sig))
    if j <= i: return
    s = sig[: j - i] * gain
    out[i:j, 0] += s * (1 - pan) / 2 * 2 ** 0.5 / 1.414
    out[i:j, 1] += s * (1 + pan) / 2 * 2 ** 0.5 / 1.414

def pad(freq, dur):
    t = np.arange(int(dur * SR)) / SR
    env = np.minimum(1, t / 1.2) * np.minimum(1, (dur - t) / 1.5).clip(0)
    s = sum(np.sin(2 * np.pi * freq * d * t) for d in (0.997, 1.0, 1.003)) / 3
    s += 0.25 * np.sin(2 * np.pi * freq * 2 * t)
    return s * env

def pluck(freq, dur=2.5):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 2.2) * np.minimum(1, t / 0.01)
    s = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 4) + 0.1 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 6)
    return s * env

def bass(freq, dur):
    t = np.arange(int(dur * SR)) / SR
    env = np.minimum(1, t / 0.05) * np.exp(-t * 0.6)
    return np.sin(2 * np.pi * freq * t) * env

# Cmaj7 - Am7 - Fmaj7 - G6 (two bars each feel, but one bar each, repeated)
chords = [[60, 64, 67, 71], [57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 64]]
roots = [48, 45, 41, 43]
scale = [60, 62, 64, 67, 69, 72, 74, 76]
for b in range(bars):
    c = chords[b % 4]
    st = b * bar_len
    for k, m in enumerate(c):
        add(pad(midi(m), bar_len + 1.0), st, pan=(k - 1.5) * 0.3, gain=0.07)
    add(bass(midi(roots[b % 4]), bar_len), st, gain=0.22)
    add(bass(midi(roots[b % 4]), bar_len / 2), st + beat * 2.5, gain=0.12)
    # Sparse melody: chord tones + scale, some rests.
    if b >= 2:
        for s8 in range(8):
            if rng.random() < 0.38:
                pool = [m + 12 for m in c] + scale
                note = pool[rng.integers(len(pool))]
                add(pluck(midi(note)), st + s8 * beat / 2, pan=rng.uniform(-0.4, 0.4), gain=0.10)
# Soft vinyl-like noise, low-passed.
noise = rng.normal(0, 1, n)
k = np.ones(40) / 40
noise = np.convolve(noise, k, mode="same") * 0.012
out[:, 0] += noise; out[:, 1] += noise
# Gentle low-pass on everything.
for ch in range(2):
    out[:, ch] = np.convolve(out[:, ch], np.ones(6) / 6, mode="same")
# Fade edges a little so the loop is seamless enough.
f = int(0.3 * SR)
out[:f] *= np.linspace(0, 1, f)[:, None]
out[-f:] *= np.linspace(1, 0, f)[:, None]
out /= np.max(np.abs(out)) * 1.25
data = (out * 32767).astype(np.int16)
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())
print(total, "seconds")
