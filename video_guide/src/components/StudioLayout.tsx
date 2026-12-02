import React from 'react';
import {
  AbsoluteFill,
  Easing,
  interpolate,
  spring,
  useCurrentFrame,
  useVideoConfig,
} from 'remotion';
import { BatteryFull, Signal, Wifi } from 'lucide-react';
import { SPRING_SMOOTH, sec } from '../theme/motion';
import {
  PHONE_DISPLAY_H,
  PHONE_DISPLAY_W,
  PHONE_LOGICAL_H,
  PHONE_LOGICAL_W,
  PHONE_SCALE,
  TOKENS,
} from '../theme/tokens';
import type { SceneTiming } from '../types';

const STEP_MAP: Record<string, number> = {
  '01_hook': 0,
  '02_class_roster': 1,
  '03_create_exam': 2,
  '04_answer_key': 3,
  '05_scan_review': 4,
  '06_dashboard_export': 5,
  '07_outro': 6,
};

interface StudioStageProps {
  scenes: SceneTiming[];
  renderPhoneContent: (
    activeIdx: number,
    localFrame: number,
    activeScene: SceneTiming,
  ) => React.ReactNode;
  renderOutroContent: (localFrame: number, outroScene: SceneTiming) => React.ReactNode;
}

export const StudioStage: React.FC<StudioStageProps> = ({
  scenes,
  renderPhoneContent,
  renderOutroContent,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();

  // Locate active scene index at current global frame
  let activeIdx = scenes.length - 1;
  for (let i = 0; i < scenes.length; i++) {
    const s = scenes[i];
    if (frame >= s.startFrame && frame < s.startFrame + s.durationInFrames) {
      activeIdx = i;
      break;
    }
  }

  const activeScene = scenes[activeIdx];
  const prevScene = activeIdx > 0 ? scenes[activeIdx - 1] : null;
  const localFrame = Math.max(0, frame - activeScene.startFrame);
  const stepNumber = STEP_MAP[activeScene.id] ?? 0;

  // Headline masked vertical swap animation
  const headlineDuration = sec(0.36, fps);
  const headlineIn = interpolate(localFrame, [0, headlineDuration], [0, 1], {
    easing: Easing.out(Easing.cubic),
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });
  const showOutgoingHeadline = prevScene !== null && localFrame < headlineDuration;

  // Phone 3D entrance settle (Scene 1)
  const enterSettle = spring({
    frame,
    fps,
    config: SPRING_SMOOTH,
  });
  const introFloat =
    activeIdx === 0
      ? Math.sin((frame / fps) * 2.1) *
        4.5 *
        interpolate(
          localFrame,
          [activeScene.durationInFrames - sec(0.6, fps), activeScene.durationInFrames],
          [1, 0],
          { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
        )
      : 0;

  // Diagonal bezel glass sheen sweep in Scene 1
  const sheenProgress = interpolate(frame, [sec(0.18, fps), sec(1.1, fps)], [-0.4, 1.5], {
    easing: Easing.inOut(Easing.cubic),
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });

  // Dynamic camera push-in during hero moments (Scene 5 green lock & Scene 6 Export)
  let focusZoom = 1;
  let focusShiftY = 0;
  let emeraldGlow = 0;

  if (activeScene.id === '05_scan_review') {
    const splitFrame = Math.round(activeScene.durationInFrames * 0.44);
    const lockStart = Math.round(splitFrame * 0.4);
    const zoomIn = interpolate(
      localFrame,
      [lockStart, lockStart + sec(0.45, fps), splitFrame - sec(0.15, fps), splitFrame + sec(0.35, fps)],
      [0, 1, 1, 0],
      { easing: Easing.inOut(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
    );
    focusZoom = 1 + zoomIn * 0.048;
    emeraldGlow = zoomIn;
  } else if (activeScene.id === '06_dashboard_export') {
    const modalStart = Math.round(activeScene.durationInFrames * 0.48);
    const modalEnd = activeScene.durationInFrames - sec(0.25, fps);
    const zoomIn = interpolate(
      localFrame,
      [modalStart, modalStart + sec(0.4, fps), modalEnd - sec(0.2, fps), modalEnd],
      [0, 1, 1, 0],
      { easing: Easing.inOut(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
    );
    focusZoom = 1 + zoomIn * 0.042;
    focusShiftY = -zoomIn * 14;
  }

  // Phone dark mode only during Scene 5 Part A (camera viewfinder)
  const isScanDarkMode =
    activeScene.id === '05_scan_review' &&
    localFrame < Math.round(activeScene.durationInFrames * 0.44);

  // Scene 7 outro transition: phone scales back & fades out while recap card enters
  const outroExitProgress =
    activeScene.id === '07_outro'
      ? interpolate(localFrame, [0, sec(0.42, fps)], [0, 1], {
          easing: Easing.out(Easing.cubic),
          extrapolateLeft: 'clamp',
          extrapolateRight: 'clamp',
        })
      : 0;
  const phoneVisible = activeScene.id !== '07_outro' || outroExitProgress < 0.99;

  const rotX =
    interpolate(enterSettle, [0, 1], [10, 0]) + outroExitProgress * 9;
  const rotY = interpolate(enterSettle, [0, 1], [-12, 0]);
  const phoneScaleTotal =
    interpolate(enterSettle, [0, 1], [0.91, 1]) *
    focusZoom *
    (1 - outroExitProgress * 0.14);
  const phoneY =
    interpolate(enterSettle, [0, 1], [34, 0]) + introFloat + focusShiftY;

  // Word-synced active caption cue
  const activeCaption = activeScene.captions.find(
    (c) => localFrame >= c.startFrame && localFrame < c.endFrame,
  );
  const capFadeInSpan = Math.max(2, sec(0.18, fps));
  const capFadeOutSpan = Math.max(2, sec(0.16, fps));
  const captionOpacity = activeCaption
    ? interpolate(
        localFrame,
        [
          activeCaption.startFrame,
          activeCaption.startFrame + capFadeInSpan,
          Math.max(
            activeCaption.startFrame + capFadeInSpan + 1,
            activeCaption.endFrame - capFadeOutSpan,
          ),
          activeCaption.endFrame,
        ],
        [0, 1, 1, 0],
        { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
      )
    : 0;
  const captionShiftY = activeCaption
    ? interpolate(
        localFrame,
        [activeCaption.startFrame, activeCaption.startFrame + capFadeInSpan],
        [10, 0],
        { easing: Easing.out(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
      )
    : 0;

  return (
    <AbsoluteFill
      style={{
        backgroundColor: TOKENS.studioBg,
        fontFamily: TOKENS.fontSans,
        color: TOKENS.studioText,
        overflow: 'hidden',
      }}
    >
      {/* Subtle animated architectural Zinc backdrop grid + ambient spotlight */}
      <div
        style={{
          position: 'absolute',
          inset: 0,
          backgroundImage:
            'radial-gradient(ellipse 760px 600px at 50% 38%, rgba(63,63,70,0.34), rgba(9,9,11,0) 72%), linear-gradient(rgba(255,255,255,0.032) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.032) 1px, transparent 1px)',
          backgroundSize: '100% 100%, 54px 54px, 54px 54px',
        }}
      />

      {/* Emerald rim ambient glow when live scanner locks green */}
      {emeraldGlow > 0.01 && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            background: `radial-gradient(ellipse 680px 760px at 50% 45%, rgba(74, 222, 128, ${0.19 * emeraldGlow}), rgba(9, 9, 11, 0) 70%)`,
            pointerEvents: 'none',
          }}
        />
      )}

      {/* Persistent Top Safe Header Zone (y: 82..252) */}
      <div
        style={{
          position: 'absolute',
          top: 82,
          left: 54,
          right: 54,
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
        }}
      >
        <div
          style={{
            display: 'inline-flex',
            alignItems: 'center',
            gap: 10,
            padding: '8px 18px',
            borderRadius: 999,
            backgroundColor: '#18181B',
            border: `1.5px solid ${TOKENS.studioBorderStrong}`,
            fontFamily: TOKENS.fontMono,
            fontSize: 19,
            fontWeight: 700,
            letterSpacing: '0.07em',
            color: '#E4E4E7',
          }}
        >
          <span
            style={{
              width: 9,
              height: 9,
              borderRadius: '50%',
              backgroundColor:
                stepNumber === 0 || stepNumber === 6 || emeraldGlow > 0.5
                  ? TOKENS.successBright
                  : '#FAFAFA',
              boxShadow:
                stepNumber === 0 || stepNumber === 6 || emeraldGlow > 0.5
                  ? '0 0 10px rgba(74,222,128,0.65)'
                  : 'none',
            }}
          />
          <span>{activeScene.stepBadge}</span>
        </div>

        {/* Liquid 5-step progress indicator (smooth fill during steps 1..5) */}
        <div
          style={{
            marginTop: 14,
            display: 'flex',
            gap: 8,
            width: 320,
            opacity: stepNumber >= 1 && stepNumber <= 5 ? 1 : stepNumber === 6 ? 0.5 : 0.35,
          }}
        >
          {[1, 2, 3, 4, 5].map((idx) => {
            const fillPct =
              stepNumber === 0
                ? 0
                : idx < stepNumber || stepNumber === 6
                  ? 100
                  : idx === stepNumber
                    ? Math.round(
                        interpolate(localFrame, [0, sec(0.45, fps)], [15, 100], {
                          easing: Easing.out(Easing.cubic),
                          extrapolateLeft: 'clamp',
                          extrapolateRight: 'clamp',
                        }),
                      )
                    : 0;
            const isCompleted = idx < stepNumber || stepNumber === 6;
            return (
              <div
                key={idx}
                style={{
                  flex: 1,
                  height: 5,
                  borderRadius: 999,
                  backgroundColor: '#27272A',
                  overflow: 'hidden',
                }}
              >
                <div
                  style={{
                    width: `${fillPct}%`,
                    height: '100%',
                    borderRadius: 999,
                    backgroundColor: isCompleted ? TOKENS.successBright : '#FAFAFA',
                  }}
                />
              </div>
            );
          })}
        </div>

        {/* Masked vertical headline swap */}
        <div
          style={{
            marginTop: 14,
            height: 90,
            width: '100%',
            maxWidth: 940,
            overflow: 'hidden',
            position: 'relative',
          }}
        >
          {showOutgoingHeadline && prevScene && (
            <div
              style={{
                position: 'absolute',
                inset: 0,
                fontSize: 38,
                fontWeight: 800,
                letterSpacing: '-0.028em',
                lineHeight: 1.15,
                textAlign: 'center',
                color: '#FAFAFA',
                opacity: interpolate(headlineIn, [0, 0.45], [1, 0], {
                  extrapolateLeft: 'clamp',
                  extrapolateRight: 'clamp',
                }),
                transform: `translateY(${-headlineIn * 44}px)`,
              }}
            >
              {prevScene.headline}
            </div>
          )}
          <div
            style={{
              position: 'absolute',
              inset: 0,
              fontSize: 38,
              fontWeight: 800,
              letterSpacing: '-0.028em',
              lineHeight: 1.15,
              textAlign: 'center',
              color: '#FAFAFA',
              opacity: prevScene
                ? interpolate(headlineIn, [0.22, 1], [0, 1], {
                    extrapolateLeft: 'clamp',
                    extrapolateRight: 'clamp',
                  })
                : 1,
              transform: `translateY(${prevScene ? (1 - headlineIn) * 34 : 0}px)`,
            }}
          >
            {activeScene.headline}
          </div>
        </div>
      </div>

      {/* Persistent Center 3D Phone Frame */}
      {phoneVisible && (
        <div
          style={{
            position: 'absolute',
            top: 268,
            left: 0,
            right: 0,
            display: 'flex',
            justifyContent: 'center',
            opacity: 1 - outroExitProgress,
            transform: `perspective(1400px) translateY(${phoneY}px) scale(${phoneScaleTotal}) rotateX(${rotX}deg) rotateY(${rotY}deg)`,
          }}
        >
          <div
            style={{
              width: PHONE_DISPLAY_W + 28,
              height: PHONE_DISPLAY_H + 28,
              borderRadius: 54,
              padding: 14,
              background:
                'linear-gradient(145deg, #27272A 0%, #18181B 48%, #09090B 100%)',
              border: `2px solid ${emeraldGlow > 0.35 ? 'rgba(74,222,128,0.55)' : '#3F3F46'}`,
              boxShadow:
                emeraldGlow > 0.1
                  ? `0 34px 90px rgba(0, 0, 0, 0.72), 0 0 60px rgba(74,222,128,${0.25 * emeraldGlow}), 0 0 0 1px rgba(255,255,255,0.06) inset`
                  : '0 34px 90px rgba(0, 0, 0, 0.72), 0 0 0 1px rgba(255,255,255,0.06) inset',
              position: 'relative',
              boxSizing: 'border-box',
              overflow: 'hidden',
            }}
          >
            {/* Inner Viewport */}
            <div
              style={{
                width: PHONE_DISPLAY_W,
                height: PHONE_DISPLAY_H,
                borderRadius: 42,
                overflow: 'hidden',
                backgroundColor: isScanDarkMode ? '#09090B' : TOKENS.bg,
                position: 'relative',
              }}
            >
              {/* Scaled 390x806 logical Flutter viewport */}
              <div
                style={{
                  width: PHONE_LOGICAL_W,
                  height: PHONE_LOGICAL_H,
                  transform: `scale(${PHONE_SCALE})`,
                  transformOrigin: 'top left',
                  position: 'relative',
                  display: 'flex',
                  flexDirection: 'column',
                  backgroundColor: isScanDarkMode ? '#09090B' : TOKENS.bg,
                  color: isScanDarkMode ? '#FAFAFA' : TOKENS.foreground,
                }}
              >
                {/* Android Status Bar */}
                <div
                  style={{
                    height: 30,
                    padding: '6px 20px 0 20px',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    fontSize: 11,
                    fontWeight: 600,
                    fontVariantNumeric: 'tabular-nums',
                    color: isScanDarkMode ? '#FAFAFA' : TOKENS.foreground,
                    backgroundColor: isScanDarkMode ? 'transparent' : TOKENS.bg,
                    position: isScanDarkMode ? 'absolute' : 'relative',
                    top: 0,
                    left: 0,
                    right: 0,
                    zIndex: 35,
                  }}
                >
                  <span>10:15</span>
                  <div
                    style={{
                      width: 11,
                      height: 11,
                      borderRadius: '50%',
                      backgroundColor: '#09090B',
                      border: isScanDarkMode ? '1px solid #27272A' : 'none',
                    }}
                  />
                  <div style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
                    <Signal size={12} strokeWidth={2.2} />
                    <Wifi size={12} strokeWidth={2.2} />
                    <BatteryFull size={14} strokeWidth={2.2} />
                  </div>
                </div>

                {/* Shared-axis Phone Content Stage */}
                <div
                  style={{
                    flex: 1,
                    position: 'relative',
                    overflow: 'hidden',
                    display: 'flex',
                    flexDirection: 'column',
                  }}
                >
                  {activeScene.id !== '07_outro'
                    ? renderPhoneContent(activeIdx, localFrame, activeScene)
                    : prevScene &&
                      renderPhoneContent(
                        activeIdx - 1,
                        Math.max(0, prevScene.durationInFrames - 1),
                        prevScene,
                      )}
                </div>

                {/* Bottom Gesture Pill */}
                <div
                  style={{
                    position: 'absolute',
                    bottom: 6,
                    left: '50%',
                    transform: 'translateX(-50%)',
                    width: 112,
                    height: 4,
                    borderRadius: 999,
                    backgroundColor: isScanDarkMode
                      ? 'rgba(255,255,255,0.38)'
                      : 'rgba(9,9,11,0.22)',
                    zIndex: 45,
                  }}
                />
              </div>

              {/* Glass Sheen Sweep in Scene 1 */}
              {sheenProgress > -0.35 && sheenProgress < 1.45 && (
                <div
                  style={{
                    position: 'absolute',
                    inset: 0,
                    background: `linear-gradient(115deg, transparent ${(sheenProgress - 0.16) * 100}%, rgba(255,255,255,0.18) ${sheenProgress * 100}%, transparent ${(sheenProgress + 0.16) * 100}%)`,
                    pointerEvents: 'none',
                    zIndex: 60,
                  }}
                />
              )}
            </div>
          </div>
        </div>
      )}

      {/* Scene 7 Full-Stage Recap Card */}
      {activeScene.id === '07_outro' && (
        <div
          style={{
            position: 'absolute',
            top: 266,
            left: 56,
            right: 56,
            height: 1188,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            zIndex: 20,
          }}
        >
          {renderOutroContent(localFrame, activeScene)}
        </div>
      )}

      {/* Word-Highlighted Lower-Third Caption Bar (y: 1492) */}
      <div
        style={{
          position: 'absolute',
          top: 1492,
          left: 54,
          right: 54,
          display: 'flex',
          justifyContent: 'center',
          pointerEvents: 'none',
        }}
      >
        {activeCaption && (
          <div
            style={{
              opacity: captionOpacity,
              transform: `translateY(${captionShiftY}px)`,
              maxWidth: 940,
              padding: '19px 28px',
              borderRadius: 18,
              backgroundColor: 'rgba(24, 24, 27, 0.94)',
              backdropFilter: 'blur(8px)',
              border: `1.5px solid ${TOKENS.studioBorderStrong}`,
              boxShadow: '0 18px 44px rgba(0,0,0,0.55)',
              display: 'flex',
              flexWrap: 'wrap',
              justifyContent: 'center',
              alignItems: 'center',
              columnGap: 9,
              rowGap: 6,
            }}
          >
            {activeCaption.words && activeCaption.words.length > 0 ? (
              activeCaption.words.map((w, idx) => {
                const isActive =
                  localFrame >= w.startFrame && localFrame < w.endFrame;
                const isSpoken = localFrame >= w.endFrame;
                return (
                  <span
                    key={`${idx}-${w.text}`}
                    style={{
                      fontSize: 32.5,
                      fontWeight: isActive ? 700 : 600,
                      lineHeight: 1.32,
                      letterSpacing: '-0.012em',
                      color: isActive
                        ? '#FFFFFF'
                        : isSpoken
                          ? '#E4E4E7'
                          : '#A1A1AA',
                      backgroundColor: isActive
                        ? 'rgba(255, 255, 255, 0.14)'
                        : 'transparent',
                      borderRadius: 7,
                      padding: isActive ? '1px 7px' : '1px 1px',
                    }}
                  >
                    {w.text}
                  </span>
                );
              })
            ) : (
              <span
                style={{
                  fontSize: 32.5,
                  fontWeight: 600,
                  lineHeight: 1.32,
                  color: '#FAFAFA',
                  textAlign: 'center',
                }}
              >
                {activeCaption.text}
              </span>
            )}
          </div>
        )}
      </div>
    </AbsoluteFill>
  );
};
