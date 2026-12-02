import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import {
  CheckCircle2,
  FileSpreadsheet,
  ScanLine,
  ShieldCheck,
  Smartphone,
} from 'lucide-react';
import {
  NyBottomNav,
  NyCard,
  NyHeaderBar,
  NyOutlineButton,
  NyPill,
  NyPrimaryButton,
  NySectionHeader,
  NyThemeButton,
} from '../components/AppChrome';
import { SPRING_SNAPPY, SPRING_SMOOTH, countUp, f30, sec } from '../theme/motion';
import { getScene01Cues } from '../theme/sceneCues';
import { TOKENS } from '../theme/tokens';
import type { SceneTiming } from '../types';

export const Scene01Hook: React.FC<{ scene: SceneTiming; localFrame: number }> = ({
  localFrame,
}) => {
  const { fps } = useVideoConfig();
  const cues = getScene01Cues(fps);

  const cardSpring = spring({
    frame: Math.max(0, localFrame - f30(6, fps)),
    fps,
    config: SPRING_SMOOTH,
  });

  const animatedPoints = Math.round(
    countUp(localFrame, cues.scoreCountStart, cues.scoreCountDur, 0, 46),
  );
  const animatedPct = countUp(
    localFrame,
    cues.scoreCountStart,
    cues.scoreCountDur,
    0,
    92.0,
  ).toFixed(1);

  const checkPop = spring({
    frame: Math.max(0, localFrame - cues.checkPopAt),
    fps,
    config: SPRING_SNAPPY,
  });

  const sweep = interpolate(
    localFrame,
    [sec(0.35, fps), sec(1.35, fps)],
    [0, 1],
    { easing: Easing.inOut(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
  );

  const featurePills = [
    { icon: <ScanLine size={13} />, label: 'Auto-Capture OMR & Bordered' },
    { icon: <FileSpreadsheet size={13} />, label: '5-Format Key & Offline Exports' },
    { icon: <ShieldCheck size={13} />, label: 'Zero Cloud • On-Device SQLite' },
  ];

  return (
    <div
      style={{
        flex: 1,
        backgroundColor: TOKENS.canvas,
        display: 'flex',
        flexDirection: 'column',
      }}
    >
      <NyHeaderBar
        title="PhotoGrade"
        subtitle={
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5 }}>
            <span
              style={{
                width: 6.5,
                height: 6.5,
                borderRadius: '50%',
                backgroundColor: TOKENS.success,
                display: 'inline-block',
              }}
            />
            100% Offline • Local SQLite
          </span>
        }
        trailing={
          <>
            <NyThemeButton />
            <NyPrimaryButton small>+ New Class</NyPrimaryButton>
          </>
        }
      />

      <div
        style={{
          flex: 1,
          padding: '14px 14px 12px 14px',
          display: 'flex',
          flexDirection: 'column',
          gap: 12,
        }}
      >
        {/* Active Resume Hero Card */}
        <div
          style={{
            opacity: interpolate(cardSpring, [0, 1], [0, 1]),
            transform: `translateY(${interpolate(cardSpring, [0, 1], [16, 0])}px) scale(${interpolate(cardSpring, [0, 1], [0.97, 1])})`,
          }}
        >
          <NyCard highlighted padding="14px" style={{ position: 'relative', overflow: 'hidden' }}>
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                marginBottom: 8,
              }}
            >
              <NyPill label="CONTINUE GRADING" mono />
              <div
                style={{
                  transform: `scale(${interpolate(checkPop, [0, 1], [0.8, 1])})`,
                  opacity: interpolate(checkPop, [0, 1], [0.4, 1]),
                }}
              >
                <NyPill label="PASS" variant="success" />
              </div>
            </div>

            <div style={{ fontSize: 16, fontWeight: 700, color: TOKENS.foreground }}>
              Midterm Exam
            </div>
            <div style={{ fontSize: 12, color: TOKENS.mutedFg, marginTop: 2 }}>
              BSCS 2A • School Bordered Sheet (A–E)
            </div>

            {/* Instant Score Strip with Rolling Numeric Counter */}
            <div
              style={{
                marginTop: 12,
                padding: '11px 12px',
                borderRadius: 7,
                backgroundColor: TOKENS.successSoft,
                border: `1px solid ${TOKENS.successBorder}`,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                position: 'relative',
                overflow: 'hidden',
              }}
            >
              {sweep > 0.02 && sweep < 0.98 && (
                <div
                  style={{
                    position: 'absolute',
                    inset: 0,
                    background: `linear-gradient(105deg, transparent ${(sweep - 0.18) * 100}%, rgba(21,128,61,0.12) ${sweep * 100}%, transparent ${(sweep + 0.18) * 100}%)`,
                  }}
                />
              )}
              <div>
                <div
                  style={{
                    fontSize: 10.5,
                    fontWeight: 700,
                    color: TOKENS.success,
                    letterSpacing: '0.04em',
                  }}
                >
                  INSTANT PAPER SCORE
                </div>
                <div
                  style={{
                    fontSize: 20,
                    fontWeight: 800,
                    color: TOKENS.foreground,
                    fontVariantNumeric: 'tabular-nums',
                    marginTop: 1,
                  }}
                >
                  {animatedPoints} / 50 ({animatedPct}%)
                </div>
              </div>
              <div
                style={{
                  transform: `scale(${interpolate(checkPop, [0, 1], [0.5, 1])})`,
                  opacity: interpolate(checkPop, [0, 1], [0, 1]),
                }}
              >
                <CheckCircle2 size={24} color={TOKENS.success} strokeWidth={2.3} />
              </div>
            </div>

            <div style={{ display: 'flex', gap: 8, marginTop: 11 }}>
              <div style={{ flex: 1 }}>
                <NyPrimaryButton fullWidth small>
                  Resume Scan
                </NyPrimaryButton>
              </div>
              <div style={{ flex: 1 }}>
                <NyOutlineButton fullWidth small>
                  Analytics
                </NyOutlineButton>
              </div>
            </div>
          </NyCard>
        </div>

        {/* 5 Quick Steps Summary Box */}
        <NySectionHeader label="5 Quick Steps" trailing="A–D / A–E" />
        <NyCard padding="11px 12px">
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            {featurePills.map((item, idx) => {
              const rowS = spring({
                frame: Math.max(0, localFrame - (f30(18, fps) + idx * f30(7, fps))),
                fps,
                config: SPRING_SNAPPY,
              });
              return (
                <div
                  key={item.label}
                  style={{
                    padding: '8px 10px',
                    borderRadius: 7,
                    backgroundColor: TOKENS.canvas,
                    border: `1px solid ${TOKENS.border}`,
                    display: 'flex',
                    alignItems: 'center',
                    gap: 9,
                    opacity: interpolate(rowS, [0, 1], [0, 1]),
                    transform: `translateY(${interpolate(rowS, [0, 1], [10, 0])}px)`,
                  }}
                >
                  <div
                    style={{
                      width: 24,
                      height: 24,
                      borderRadius: 6,
                      backgroundColor: TOKENS.primary,
                      color: TOKENS.primaryFg,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      flexShrink: 0,
                    }}
                  >
                    {item.icon}
                  </div>
                  <span style={{ fontSize: 12, fontWeight: 600, color: TOKENS.foreground }}>
                    {item.label}
                  </span>
                </div>
              );
            })}
          </div>
        </NyCard>

        <div
          style={{
            marginTop: 'auto',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 6,
            fontSize: 11,
            color: TOKENS.mutedFg,
            fontWeight: 500,
          }}
        >
          <Smartphone size={13} />
          <span>Works in airplane mode — Android & iOS</span>
        </div>
      </div>

      <NyBottomNav active="classes" />
    </div>
  );
};
