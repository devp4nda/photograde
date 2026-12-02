import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import { ArrowRight, Check } from 'lucide-react';
import {
  NyCard,
  NyHeaderBar,
  NyPrimaryButton,
  NySectionHeader,
  NySlidingSegmentedControl,
} from '../components/AppChrome';
import { TouchCursor, type TouchKeyframe } from '../components/TouchCursor';
import { SPRING_SNAPPY, f30 } from '../theme/motion';
import { getScene03Cues } from '../theme/sceneCues';
import { TOKENS } from '../theme/tokens';
import type { SceneTiming } from '../types';

export const Scene03CreateExam: React.FC<{
  scene: SceneTiming;
  localFrame: number;
}> = ({ scene, localFrame }) => {
  const { fps } = useVideoConfig();
  const dur = scene.durationInFrames;
  const cues = getScene03Cues(dur);

  const scrollY = interpolate(
    localFrame,
    [cues.scrollStart, cues.scrollEnd],
    [0, -198],
    {
      easing: Easing.inOut(Easing.cubic),
      extrapolateLeft: 'clamp',
      extrapolateRight: 'clamp',
    },
  );

  const typingChars = Math.min(12, Math.floor((localFrame / fps) * 18));
  const typedTitle = 'Midterm Exam'.slice(0, typingChars);
  const showCaret = typingChars < 12 && Math.floor((localFrame / fps) * 3) % 2 === 0;

  const sheetSelected = localFrame >= cues.tapSheetMode;
  const erasureStrict = localFrame >= cues.tapNoErasures;

  const sheetPop = sheetSelected
    ? spring({ frame: localFrame - cues.tapSheetMode, fps, config: SPRING_SNAPPY })
    : 0;
  const erasurePop = erasureStrict
    ? spring({ frame: localFrame - cues.tapNoErasures, fps, config: SPRING_SNAPPY })
    : 0;

  const tapHold = f30(5, fps);
  const cursorKeyframes: TouchKeyframe[] = [
    { frame: f30(8, fps), x: 250, y: 180 },
    { frame: cues.tapFiveChoices, x: 286, y: 298, tap: true },
    { frame: cues.tapSheetMode - f30(6, fps), x: 195, y: 215 },
    { frame: cues.tapSheetMode, x: 195, y: 215, tap: true },
    { frame: cues.tapNoErasures - f30(6, fps), x: 195, y: 498 },
    { frame: cues.tapNoErasures, x: 195, y: 498, tap: true },
    { frame: cues.tapContinue - f30(6, fps), x: 195, y: 726 },
    { frame: cues.tapContinue, x: 195, y: 726, tap: true },
  ];

  return (
    <div
      style={{
        flex: 1,
        backgroundColor: TOKENS.canvas,
        display: 'flex',
        flexDirection: 'column',
        position: 'relative',
        overflow: 'hidden',
      }}
    >
      <NyHeaderBar
        title="New Exam"
        subtitle="Multiple-choice configuration (A–D or A–E)"
        showBack
      />

      {/* Scrollable Form Container */}
      <div style={{ flex: 1, overflow: 'hidden', position: 'relative' }}>
        <div
          style={{
            padding: '12px 14px 20px 14px',
            display: 'flex',
            flexDirection: 'column',
            gap: 12,
            transform: `translateY(${scrollY}px)`,
          }}
        >
          {/* Card 1: Exam Details */}
          <NyCard padding="13px">
            <NySectionHeader label="Exam Details" />

            <div style={{ marginTop: 4 }}>
              <div style={{ fontSize: 11, fontWeight: 600, marginBottom: 4 }}>
                Exam Title *
              </div>
              <div
                style={{
                  padding: '8px 10px',
                  borderRadius: 6,
                  border: `1.5px solid ${
                    typingChars < 12 ? TOKENS.primary : TOKENS.border
                  }`,
                  fontSize: 13,
                  fontWeight: 600,
                  minHeight: 18,
                }}
              >
                {typedTitle}
                {showCaret && <span style={{ color: TOKENS.mutedFg }}>|</span>}
              </div>
            </div>

            <div style={{ display: 'flex', gap: 8, marginTop: 10 }}>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 10.5, fontWeight: 600, marginBottom: 4 }}>
                  Items (1–100) *
                </div>
                <div
                  style={{
                    padding: '7px 10px',
                    borderRadius: 6,
                    border: `1px solid ${TOKENS.border}`,
                    fontSize: 13,
                    fontWeight: 700,
                    fontVariantNumeric: 'tabular-nums',
                  }}
                >
                  50
                </div>
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 10.5, fontWeight: 600, marginBottom: 4 }}>
                  Points / Item *
                </div>
                <div
                  style={{
                    padding: '7px 10px',
                    borderRadius: 6,
                    border: `1px solid ${TOKENS.border}`,
                    fontSize: 13,
                    fontWeight: 700,
                    fontVariantNumeric: 'tabular-nums',
                  }}
                >
                  1.0
                </div>
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 10.5, fontWeight: 600, marginBottom: 4 }}>
                  Passing (%) *
                </div>
                <div
                  style={{
                    padding: '7px 10px',
                    borderRadius: 6,
                    border: `1px solid ${TOKENS.border}`,
                    fontSize: 13,
                    fontWeight: 700,
                    fontVariantNumeric: 'tabular-nums',
                  }}
                >
                  75
                </div>
              </div>
            </div>

            {/* Sliding 4 Choices vs 5 Choices Segmented Bar */}
            <div style={{ marginTop: 11 }}>
              <NySlidingSegmentedControl
                options={['4 Choices (A–D)', '5 Choices (A–E)']}
                prevIndex={0}
                activeIndex={1}
                switchFrame={cues.tapFiveChoices}
                localFrame={localFrame}
              />
            </div>
          </NyCard>

          {/* Card 2: Answer Sheet Type */}
          <NyCard padding="13px">
            <NySectionHeader label="Answer Sheet Type" />
            {[
              {
                name: 'School Bordered Sheet',
                sub: 'Recommended • Auto-locks bordered columns (3×20)',
                selected: true,
                colsLine: true,
              },
              {
                name: 'PhotoGrade Printable OMR',
                sub: 'PhotoGrade A4 sheet with 4 black corner markers',
                selected: false,
              },
              {
                name: 'Custom Calibrated Grid',
                sub: '4-corner calibration for borderless sheets',
                selected: false,
              },
              {
                name: 'Free-Sheet Handwritten (OCR)',
                sub: 'Reads handwritten 1. A, 2. B... offline',
                selected: false,
              },
            ].map((item) => {
              const pulseScale = item.selected
                ? 1 + Math.sin(sheetPop * Math.PI) * 0.02
                : 1;
              return (
                <div
                  key={item.name}
                  style={{
                    padding: '9px 10px',
                    borderRadius: 7,
                    border: `${item.selected ? '1.5px' : '1px'} solid ${
                      item.selected ? TOKENS.primary : TOKENS.border
                    }`,
                    backgroundColor: item.selected ? TOKENS.bg : TOKENS.canvas,
                    marginBottom: 7,
                    transform: `scale(${pulseScale})`,
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                    <div
                      style={{
                        width: 15,
                        height: 15,
                        borderRadius: '50%',
                        border: `1.5px solid ${
                          item.selected ? TOKENS.primary : TOKENS.borderStrong
                        }`,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                      }}
                    >
                      {item.selected && (
                        <div
                          style={{
                            width: 8,
                            height: 8,
                            borderRadius: '50%',
                            backgroundColor: TOKENS.primary,
                          }}
                        />
                      )}
                    </div>
                    <div style={{ flex: 1 }}>
                      <div style={{ fontSize: 12, fontWeight: 700, color: TOKENS.foreground }}>
                        {item.name}
                      </div>
                      <div style={{ fontSize: 10, color: TOKENS.mutedFg }}>{item.sub}</div>
                    </div>
                  </div>
                  {item.colsLine && (
                    <div
                      style={{
                        marginTop: 7,
                        paddingTop: 6,
                        borderTop: `1px solid ${TOKENS.border}`,
                        fontSize: 10.5,
                        fontFamily: TOKENS.fontMono,
                        color: TOKENS.foreground,
                      }}
                    >
                      Sheet Columns: 3 &nbsp;|&nbsp; Rows/Column: 20
                    </div>
                  )}
                </div>
              );
            })}
          </NyCard>

          {/* Card 3: Erasure & Cross-Out Rule */}
          <NyCard padding="13px">
            <NySectionHeader label="Erasure & Cross-Out Rule" />
            {[
              {
                title: 'No Erasures Allowed (0)',
                sub: 'Any crossed-out or double-marked item scores 0',
                active: erasureStrict,
              },
              {
                title: 'Allow Specific Number of Erasures',
                sub: 'Set Max Allowed Erasures per Paper',
                active: !erasureStrict,
              },
              {
                title: 'Allow All Erasures (Unlimited)',
                sub: 'Flagged for visual check without auto-penalty',
                active: false,
              },
            ].map((rule) => {
              const pop = rule.active && erasureStrict ? 1 + Math.sin(erasurePop * Math.PI) * 0.02 : 1;
              return (
                <div
                  key={rule.title}
                  style={{
                    padding: '8px 10px',
                    borderRadius: 7,
                    border: `${rule.active ? '1.5px' : '1px'} solid ${
                      rule.active ? TOKENS.primary : TOKENS.border
                    }`,
                    backgroundColor: rule.active ? TOKENS.muted : TOKENS.bg,
                    marginBottom: 6,
                    display: 'flex',
                    alignItems: 'center',
                    gap: 8,
                    transform: `scale(${pop})`,
                  }}
                >
                  <div
                    style={{
                      width: 15,
                      height: 15,
                      borderRadius: '50%',
                      backgroundColor: rule.active ? TOKENS.primary : 'transparent',
                      border: `1.5px solid ${
                        rule.active ? TOKENS.primary : TOKENS.borderStrong
                      }`,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      color: '#FFF',
                      flexShrink: 0,
                    }}
                  >
                    {rule.active && <Check size={10} />}
                  </div>
                  <div>
                    <div style={{ fontSize: 11.5, fontWeight: 700, color: TOKENS.foreground }}>
                      {rule.title}
                    </div>
                    <div style={{ fontSize: 10, color: TOKENS.mutedFg }}>{rule.sub}</div>
                  </div>
                </div>
              );
            })}
          </NyCard>
        </div>
      </div>

      {/* Bottom Primary Button */}
      <div
        style={{
          padding: '10px 14px 18px 14px',
          backgroundColor: TOKENS.bg,
          borderTop: `1px solid ${TOKENS.border}`,
        }}
      >
        <NyPrimaryButton
          fullWidth
          pressed={
            localFrame >= cues.tapContinue - 1 &&
            localFrame <= cues.tapContinue + tapHold
          }
          leading={<ArrowRight size={15} />}
        >
          Continue to Answer Key
        </NyPrimaryButton>
      </div>

      <TouchCursor keyframes={cursorKeyframes} localFrame={localFrame} />
    </div>
  );
};
