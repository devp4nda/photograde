import argparse
import asyncio
import json
import math
import re
from pathlib import Path
from typing import Any

import edge_tts
from mutagen.mp3 import MP3

ROOT_DIR = Path(__file__).resolve().parent.parent
SCRIPT_PATH = ROOT_DIR / "scripts" / "script.json"
AUDIO_DIR = ROOT_DIR / "public" / "audio"
OUT_TIMINGS_PATH = ROOT_DIR / "src" / "generated" / "timings.json"


def tokenize_words(text: str) -> list[str]:
    return [w for w in re.split(r"\s+", text.strip()) if w]


async def synthesize_scene_audio(
    text: str,
    voice: str,
    rate: str,
    mp3_path: Path,
) -> list[dict[str, Any]]:
    communicate = edge_tts.Communicate(
        text=text,
        voice=voice,
        rate=rate,
        boundary="WordBoundary",
    )
    boundaries: list[dict[str, Any]] = []
    audio_chunks = bytearray()

    async for chunk in communicate.stream():
        ctype = chunk.get("type")
        if ctype == "audio":
            audio_chunks.extend(chunk["data"])
        elif ctype == "WordBoundary":
            # edge-tts emits offset & duration in 100-ns units
            offset_sec = float(chunk.get("offset", 0)) / 10_000_000.0
            dur_sec = float(chunk.get("duration", 0)) / 10_000_000.0
            boundaries.append(
                {
                    "text": str(chunk.get("text", "")),
                    "startSec": offset_sec,
                    "endSec": offset_sec + max(dur_sec, 0.08),
                }
            )

    if not audio_chunks:
        raise RuntimeError(f"edge-tts produced empty audio for: {mp3_path.name}")

    mp3_path.write_bytes(bytes(audio_chunks))
    return boundaries


def _build_word_cues(
    tokens: list[str],
    cue_start_frame: int,
    cue_end_frame: int,
    sub_boundaries: list[dict[str, Any]],
    fps: int,
) -> list[dict[str, Any]]:
    if not tokens:
        return []

    words: list[dict[str, Any]] = []
    span = max(len(tokens), cue_end_frame - cue_start_frame)

    if len(sub_boundaries) >= len(tokens):
        b_len = len(sub_boundaries)
        for i, tok in enumerate(tokens):
            b_idx = min(b_len - 1, round((i / max(1, len(tokens))) * b_len))
            next_b = (
                sub_boundaries[min(b_len - 1, round(((i + 1) / max(1, len(tokens))) * b_len))]["startSec"]
                if i + 1 < len(tokens)
                else cue_end_frame / fps
            )
            w_start = max(
                cue_start_frame,
                math.floor(sub_boundaries[b_idx]["startSec"] * fps) if i > 0 else cue_start_frame,
            )
            if words and w_start < words[-1]["endFrame"]:
                w_start = words[-1]["endFrame"]
            raw_end = (
                cue_end_frame
                if i == len(tokens) - 1
                else max(
                    w_start + 2,
                    min(cue_end_frame - (len(tokens) - 1 - i) * 2, math.ceil(next_b * fps)),
                )
            )
            words.append({"text": tok, "startFrame": w_start, "endFrame": raw_end})
        return words

    # Proportional word-length weighting fallback (handles --skip-tts or merged tokens)
    weights = [max(2, len(re.sub(r"[^A-Za-z0-9]", "", t)) + 1) for t in tokens]
    total_w = sum(weights)
    cursor = cue_start_frame
    acc_w = 0
    for i, tok in enumerate(tokens):
        acc_w += weights[i]
        if i == len(tokens) - 1:
            end_f = cue_end_frame
        else:
            end_f = max(
                cursor + 2,
                min(
                    cue_end_frame - (len(tokens) - 1 - i) * 2,
                    cue_start_frame + round((acc_w / total_w) * span),
                ),
            )
        words.append({"text": tok, "startFrame": cursor, "endFrame": end_f})
        cursor = end_f
    return words


