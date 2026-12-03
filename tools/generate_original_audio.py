"""Generate original, sample-free chiptune music and UI/game SFX for the project.

All sounds are synthesized from oscillators/noise in this script. No third-party
samples are used. The output is released under CC0-1.0; see assets/audio/README.md.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
RATE = 22050


def midi(number: int) -> float:
    return 440.0 * (2.0 ** ((number - 69) / 12.0))


def oscillator(kind: str, phase: float) -> float:
    phase %= 1.0
    if kind == "square":
        return 1.0 if phase < 0.5 else -1.0
    if kind == "triangle":
        return 1.0 - 4.0 * abs(phase - 0.5)
    if kind == "saw":
        return phase * 2.0 - 1.0
    return math.sin(phase * math.tau)


def envelope(local_time: float, duration: float, attack: float = 0.012, release: float = 0.07) -> float:
    if local_time < 0.0 or local_time >= duration:
        return 0.0
    attack_gain = min(1.0, local_time / max(attack, 0.001))
    release_gain = min(1.0, (duration - local_time) / max(release, 0.001))
    return attack_gain * release_gain


def write_samples(path: str, samples: list[float]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = max((abs(sample) for sample in samples), default=0.0)
    gain = min(0.94 / peak, 1.0) if peak else 1.0
    with wave.open(path, "wb") as target:
        target.setnchannels(1)
        target.setsampwidth(2)
        target.setframerate(RATE)
        target.writeframes(
            b"".join(struct.pack("<h", int(max(-1.0, min(1.0, sample * gain)) * 32767)) for sample in samples)
        )


def synth_music(path: str, bpm: int, progression: list[list[int]], melody: list[int], mood: str) -> None:
    duration = 8.0
    count = int(RATE * duration)
    samples = [0.0] * count
    beat = 60.0 / bpm
    step = beat / 2.0
    melody_wave = "square" if mood in ("boss", "deep") else "triangle"
    bass_wave = "square"

    for beat_index in range(int(duration / beat)):
        chord = progression[(beat_index // 4) % len(progression)]
        local = beat_index * beat
        bass_note = chord[0] - 24
        for i in range(int(RATE * beat * 0.9)):
            sample_index = int(local * RATE) + i
            if sample_index >= count:
                break
            t = i / RATE
            samples[sample_index] += 0.10 * oscillator(bass_wave, midi(bass_note) * t) * envelope(t, beat * 0.9, 0.005, 0.08)

    for step_index in range(int(duration / step)):
        chord = progression[(step_index // 8) % len(progression)]
        start = step_index * step
        arp_note = chord[(step_index // 2) % min(3, len(chord))] + 12
        arp_duration = step * 0.78
        for i in range(int(RATE * arp_duration)):
            sample_index = int(start * RATE) + i
            if sample_index >= count:
                break
            t = i / RATE
            samples[sample_index] += 0.035 * oscillator("triangle", midi(arp_note) * t) * envelope(t, arp_duration, 0.008, 0.08)

    for index, note in enumerate(melody):
        start = index * step
        note_duration = step * (0.72 if note >= 0 else 0.4)
        if note < 0:
            continue
        frequency = midi(note)
        for i in range(int(RATE * note_duration)):
            sample_index = int(start * RATE) + i
            if sample_index >= count:
                break
            t = i / RATE
            vibrato = 1.0 + 0.002 * math.sin(t * 18.0)
            samples[sample_index] += 0.11 * oscillator(melody_wave, frequency * vibrato * t) * envelope(t, note_duration, 0.01, 0.08)

    if mood in ("swamp", "boss"):
        rng = random.Random(1907 if mood == "swamp" else 5031)
        for beat_index in range(8):
            start = beat_index * beat
            drum_duration = 0.07 if beat_index % 2 == 0 else 0.045
            for i in range(int(RATE * drum_duration)):
                sample_index = int(start * RATE) + i
                if sample_index >= count:
                    break
                t = i / RATE
                samples[sample_index] += (rng.random() * 2.0 - 1.0) * 0.045 * (1.0 - t / drum_duration)

    write_samples(path, samples)


def synth_sfx(path: str, start_hz: float, end_hz: float, duration: float, wave_kind: str = "square", noise: float = 0.0) -> None:
    count = int(RATE * duration)
    rng = random.Random(int(start_hz * 31 + end_hz * 17))
    samples: list[float] = []
    for index in range(count):
        t = index / RATE
        progress = t / duration
        frequency = start_hz + (end_hz - start_hz) * progress
        tone = oscillator(wave_kind, frequency * t)
        gain = envelope(t, duration, 0.006, min(0.12, duration * 0.35))
        hiss = (rng.random() * 2.0 - 1.0) * noise
        samples.append((tone * (1.0 - noise) + hiss) * gain * 0.55)
    write_samples(path, samples)


def main() -> None:
    music = os.path.join(ROOT, "music")
    sfx = os.path.join(ROOT, "sfx")
    tracks = {
        "menu": (112, [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]], [72, 76, 79, 76, 74, 72, 67, -1, 69, 72, 76, 72, 71, 69, 67, -1, 65, 69, 72, 69, 67, 65, 60, -1, 67, 71, 74, 71, 69, 67, 62, -1], "calm"),
        "forest": (118, [[60, 64, 67], [55, 59, 62], [57, 60, 64], [53, 57, 60]], [76, 79, 84, 79, 81, 79, 76, -1, 74, 79, 83, 79, 76, 74, 71, -1, 72, 76, 81, 76, 79, 76, 72, -1, 69, 72, 77, 72, 74, 72, 69, -1], "bright"),
        "deep_forest": (104, [[50, 53, 57], [46, 50, 53], [48, 52, 55], [45, 48, 52]], [69, 72, 77, 72, 74, 72, 69, -1, 65, 69, 74, 69, 72, 69, 65, -1, 67, 71, 76, 71, 72, 71, 67, -1, 64, 69, 72, 69, 67, 64, 62, -1], "deep"),
        "cave": (100, [[57, 60, 64], [53, 57, 60], [50, 53, 57], [55, 59, 62]], [81, 79, 76, 72, 76, 79, 81, -1, 77, 76, 72, 69, 72, 76, 77, -1, 74, 72, 69, 65, 69, 72, 74, -1, 79, 77, 74, 71, 74, 77, 79, -1], "calm"),
        "swamp": (96, [[55, 58, 62], [51, 55, 58], [48, 51, 55], [53, 57, 60]], [74, 77, 81, 77, 79, 77, 74, -1, 70, 74, 79, 74, 77, 74, 70, -1, 67, 70, 75, 70, 74, 70, 67, -1, 72, 75, 79, 75, 77, 75, 72, -1], "swamp"),
        "boss": (132, [[50, 53, 57], [50, 55, 58], [46, 50, 53], [48, 52, 55]], [74, 74, 77, 81, 79, 77, 74, -1, 72, 72, 76, 79, 77, 76, 72, -1, 69, 74, 77, 81, 79, 77, 74, -1, 71, 76, 79, 83, 81, 79, 76, -1], "boss"),
        "victory": (126, [[60, 64, 67], [65, 69, 72], [67, 71, 74], [60, 64, 67]], [72, 76, 79, 84, 83, 79, 76, -1, 77, 81, 84, 89, 88, 84, 81, -1, 79, 83, 86, 91, 89, 86, 83, -1, 84, 79, 76, 72, 67, 72, 76, 84], "bright"),
    }
    for name, (bpm, progression, melody, mood) in tracks.items():
        synth_music(os.path.join(music, f"{name}.wav"), bpm, progression, melody, mood)

    effects = {
        "jump": (330, 660, 0.13, "square", 0.0),
        "coin": (720, 1160, 0.11, "square", 0.0),
        "crystal": (880, 1480, 0.22, "triangle", 0.0),
        "shoot": (540, 210, 0.09, "square", 0.16),
        "damage": (240, 85, 0.2, "saw", 0.24),
        "enemy_defeat": (480, 170, 0.2, "square", 0.0),
        "chest": (300, 920, 0.32, "triangle", 0.0),
        "checkpoint": (440, 880, 0.38, "triangle", 0.0),
        "ability": (520, 1320, 0.42, "triangle", 0.0),
        "portal": (260, 780, 0.48, "sine", 0.05),
        "boss_hit": (180, 95, 0.13, "saw", 0.18),
        "boss_defeat": (520, 90, 0.8, "triangle", 0.05),
        "ui_hover": (820, 980, 0.055, "square", 0.0),
        "ui_accept": (620, 920, 0.105, "triangle", 0.0),
        "pause": (440, 330, 0.12, "square", 0.0),
    }
    for name, spec in effects.items():
        synth_sfx(os.path.join(sfx, f"{name}.wav"), *spec)


if __name__ == "__main__":
    main()
