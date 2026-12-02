export interface CaptionWord {
  text: string;
  startFrame: number;
  endFrame: number;
}

export interface CaptionCue {
  text: string;
  startFrame: number;
  endFrame: number;
  words: CaptionWord[];
}

export interface SceneTiming {
  id: string;
  stepBadge: string;
  headline: string;
  audioFile: string;
  audioDurationSec: number;
  durationInFrames: number;
  startFrame: number;
  captions: CaptionCue[];
}

export interface GuideTimings {
  voice: string;
  fps: number;
  width: number;
  height: number;
  totalDurationInFrames: number;
  totalSeconds: number;
  scenes: SceneTiming[];
}
