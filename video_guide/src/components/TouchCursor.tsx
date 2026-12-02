import React from 'react';
import { Easing, interpolate, useCurrentFrame, useVideoConfig } from 'remotion';
import { sec } from '../theme/motion';

export interface TouchKeyframe {
  frame: number;
  x: number;
  y: number;
  tap?: boolean;
}

interface TouchCursorProps {
  keyframes: TouchKeyframe[];
  localFrame?: number;
}

export const TouchCursor: React.FC<TouchCursorProps> = ({
  keyframes,
  localFrame,
}) => {
  const hookFrame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const frame = localFrame ?? hookFrame;

  if (keyframes.length === 0) return null;

  const fadeInSpan = sec(0.2, fps);
  const fadeHoldSpan = sec(0.25, fps);
  const fadeOutSpan = sec(0.55, fps);
  const rippleSpan = sec(0.46, fps);
  const pressSpan = sec(0.2, fps);

  const first = keyframes[0];
  const last = keyframes[keyframes.length - 1];
  if (frame < first.frame - fadeInSpan || frame > last.frame + fadeOutSpan) {
    return null;
  }

  let x = first.x;
  let y = first.y;

  if (frame >= last.frame) {
    x = last.x;
    y = last.y;
  } else {
    for (let i = 0; i < keyframes.length - 1; i++) {
      const a = keyframes[i];
      const b = keyframes[i + 1];
      if (frame >= a.frame && frame <= b.frame) {
        const eased = interpolate(frame, [a.frame, b.frame], [0, 1], {
          easing: Easing.inOut(Easing.cubic),
          extrapolateLeft: 'clamp',
          extrapolateRight: 'clamp',
        });
        x = a.x + (b.x - a.x) * eased;
        y = a.y + (b.y - a.y) * eased;
        break;
      }
    }
  }

  const fadeIn = interpolate(frame, [first.frame - fadeInSpan, first.frame], [0, 1], {
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
  const fadeOut = interpolate(
    frame,
    [last.frame + fadeHoldSpan, last.frame + fadeOutSpan],
    [1, 0],
    {
      extrapolateLeft: 'clamp',
      extrapolateRight: 'clamp',
    },
  );
  const opacity = Math.min(fadeIn, fadeOut);

  const tapKf = keyframes.find(
    (kf) => kf.tap && frame >= kf.frame && frame <= kf.frame + rippleSpan,
  );
  const tapProgress = tapKf
    ? interpolate(frame, [tapKf.frame, tapKf.frame + rippleSpan], [0, 1], {
        easing: Easing.out(Easing.cubic),
        extrapolateLeft: 'clamp',
        extrapolateRight: 'clamp',
      })
    : 0;
  const secondaryRipple = tapKf
    ? interpolate(
        frame,
        [tapKf.frame + Math.round(rippleSpan * 0.18), tapKf.frame + rippleSpan],
        [0, 1],
        {
          easing: Easing.out(Easing.cubic),
          extrapolateLeft: 'clamp',
          extrapolateRight: 'clamp',
        },
      )
    : 0;

  const pressScale =
    tapKf && frame >= tapKf.frame && frame <= tapKf.frame + pressSpan
      ? interpolate(
          frame,
          [tapKf.frame, tapKf.frame + pressSpan * 0.45, tapKf.frame + pressSpan],
          [1, 0.78, 1],
        )
      : 1;

  return (
    <div
      style={{
        position: 'absolute',
        left: x,
        top: y,
        transform: 'translate(-50%, -50%)',
        pointerEvents: 'none',
        zIndex: 55,
        opacity,
      }}
    >
      {/* Primary ripple */}
      {tapKf && (
        <div
          style={{
            position: 'absolute',
            left: '50%',
            top: '50%',
            width: 24 + tapProgress * 44,
            height: 24 + tapProgress * 44,
            borderRadius: '50%',
            border: '2px solid rgba(24, 24, 27, 0.6)',
            backgroundColor: 'rgba(24, 24, 27, 0.11)',
            transform: 'translate(-50%, -50%)',
            opacity: 1 - tapProgress,
          }}
        />
      )}
      {/* Delayed inner concentric ripple */}
      {tapKf && secondaryRipple > 0 && (
        <div
          style={{
            position: 'absolute',
            left: '50%',
            top: '50%',
            width: 20 + secondaryRipple * 28,
            height: 20 + secondaryRipple * 28,
            borderRadius: '50%',
            border: '1.5px solid rgba(255, 255, 255, 0.85)',
            transform: 'translate(-50%, -50%)',
            opacity: (1 - secondaryRipple) * 0.9,
          }}
        />
      )}
      {/* Tactile cursor puck */}
      <div
        style={{
          width: 24,
          height: 24,
          borderRadius: '50%',
          backgroundColor: 'rgba(24, 24, 27, 0.3)',
          border: '2.5px solid #FFFFFF',
          boxShadow: '0 3px 12px rgba(0, 0, 0, 0.35), 0 0 0 1px rgba(24,24,27,0.7)',
          transform: `scale(${pressScale})`,
        }}
      />
    </div>
  );
};
