#!/usr/bin/env python3
"""Synthesizes every sound of the app (no third-party audio, no licence issue).

Usage (from the `app/` folder, standard library only):

    python3 -I tools/make_sounds.py

Writes mono 16-bit WAV files at 22.05 kHz into `assets/audio/`:
- short soft effects (sine / triangle tones with smooth envelopes, no clicks);
- `music.wav`: a calm lo-fi loop (8 bars, 80 bpm = 24 s). Notes ring over the
  end of the loop and wrap around to its start, so the loop is seamless.
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')

NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def hz(name):
    """'A4' -> 440.0, 'C#5', 'Bb3' ..."""
    letter, rest = name[0], name[1:]
    shift = 0
    while rest and rest[0] in '#b':
        shift += 1 if rest[0] == '#' else -1
        rest = rest[1:]
    midi = 12 * (int(rest) + 1) + NOTE[letter] + shift
    return 440.0 * 2 ** ((midi - 69) / 12)


def tone(freq, dur, attack=0.012, release=0.08, decay=0.0, shape='sine', gain=1.0, glide=None, vibrato=0.0):
    """One note: list of floats. [decay] is an exponential decay rate (1/s)."""
    n = int(dur * SR)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = freq if glide is None else freq + (glide - freq) * (t / dur)
        if vibrato:
            f *= 1 + 0.004 * math.sin(2 * math.pi * vibrato * t)
        phase += 2 * math.pi * f / SR
        if shape == 'triangle':
            s = 2 / math.pi * math.asin(math.sin(phase))
        elif shape == 'soft':  # sine with a little 2nd and 3rd harmonic: warmer
            s = math.sin(phase) + 0.25 * math.sin(2 * phase) + 0.08 * math.sin(3 * phase)
            s /= 1.33
        else:
            s = math.sin(phase)
        env = min(1.0, t / attack) if attack > 0 else 1.0
        tail = dur - t
        if tail < release:
            env *= max(0.0, tail / release)
        if decay:
            env *= math.exp(-decay * t)
        # smoothstep on the envelope: no clicks
        env = env * env * (3 - 2 * env) if env < 1 else env
        out.append(s * env * gain)
    return out


def mix_into(buf, samples, start, wrap=False):
    n = len(buf)
    for i, v in enumerate(samples):
        j = start + i
        if wrap:
            j %= n
        elif j >= n:
            break
        buf[j] += v


def silence(seconds):
    return [0.0] * int(seconds * SR)


def lowpass(buf, cutoff, circular=False):
    a = 1 - math.exp(-2 * math.pi * cutoff / SR)
    y = 0.0
    passes = 2 if circular else 1
    out = list(buf)
    for _ in range(passes):
        for i, x in enumerate(out):
            y += a * (x - y)
            out[i] = y
    return out


def normalize(buf, peak=0.7):
    m = max(abs(v) for v in buf) or 1.0
    return [v * peak / m for v in buf]


def save(name, buf):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v)) * 32767)) for v in buf))
    print(f'{name}: {os.path.getsize(path) / 1024:.0f} KB, {len(buf) / SR:.2f} s')


def sequence(notes, total):
    """notes: (start seconds, samples)."""
    buf = silence(total)
    for start, samples in notes:
        mix_into(buf, samples, int(start * SR))
    return buf


# ---- effects ---------------------------------------------------------------

def fx_tap():
    # A soft wooden "tok": short sine with a quick pitch fall.
    return normalize(tone(720, 0.14, attack=0.004, release=0.05, decay=26, shape='soft', glide=600), 0.55)


def fx_select():
    return normalize(tone(880, 0.12, attack=0.004, release=0.05, decay=30, shape='sine'), 0.45)


def fx_merge():
    # Rising three-note "gather": ten cubes become one rod.
    notes = [(0.0, tone(hz('E5'), 0.32, decay=7, shape='soft', gain=0.8)),
             (0.1, tone(hz('G5'), 0.32, decay=7, shape='soft', gain=0.8)),
             (0.2, tone(hz('C6'), 0.55, decay=5, shape='soft', gain=0.9))]
    return normalize(sequence(notes, 0.8), 0.6)


def fx_break():
    # Two falling soft notes.
    notes = [(0.0, tone(hz('G5'), 0.3, decay=9, shape='soft', gain=0.8)),
             (0.11, tone(hz('E5'), 0.45, decay=7, shape='soft', gain=0.8))]
    return normalize(sequence(notes, 0.6), 0.55)


def fx_flip():
    # A short breathy "flip": low triangle blip with a slight upward glide.
    return normalize(tone(330, 0.16, attack=0.006, release=0.07, decay=14, shape='triangle', glide=470), 0.5)


def fx_correct():
    # Gentle two-note chime.
    notes = [(0.0, tone(hz('C6'), 0.7, decay=5, shape='sine', gain=0.8)),
             (0.12, tone(hz('E6'), 0.9, decay=4.2, shape='sine', gain=0.8)),
             (0.12, tone(hz('E6') * 2, 0.5, decay=9, shape='sine', gain=0.12))]
    return normalize(sequence(notes, 1.1), 0.55)


def fx_reward():
    # Soft fanfare: rising arpeggio, then a warm major chord.
    arp = ['C5', 'E5', 'G5', 'C6']
    notes = [(i * 0.13, tone(hz(n), 0.5, decay=5, shape='soft', gain=0.7)) for i, n in enumerate(arp)]
    for n in ['C5', 'E5', 'G5', 'C6']:
        notes.append((0.55, tone(hz(n), 1.3, attack=0.03, release=0.5, decay=2.2, shape='soft', gain=0.45)))
    return normalize(sequence(notes, 1.9), 0.6)


# ---- music -----------------------------------------------------------------

BPM = 80
BEAT = 60 / BPM
BARS = 8
LOOP_SECONDS = BARS * 4 * BEAT  # 24 s

# (bass, chord voicing, melody notes) per bar: warm, slow, never tense.
PROGRESSION = [
    ('C3', ['E4', 'G4', 'B4', 'D5'], ['E5', None, 'G5', 'D5']),    # Cmaj9
    ('A2', ['C4', 'E4', 'G4', 'B4'], ['C5', 'E5', None, 'G5']),    # Am9
    ('F2', ['A3', 'C4', 'E4', 'G4'], ['A4', 'C5', 'E5', None]),    # Fmaj9
    ('G2', ['B3', 'D4', 'E4', 'A4'], ['D5', None, 'B4', 'G4']),    # G6/9
    ('C3', ['E4', 'G4', 'B4', 'D5'], ['G5', 'E5', None, 'D5']),    # Cmaj9
    ('E2', ['G3', 'B3', 'D4', 'G4'], ['B4', 'D5', 'G5', None]),    # Em7
    ('F2', ['A3', 'C4', 'E4', 'G4'], ['C5', None, 'A4', 'E5']),    # Fmaj9
    ('G2', ['B3', 'D4', 'F4', 'A4'], ['D5', 'B4', None, 'G4']),    # G7sus-ish, back to C
]


def music():
    total = int(LOOP_SECONDS * SR)
    buf = [0.0] * total
    bar = 4 * BEAT
    for b, (bass, chord, melody) in enumerate(PROGRESSION):
        t0 = b * bar
        # Pad: slow attack, long release that rings into the next bar (wraps).
        for k, n in enumerate(chord):
            note = tone(hz(n), bar + 0.9, attack=0.5, release=1.2, shape='triangle', gain=0.16,
                        vibrato=0.25 + 0.05 * k)
            mix_into(buf, note, int(t0 * SR), wrap=True)
        # Bass on beats 1 and 3.
        for beat in (0, 2):
            note = tone(hz(bass), 1.8 * BEAT, attack=0.02, release=0.5, decay=1.6, shape='soft', gain=0.32)
            mix_into(buf, note, int((t0 + beat * BEAT) * SR), wrap=True)
        # Melody: soft plucks on beats 1, 2, 3, 4 (some rests), a lo-fi "sway".
        for beat, n in enumerate(melody):
            if n is None:
                continue
            sway = 0.012 if beat % 2 else 0.0
            note = tone(hz(n), 1.6, attack=0.01, release=0.5, decay=2.6, shape='soft', gain=0.2)
            mix_into(buf, note, int((t0 + beat * BEAT + sway) * SR), wrap=True)
        # A very quiet, rounded pulse on the off-beats, for a gentle groove.
        for beat in range(4):
            pulse = tone(180, 0.09, attack=0.005, release=0.06, decay=30, shape='sine', gain=0.07)
            mix_into(buf, pulse, int((t0 + (beat + 0.5) * BEAT) * SR), wrap=True)
    buf = lowpass(buf, 2600, circular=True)  # lo-fi warmth, applied around the loop
    return normalize(buf, 0.8)


def main():
    save('tap.wav', fx_tap())
    save('select.wav', fx_select())
    save('merge.wav', fx_merge())
    save('break.wav', fx_break())
    save('flip.wav', fx_flip())
    save('correct.wav', fx_correct())
    save('reward.wav', fx_reward())
    save('music.wav', music())


if __name__ == '__main__':
    random.seed(1)
    main()
