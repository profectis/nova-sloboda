"""Writes all sounds to game/sound/ as small WAV files. Everything is computed, nothing is recorded.

Usage: python tools/sound/make_sounds.py
The result is always the same. Do not edit the files by hand, change this script instead.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
TARGET = Path(__file__).resolve().parents[2] / "game" / "sound"


def write(name, samples, peak):
    loudest = max(abs(s) for s in samples) or 1.0
    with wave.open(str(TARGET / (name + ".wav")), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(s / loudest * peak * 32767)) for s in samples))


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def mix(target, samples, at=0.0, volume=1.0):
    start = int(at * RATE)
    for i, sample in enumerate(samples):
        if start + i < len(target):
            target[start + i] += sample * volume
    return target


def pluck(frequency, seconds, seed, damping=0.996):
    """A plucked string after Karplus and Strong, soft like a bandura."""
    noise = random.Random(seed)
    line = [noise.uniform(-1, 1) for _ in range(int(RATE / frequency))]
    for _ in range(3):  # A finger instead of a pick
        line = [(line[i] + line[i - 1]) / 2 for i in range(len(line))]
    middle = sum(line) / len(line)
    line = [value - middle for value in line]
    result = []
    for i in range(int(seconds * RATE)):
        k = i % len(line)
        result.append(line[k])
        line[k] = damping * (line[k] + line[(k + 1) % len(line)]) / 2
    return fade(result, 0.0, 0.25)


def tone(frequency, seconds, decay, partials=((1, 1.0),)):
    return [math.exp(-decay * i / RATE) * sum(v * math.sin(2 * math.pi * frequency * p * i / RATE) for p, v in partials)
            for i in range(int(seconds * RATE))]


def low_noise(seconds, seed, smooth):
    """Noise without its high parts. `smooth` between 0 and 1, higher is duller."""
    noise, value, result = random.Random(seed), 0.0, []
    for _ in range(int(seconds * RATE)):
        value = smooth * value + (1 - smooth) * noise.uniform(-1, 1)
        result.append(value)
    return result


def fade(samples, start, end):
    first, last, count = int(start * RATE), int(end * RATE), len(samples)
    return [s * min(1.0, (i + 1) / first if first else 1.0, (count - i) / last if last else 1.0) for i, s in enumerate(samples)]


def loop(samples, overlap):
    """Blends the end into the beginning, so that the sound can repeat without a gap."""
    n = int(overlap * RATE)
    body = samples[:-n]
    for i in range(n):
        share = i / n
        body[i] = samples[i] * share + samples[len(samples) - n + i] * (1 - share)
    return body


def knock(pitch, seed):
    return mix([0.6 * s * math.exp(-90 * i / RATE) for i, s in enumerate(low_noise(0.16, seed, 0.6))], tone(pitch, 0.16, 38))


def hammer():
    result = silence(0.75)
    for at, volume, pitch in ((0.0, 1.0, 210), (0.24, 0.8, 225), (0.46, 0.9, 205)):
        mix(result, knock(pitch, int(at * 100)), at, volume)
    return result


def crash():
    result = silence(0.9)
    for i in range(7):
        mix(result, knock(150 - i * 9, i), i * 0.07 + (i % 3) * 0.02, 1.0 - i * 0.1)
    return result


def bell():
    return fade(tone(392, 2.6, 1.9, ((1, 1.0), (2.01, 0.55), (2.76, 0.4), (4.1, 0.22), (5.4, 0.12))), 0.002, 0.4)


def ox_bells():
    result = silence(1.6)
    for i, pitch in enumerate((880, 990, 880, 1175, 990)):
        mix(result, tone(pitch, 0.5, 11, ((1, 1.0), (2.7, 0.5), (4.3, 0.25))), i * 0.24, 1.0 - 0.1 * i)
    return result


def coins():
    result = silence(0.5)
    for i, pitch in enumerate((2300, 2900, 2600)):
        mix(result, tone(pitch, 0.3, 22, ((1, 1.0), (1.51, 0.6))), i * 0.07)
    return result


def alarm():
    result = silence(1.8)
    for i in range(4):  # The bell on the watchtower
        mix(result, tone(620, 0.7, 7, ((1, 1.0), (2.4, 0.6), (3.8, 0.3))), i * 0.3)
    return result


def birds():
    noise, result = random.Random(7), silence(13)
    at = 0.4
    while at < 12:
        base, count = noise.uniform(2300, 3900), noise.randint(2, 6)
        for i in range(count):
            length, sweep = noise.uniform(0.05, 0.11), noise.uniform(-900, 900)
            n = int(length * RATE)
            chirp, phase = [], 0.0
            for k in range(n):
                phase += 2 * math.pi * (base + sweep * k / n) / RATE
                chirp.append(math.sin(phase) * math.sin(math.pi * k / n))
            mix(result, chirp, at + i * noise.uniform(0.1, 0.14), noise.uniform(0.25, 1.0))
        at += noise.uniform(0.8, 2.2)
    return loop(result, 1)


def crickets():
    result = silence(9)
    for i in range(12):
        for k in range(4):
            chirp = [math.sin(2 * math.pi * 4300 * n / RATE) * math.sin(math.pi * n / 500) for n in range(500)]
            mix(result, chirp, i * 0.74 + k * 0.045 + (i % 3) * 0.02, 0.6 + 0.4 * (i % 2))
    return loop(result, 1)


def wind():
    slow = low_noise(13, 3, 0.985)
    return loop([s * (0.55 + 0.45 * math.sin(2 * math.pi * i / RATE / 6.0)) for i, s in enumerate(slow)], 1)


if __name__ == "__main__":
    TARGET.mkdir(parents=True, exist_ok=True)
    write("string", pluck(220.0, 2.6, 1), 0.8)
    write("build", hammer(), 0.6)
    write("demolish", crash(), 0.6)
    write("card", bell(), 0.45)
    write("valka", ox_bells(), 0.4)
    write("coins", coins(), 0.35)
    write("alarm", alarm(), 0.6)
    write("birds", birds(), 0.5)
    write("crickets", crickets(), 0.4)
    write("wind", wind(), 0.6)