def build_caption_cues(
    captions: list[str],
    boundaries: list[dict[str, Any]],
    audio_duration_sec: float,
    fps: int,
) -> list[dict[str, Any]]:
    if not captions:
        return []

    word_lists = [tokenize_words(c) for c in captions]
    word_counts = [max(1, len(wl)) for wl in word_lists]
    total_caption_words = sum(word_counts)
    total_audio_frames = max(1, round(audio_duration_sec * fps))

    use_boundaries = len(boundaries) >= max(len(captions), int(total_caption_words * 0.55))
    cues: list[dict[str, Any]] = []

    if use_boundaries:
        total_b = len(boundaries)
        cursor_b = 0
        cum_words = 0
        for idx, caption in enumerate(captions):
            cum_words += word_counts[idx]
            if idx == len(captions) - 1:
                next_b = total_b
            else:
                target_b = round((cum_words / total_caption_words) * total_b)
                next_b = max(cursor_b + 1, min(total_b - (len(captions) - 1 - idx), target_b))

            start_sec = 0.0 if idx == 0 else max(0.0, boundaries[cursor_b]["startSec"] - 0.06)
            if idx == len(captions) - 1:
                end_sec = audio_duration_sec
            else:
                last_word_end = boundaries[next_b - 1]["endSec"]
                next_word_start = boundaries[next_b]["startSec"]
                end_sec = max(last_word_end, (last_word_end + next_word_start) / 2.0)

            start_frame = max(0, math.floor(start_sec * fps))
            end_frame = max(start_frame + 1, min(total_audio_frames, math.ceil(end_sec * fps)))
            if cues and start_frame < cues[-1]["endFrame"]:
                start_frame = cues[-1]["endFrame"]
            if end_frame <= start_frame:
                end_frame = min(total_audio_frames, start_frame + 1)

            words = _build_word_cues(
                tokens=word_lists[idx],
                cue_start_frame=start_frame,
                cue_end_frame=end_frame,
                sub_boundaries=boundaries[cursor_b:next_b],
                fps=fps,
            )
            cues.append(
                {
                    "text": caption,
                    "startFrame": start_frame,
                    "endFrame": end_frame,
                    "words": words,
                }
            )
            cursor_b = next_b
        return cues

    # Proportional fallback
    start_frame = 0
    cum_words = 0
    for idx, caption in enumerate(captions):
        cum_words += word_counts[idx]
        if idx == len(captions) - 1:
            end_frame = total_audio_frames
        else:
            end_frame = max(
                start_frame + 1,
                round((cum_words / total_caption_words) * total_audio_frames),
            )
        words = _build_word_cues(
            tokens=word_lists[idx],
            cue_start_frame=start_frame,
            cue_end_frame=end_frame,
            sub_boundaries=[],
            fps=fps,
        )
        cues.append(
            {
                "text": caption,
                "startFrame": start_frame,
                "endFrame": end_frame,
                "words": words,
            }
        )
        start_frame = end_frame
    return cues


async def run(skip_tts: bool) -> None:
    spec = json.loads(SCRIPT_PATH.read_text(encoding="utf-8"))
    voice = spec["voice"]
    rate = spec.get("rate", "+0%")
    fps = int(spec.get("fps", 60))
    width = int(spec.get("width", 1080))
    height = int(spec.get("height", 1920))

    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    OUT_TIMINGS_PATH.parent.mkdir(parents=True, exist_ok=True)

    scene_timings: list[dict[str, Any]] = []
    offset_frames = 0

    for scene in spec["scenes"]:
        sid = scene["id"]
        mp3_path = AUDIO_DIR / f"{sid}.mp3"

        if skip_tts:
            if not mp3_path.exists():
                raise FileNotFoundError(f"Missing MP3 for --skip-tts: {mp3_path}")
            boundaries: list[dict[str, Any]] = []
        else:
            boundaries = await synthesize_scene_audio(
                text=scene["voiceover"],
                voice=voice,
                rate=rate,
                mp3_path=mp3_path,
            )

        audio_sec = float(MP3(mp3_path).info.length)
        tail_pause_sec = float(scene.get("tailPauseSec", 0.4))
        total_sec = audio_sec + tail_pause_sec
        duration_frames = math.ceil(total_sec * fps)

        cues = build_caption_cues(
            captions=scene.get("captions", []),
            boundaries=boundaries,
            audio_duration_sec=audio_sec,
            fps=fps,
        )
        if cues:
            cues[-1]["endFrame"] = min(duration_frames, cues[-1]["endFrame"] + round(fps * 0.25))
            if cues[-1]["words"]:
                cues[-1]["words"][-1]["endFrame"] = cues[-1]["endFrame"]

        scene_timings.append(
            {
                "id": sid,
                "stepBadge": scene["stepBadge"],
                "headline": scene["headline"],
                "audioFile": f"audio/{sid}.mp3",
                "audioDurationSec": round(audio_sec, 3),
                "durationInFrames": duration_frames,
                "startFrame": offset_frames,
                "captions": cues,
            }
        )
        offset_frames += duration_frames
        print(
            f"[{sid}] audio={audio_sec:.2f}s | total={duration_frames / fps:.2f}s ({duration_frames} frames @ {fps}fps) | boundaries={len(boundaries)}"
        )

    output = {
        "voice": voice,
        "fps": fps,
        "width": width,
        "height": height,
        "totalDurationInFrames": offset_frames,
        "totalSeconds": round(offset_frames / fps, 2),
        "scenes": scene_timings,
    }
    OUT_TIMINGS_PATH.write_text(json.dumps(output, indent=2), encoding="utf-8")
    print(
        f"Wrote timings -> {OUT_TIMINGS_PATH} (total {output['totalSeconds']}s / {offset_frames} frames @ {fps}fps)"
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Generate Edge TTS narration MP3s and synced word-level timings.json"
    )
    parser.add_argument(
        "--skip-tts",
        action="store_true",
        help="Reuse existing MP3 files in public/audio/ and recompute durations/captions.",
    )
    args = parser.parse_args()
    asyncio.run(run(skip_tts=args.skip_tts))


if __name__ == "__main__":
    main()
