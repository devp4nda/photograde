import { Easing, interpolate } from 'remotion';

export const SPRING_SNAPPY = { damping: 18, stiffness: 210, mass: 0.75 };
export const SPRING_SMOOTH = { damping: 20, stiffness: 155, mass: 0.9 };
export const SPRING_GENTLE = { damping: 24, stiffness: 120, mass: 1.0 };

/** Converts seconds to integer frames at [fps]. */
export const sec = (seconds: number, fps: number): number =>
  Math.round(seconds * fps);

/** Scales a 30 fps frame duration/offset proportionally to [fps]. */
export const f30 = (framesAt30: number, fps: number): number =>
  Math.round(framesAt30 * (fps / 30));

/** Smooth cubic-out eased numeric interpolation between [from] and [to]. */
export const countUp = (
  frame: number,
  startFrame: number,
  durationFrames: number,
  from: number,
  to: number,
): number => {
  const safeDur = Math.max(1, durationFrames);
  return interpolate(frame, [startFrame, startFrame + safeDur], [from, to], {
    easing: Easing.out(Easing.cubic),
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
};
