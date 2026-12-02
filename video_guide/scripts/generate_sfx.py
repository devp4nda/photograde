import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 48000
SFX_DIR = Path(__file__).resolve().parent.parent / "public" / "sfx"


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def make_tap() -> list[float]:
    # Soft damped micro-tap (~45 ms)
    n = int(SAMPLE_RATE * 0.045)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 920.0 - 500.0 * (i / n)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        env = math.exp(-t * 95.0) * min(1.0, i / 24.0)
        click_transient = math.exp(-t * 420.0) * 0.32 * math.sin(2.0 * math.pi * 2400.0 * t)
        out.append((math.sin(phase) * 0.52 * env) + click_transient)
    return out


def make_shutter() -> list[float]:
    # Clean crisp smartphone dual-click shutter (~110 ms)
    n = int(SAMPLE_RATE * 0.11)
    rng = random.Random(42)
    out = [0.0] * n
    for pulse_start, peak, decay in [(0.0, 0.72, 180.0), (0.042, 0.55, 220.0)]:
        idx0 = int(pulse_start * SAMPLE_RATE)
        for j in range(int(0.05 * SAMPLE_RATE)):
            idx = idx0 + j
            if idx >= n:
                break
            tj = j / SAMPLE_RATE
            env = math.exp(-tj * decay) * min(1.0, j / 16.0)
            body = math.sin(2.0 * math.pi * (1450.0 - 700.0 * (j / 2400.0)) * tj)
            crisp = (rng.random() * 2.0 - 1.0) * 0.35
            out[idx] += peak * env * (0.68 * body + crisp)
    return out


def make_success() -> list[float]:
    # Two-note soft harmonic chime C6 -> G6 (~220 ms)
    n = int(SAMPLE_RATE * 0.22)
    out = [0.0] * n
    notes = [(0.0, 1046.50, 0.38), (0.068, 1567.98, 0.44)]
    for start_sec, freq, amp in notes:
        idx0 = int(start_sec * SAMPLE_RATE)
        for j in range(n - idx0):
            tj = j / SAMPLE_RATE
            env = math.exp(-tj * 24.0) * min(1.0, j / 90.0)
            tone = math.sin(2.0 * math.pi * freq * tj) + 0.25 * math.sin(
                2.0 * math.pi * (freq * 2.0) * tj
            )
            out[idx0 + j] += amp * env * tone * 0.55
    return out


def make_whoosh() -> list[float]:
    # Subtle soft low-mid airy transition swoosh (~170 ms)
    n = int(SAMPLE_RATE * 0.17)
    rng = random.Random(99)
    out: list[float] = []
    lp1 = 0.0
    lp2 = 0.0
    alpha = 0.085
    for i in range(n):
        p = i / n
        env = math.sin(math.pi * p) ** 1.6
        noise = rng.random() * 2.0 - 1.0
        lp1 += alpha * (noise - lp1)
        lp2 += alpha * (lp1 - lp2)
        sine_sub = math.sin(2.0 * math.pi * (220.0 + 180.0 * p) * (i / SAMPLE_RATE)) * 0.12
        out.append(env * (lp2 * 1.45 + sine_sub))
    return out


def main() -> None:
    files = {
        "tap.wav": make_tap(),
        "shutter.wav": make_shutter(),
        "success.wav": make_success(),
        "whoosh.wav": make_whoosh(),
    }
    for name, samples in files.items():
        path = SFX_DIR / name
        write_wav(path, samples)
        print(f"Generated {path} ({path.stat().st_size} bytes, {len(samples) / SAMPLE_RATE:.3f}s)")


if __name__ == "__main__":
    main()
