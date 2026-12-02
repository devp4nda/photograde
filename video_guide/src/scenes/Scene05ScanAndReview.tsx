import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import {
  Camera,
  Check,
  ChevronDown,
  ChevronLeft,
  EyeOff,
  Flashlight,
  Image,
  Scan,
  TriangleAlert,
  UserPlus,
  Users,
} from 'lucide-react';
import {
  NyCard,
  NyHeaderBar,
  NyOutlineButton,
  NyOutlineIconButton,
  NyPill,
  NyPrimaryButton,
  NySlidingSegmentedControl,
} from '../components/AppChrome';
import { TouchCursor } from '../components/TouchCursor';
import { SPRING_SNAPPY, countUp, f30, sec } from '../theme/motion';
import { getScene05Cues } from '../theme/sceneCues';
import { TOKENS } from '../theme/tokens';
import type { SceneTiming } from '../types';

const SHEET_COL_ITEMS = 10;

export const Scene05ScanAndReview: React.FC<{
  scene: SceneTiming;
  localFrame: number;
}> = ({ scene, localFrame }) => {
  const { fps } = useVideoConfig();
  const dur = scene.durationInFrames;
  const cues = getScene05Cues(dur, fps);

  const isScanPhase = localFrame < cues.splitFrame;
  const isLocked = localFrame >= cues.lockFrame;

  const steadyProgress = interpolate(
    localFrame,
    [cues.lockFrame + f30(6, fps), cues.shutterFrame - f30(4, fps)],
    [0, 1],
    { easing: Easing.out(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
  );

  const flashOpacity = interpolate(
    localFrame,
    [cues.shutterFrame, cues.shutterFrame + f30(3, fps), cues.splitFrame - f30(2, fps)],
    [0, 0.92, 0],
    { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
  );

  // Handheld micro-sway that visibly stabilizes as the phone flattens into lock-on
  const swayWeight = interpolate(
    localFrame,
    [0, cues.lockFrame - f30(10, fps), cues.lockFrame + f30(12, fps)],
    [1, 1, 0],
    { easing: Easing.inOut(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
  );
  const paperTilt =
    swayWeight *
    (interpolate(localFrame, [0, cues.lockFrame], [3.8, 0], { extrapolateRight: 'clamp' }) +
      Math.sin((localFrame / fps) * 4.5) * 1.1);
  const paperShiftX = swayWeight * Math.cos((localFrame / fps) * 3.8) * 3.5;

  // Animated 4 corner lock-on brackets tightening around the bordered sheet
  const bracketTighten = spring({
    frame: Math.max(0, localFrame - (cues.lockFrame - f30(4, fps))),
    fps,
    config: SPRING_SNAPPY,
  });
  const bracketOffset = interpolate(bracketTighten, [0, 1], [12, 0]);

  // Subtle green scanner laser sweep during lock-on
  const laserY = interpolate(
    localFrame,
    [cues.lockFrame, cues.shutterFrame],
    [14, 396],
    { easing: Easing.inOut(Easing.quad), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
  );

  // Review Phase state (driven deterministically from localFrame)
  const rf = Math.max(0, localFrame - cues.splitFrame);
  const reviewSlide = spring({ frame: rf, fps, config: SPRING_SNAPPY });

  const overrideRf = cues.overrideTapFrame - cues.splitFrame;
  const pickerOpenRf = cues.pickerOpenFrame - cues.splitFrame;
  const studentPickedRf = cues.studentPickedFrame - cues.splitFrame;
  const saveFinishRf = cues.saveFinishFrame - cues.splitFrame;

  const q14Fixed = rf >= overrideRf;
  const pickerOpen = rf >= pickerOpenRf && rf < studentPickedRf;
  const studentAssigned = rf >= studentPickedRf;

  const pickerAnim = pickerOpen
    ? spring({ frame: rf - pickerOpenRf, fps, config: SPRING_SNAPPY })
    : 0;

  const animatedPoints = Math.round(
    countUp(rf, overrideRf, sec(0.32, fps), 46, 47),
  );
  const animatedPct = countUp(rf, overrideRf, sec(0.32, fps), 92.0, 94.0).toFixed(1);

  const outlineColor = isLocked ? TOKENS.successBright : TOKENS.warningBright;
  const tapHold = f30(5, fps);

  return isScanPhase ? (
    /* PART A: Live Scan Paper HUD */
    <div
      style={{
        flex: 1,
        backgroundColor: '#18181B',
        position: 'relative',
        display: 'flex',
        flexDirection: 'column',
        justifyContent: 'space-between',
      }}
    >
      {/* Desk + Vector 3x20 School Bordered Sheet */}
      <div
        style={{
          position: 'absolute',
          inset: 0,
          background:
            'radial-gradient(circle at 50% 48%, #3F3F46 0%, #27272A 55%, #18181B 100%)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          paddingTop: 26,
        }}
      >
        <div
          style={{
            position: 'relative',
            width: 318,
            height: 416,
            transform: `translateX(${paperShiftX}px) rotate(${paperTilt}deg)`,
          }}
        >
          {/* Animated Corner Lock-On Brackets */}
          {[
            { top: -6 - bracketOffset, left: -6 - bracketOffset, bt: true, bl: true },
            { top: -6 - bracketOffset, right: -6 - bracketOffset, bt: true, br: true },
            { bottom: -6 - bracketOffset, left: -6 - bracketOffset, bb: true, bl: true },
            { bottom: -6 - bracketOffset, right: -6 - bracketOffset, bb: true, br: true },
          ].map((c, idx) => (
            <div
              key={idx}
              style={{
                position: 'absolute',
                top: c.top,
                bottom: c.bottom,
                left: c.left,
                right: c.right,
                width: 22,
                height: 22,
                borderTop: c.bt ? `3px solid ${outlineColor}` : 'none',
                borderBottom: c.bb ? `3px solid ${outlineColor}` : 'none',
                borderLeft: c.bl ? `3px solid ${outlineColor}` : 'none',
                borderRight: c.br ? `3px solid ${outlineColor}` : 'none',
                borderRadius: 3,
                zIndex: 15,
              }}
            />
          ))}

          <div
            style={{
              width: 318,
              height: 416,
              backgroundColor: '#FAFAFA',
              borderRadius: 6,
              boxShadow: '0 22px 45px rgba(0,0,0,0.6)',
              padding: '18px 14px 16px 14px',
              boxSizing: 'border-box',
              position: 'relative',
              overflow: 'hidden',
            }}
          >
            <div
              style={{
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                marginBottom: 10,
                borderBottom: '1px solid #D4D4D8',
                paddingBottom: 5,
              }}
            >
              <span style={{ fontSize: 9.5, fontWeight: 800, color: '#18181B' }}>
                UNIVERSITY ANSWER SHEET (50 ITEMS)
              </span>
              <span style={{ fontSize: 8.5, fontFamily: TOKENS.fontMono, color: '#71717A' }}>
                BSCS 2A
              </span>
            </div>

            <div style={{ display: 'flex', gap: 8, height: 344 }}>
              {[0, 1, 2].map((col) => (
                <div
                  key={col}
                  style={{
                    flex: 1,
                    border: `2.2px solid ${outlineColor}`,
                    borderRadius: 2,
                    padding: '8px 6px',
                    display: 'flex',
                    flexDirection: 'column',
                    justifyContent: 'space-between',
                    boxShadow: isLocked
                      ? '0 0 14px rgba(74, 222, 128, 0.42)'
                      : '0 0 10px rgba(251, 191, 36, 0.28)',
                  }}
                >
                  {Array.from({ length: SHEET_COL_ITEMS }).map((_, r) => {
                    const q = col * 20 + r + 1;
                    const marked = (col * 3 + r * 2) % 5;
                    const isFlaggedItem = col === 0 && r === 6;
                    return (
                      <div
                        key={q}
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'space-between',
                        }}
                      >
                        <span
                          style={{
                            width: 14,
                            fontSize: 7.5,
                            fontWeight: 700,
                            color: '#52525B',
                            fontVariantNumeric: 'tabular-nums',
                          }}
                        >
                          {q}
                        </span>
                        {[0, 1, 2, 3, 4].map((opt) => (
                          <span
                            key={opt}
                            style={{
                              width: 8,
                              height: 11,
                              borderRadius: 4,
                              border: '1px solid #52525B',
                              backgroundColor: isFlaggedItem
                                ? opt === 2
                                  ? '#A1A1AA'
                                  : 'transparent'
                                : opt === marked
                                  ? '#18181B'
                                  : 'transparent',
                            }}
                          />
                        ))}
                      </div>
                    );
                  })}
                </div>
              ))}
            </div>

            {/* Laser Scan Beam when locked green */}
            {isLocked && localFrame < cues.shutterFrame && (
              <div
                style={{
                  position: 'absolute',
                  left: 10,
                  right: 10,
                  top: laserY,
                  height: 3,
                  background:
                    'linear-gradient(90deg, rgba(74,222,128,0) 0%, #4ADE80 50%, rgba(74,222,128,0) 100%)',
                  boxShadow: '0 0 14px #4ADE80',
                }}
              />
            )}
          </div>
        </div>
      </div>

      {/* Top Floating Matte HUD Chrome */}
      <div style={{ padding: '38px 12px 0 12px', position: 'relative', zIndex: 10 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          <div
            style={{
              width: 34,
              height: 34,
              borderRadius: 8,
              backgroundColor: 'rgba(9,9,11,0.82)',
              border: '1px solid rgba(255,255,255,0.2)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <ChevronLeft size={16} color="#FAFAFA" />
          </div>

          <div
            style={{
              flex: 1,
              padding: '7px 10px',
              borderRadius: 8,
              backgroundColor: 'rgba(9,9,11,0.82)',
              border: '1px solid rgba(255,255,255,0.2)',
              textAlign: 'center',
              fontSize: 11.5,
              fontWeight: 600,
              color: '#FAFAFA',
            }}
          >
            School Bordered Sheet • 3×20 (A–E)
          </div>

          <div
            style={{
              width: 34,
              height: 34,
              borderRadius: 8,
              backgroundColor: 'rgba(9,9,11,0.82)',
              border: '1px solid rgba(255,255,255,0.2)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <Flashlight size={15} color="#FAFAFA" />
          </div>
        </div>

        {/* Guidance + Telemetry Pills */}
        <div
          style={{
            marginTop: 9,
            padding: '9px 11px',
            borderRadius: 8,
            backgroundColor: 'rgba(9,9,11,0.86)',
            backdropFilter: 'blur(6px)',
            border: `1px solid ${
              isLocked ? 'rgba(74,222,128,0.48)' : 'rgba(255,255,255,0.2)'
            }`,
          }}
        >
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              gap: 6,
              fontSize: 12,
              fontWeight: 600,
              color: outlineColor,
            }}
          >
            {isLocked ? <Check size={14} /> : <Scan size={14} />}
            <span>
              {isLocked
                ? 'Holding steady... Auto-capturing sheet!'
                : 'Hold phone slightly flatter over columns'}
            </span>
          </div>

          <div
            style={{
              marginTop: 7,
              display: 'flex',
              justifyContent: 'center',
              gap: 5,
            }}
          >
            {[
              { label: 'COLS 3/3', ok: true },
              { label: 'FLAT', ok: isLocked },
              { label: 'SHARP', ok: true },
              { label: 'LIGHT', ok: true },
            ].map((pill, idx) => {
              const pScale = isLocked
                ? spring({
                    frame: Math.max(0, localFrame - (cues.lockFrame + idx * f30(2, fps))),
                    fps,
                    config: SPRING_SNAPPY,
                  })
                : 1;
              return (
                <span
                  key={pill.label}
                  style={{
                    padding: '2px 7px',
                    borderRadius: 4,
                    fontSize: 9.5,
                    fontWeight: 700,
                    fontFamily: TOKENS.fontMono,
                    transform: `scale(${0.92 + pScale * 0.08})`,
                    backgroundColor: pill.ok
                      ? 'rgba(74,222,128,0.16)'
                      : 'rgba(251,191,36,0.16)',
                    border: `1px solid ${
                      pill.ok
                        ? 'rgba(74,222,128,0.55)'
                        : 'rgba(251,191,36,0.55)'
                    }`,
                    color: pill.ok ? TOKENS.successBright : TOKENS.warningBright,
                  }}
                >
                  {pill.label}
                </span>
              );
            })}
          </div>

          {isLocked && (
            <div
              style={{
                marginTop: 7,
                height: 4,
                borderRadius: 999,
                backgroundColor: 'rgba(255,255,255,0.2)',
                overflow: 'hidden',
              }}
            >
              <div
                style={{
                  height: '100%',
                  width: `${steadyProgress * 100}%`,
                  backgroundColor: TOKENS.successBright,
                }}
              />
            </div>
          )}
        </div>
      </div>

      {/* Bottom Capture Dock */}
      <div
        style={{
          padding: '13px 16px 20px 16px',
          backgroundColor: 'rgba(9,9,11,0.88)',
          borderTop: '1px solid rgba(255,255,255,0.16)',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          position: 'relative',
          zIndex: 10,
        }}
      >
        <div
          style={{
            height: 36,
            padding: '0 12px',
            borderRadius: 7,
            backgroundColor: 'rgba(255,255,255,0.12)',
            border: '1px solid rgba(255,255,255,0.24)',
            display: 'flex',
            alignItems: 'center',
            gap: 6,
            fontSize: 12,
            fontWeight: 600,
            color: '#FAFAFA',
          }}
        >
          <Image size={15} />
          <span>Gallery</span>
        </div>

        <div
          style={{
            width: 62,
            height: 62,
            borderRadius: '50%',
            border: `3.5px solid ${isLocked ? TOKENS.successBright : '#FAFAFA'}`,
            padding: 5,
            boxSizing: 'border-box',
          }}
        >
          <div
            style={{
              width: '100%',
              height: '100%',
              borderRadius: '50%',
              backgroundColor: isLocked ? TOKENS.successBright : '#FAFAFA',
            }}
          />
        </div>

        <div
          style={{
            height: 36,
            padding: '0 10px',
            borderRadius: 7,
            backgroundColor: 'rgba(255,255,255,0.12)',
            border: '1px solid rgba(74,222,128,0.45)',
            display: 'flex',
            alignItems: 'center',
            gap: 5,
            fontSize: 11.5,
            fontWeight: 700,
            color: TOKENS.successBright,
          }}
        >
          <span>Auto</span>
        </div>
      </div>

      {/* Shutter capture flash */}
      {flashOpacity > 0 && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            backgroundColor: '#FFFFFF',
            opacity: flashOpacity,
            zIndex: 35,
          }}
        />
      )}
    </div>
  ) : (
    /* PART B: Review Graded Paper */
    <div
      style={{
        flex: 1,
        display: 'flex',
        flexDirection: 'column',
        position: 'relative',
        opacity: interpolate(reviewSlide, [0, 1], [0.15, 1]),
        transform: `translateY(${interpolate(reviewSlide, [0, 1], [18, 0])}px)`,
      }}
    >
      <NyHeaderBar
        title="Review Graded Paper"
        subtitle="Midterm Exam • School Bordered Sheet"
        showBack
      />

      {/* Compact Zoomable Scan Preview (row 15 clears Hide Markers cleanly) */}
      <div
        style={{
          height: 152,
          backgroundColor: '#18181B',
          position: 'relative',
          display: 'flex',
          alignItems: 'flex-start',
          justifyContent: 'center',
          padding: '8px 14px 28px 14px',
        }}
      >
        <div
          style={{
            width: 280,
            height: 114,
            backgroundColor: '#FAFAFA',
            borderRadius: 4,
            padding: '6px 10px',
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'space-around',
          }}
        >
          {[12, 13, 14, 15].map((q) => {
            const isFlagged = q === 14;
            return (
              <div
                key={q}
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                }}
              >
                <span style={{ fontSize: 10, fontWeight: 700, color: '#52525B', width: 22 }}>
                  {q}.
                </span>
                {['A', 'B', 'C', 'D', 'E'].map((ch, idx) => {
                  const green =
                    (q === 12 && idx === 1) ||
                    (q === 13 && idx === 3) ||
                    (q === 15 && idx === 0) ||
                    (isFlagged && q14Fixed && idx === 2);
                  const amber = isFlagged && !q14Fixed && idx === 2;
                  return (
                    <span
                      key={ch}
                      style={{
                        width: 24,
                        height: 18,
                        borderRadius: 9,
                        border: green
                          ? `2px solid ${TOKENS.success}`
                          : amber
                            ? `2px solid ${TOKENS.warning}`
                            : '1px solid #A1A1AA',
                        backgroundColor: green
                          ? 'rgba(21,128,61,0.16)'
                          : amber
                            ? 'rgba(180,83,9,0.16)'
                            : 'transparent',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        fontSize: 9,
                        fontWeight: 700,
                        color: '#18181B',
                      }}
                    >
                      {ch}
                    </span>
                  );
                })}
              </div>
            );
          })}
        </div>

        <div
          style={{
            position: 'absolute',
            right: 10,
            bottom: 7,
            padding: '4px 8px',
            borderRadius: 6,
            backgroundColor: 'rgba(9,9,11,0.84)',
            border: '1px solid rgba(255,255,255,0.22)',
            color: '#FFFFFF',
            fontSize: 10,
            fontWeight: 600,
            display: 'flex',
            alignItems: 'center',
            gap: 4,
          }}
        >
          <EyeOff size={12} />
          <span>Hide Markers</span>
        </div>
      </div>

      {/* Score + Badges + Student Assignment */}
      <div
        style={{
          padding: '10px 14px',
          backgroundColor: TOKENS.bg,
          borderBottom: `1px solid ${TOKENS.border}`,
          display: 'flex',
          flexDirection: 'column',
          gap: 8,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <div
            style={{
              fontSize: 20,
              fontWeight: 800,
              fontVariantNumeric: 'tabular-nums',
              color: TOKENS.foreground,
            }}
          >
            {animatedPoints} / 50  ({animatedPct}%)
          </div>
          <NyPill label="PASS" variant="success" mono />
        </div>

        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          <NyPill label="0 / 0 Erasures" variant="muted" />
          {!q14Fixed && <NyPill label="1 Needs Review" variant="warning" />}
        </div>

        {/* Assign student picker trigger */}
        <div style={{ display: 'flex', gap: 7, alignItems: 'center' }}>
          <div
            style={{
              flex: 1,
              padding: '8px 10px',
              borderRadius: 6,
              backgroundColor: TOKENS.card,
              border: `1px solid ${
                studentAssigned ? TOKENS.border : TOKENS.warningBorder
              }`,
              display: 'flex',
              alignItems: 'center',
              gap: 7,
            }}
          >
            <Users size={14} color={TOKENS.mutedFg} />
            <span
              style={{
                flex: 1,
                fontSize: 12,
                fontWeight: studentAssigned ? 600 : 400,
                color: studentAssigned ? TOKENS.foreground : TOKENS.mutedFg,
              }}
            >
              {studentAssigned
                ? 'Dela Cruz, Juan (2025-001)'
                : 'Assign student from roster or type name...'}
            </span>
            <ChevronDown size={14} color={TOKENS.mutedFg} />
          </div>
          <NyOutlineIconButton icon={<UserPlus size={14} />} />
        </div>

        {/* Sliding Segmented Filter Bar */}
        <NySlidingSegmentedControl
          compact
          options={[
            'All (50)',
            q14Fixed ? 'Flagged (0)' : 'Flagged (1)',
            'Erasures (0)',
            'Wrong',
          ]}
          prevIndex={1}
          activeIndex={1}
          switchFrame={overrideRf}
          localFrame={rf}
        />
      </div>

      {/* Flagged Question 14 Card */}
      <div style={{ flex: 1, backgroundColor: TOKENS.canvas, padding: 13 }}>
        <NyCard
          padding="12px"
          style={{
            borderColor: q14Fixed ? TOKENS.successBorder : TOKENS.warningBorder,
            backgroundColor: q14Fixed ? TOKENS.bg : TOKENS.warningSoft,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
              <span style={{ fontSize: 13.5, fontWeight: 800 }}>Q14</span>
              <span style={{ fontSize: 11, color: TOKENS.mutedFg }}>• Key: C</span>
            </div>
            <NyPill
              label={q14Fixed ? 'Verified Correct (+1)' : 'Low Confidence'}
              variant={q14Fixed ? 'success' : 'warning'}
            />
          </div>

          <div style={{ display: 'flex', gap: 6 }}>
            {['A', 'B', 'C', 'D', 'E'].map((ch) => {
              const chosen = q14Fixed && ch === 'C';
              return (
                <div
                  key={ch}
                  style={{
                    flex: 1,
                    height: 32,
                    borderRadius: 6,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    fontSize: 12,
                    fontWeight: 700,
                    backgroundColor: chosen ? TOKENS.primary : TOKENS.bg,
                    color: chosen ? TOKENS.primaryFg : TOKENS.foreground,
                    border: `1px solid ${chosen ? TOKENS.primary : TOKENS.border}`,
                  }}
                >
                  {ch}
                </div>
              );
            })}
          </div>

          {!q14Fixed && (
            <div
              style={{
                marginTop: 7,
                display: 'flex',
                alignItems: 'center',
                gap: 5,
                fontSize: 10.5,
                color: TOKENS.warning,
                fontWeight: 600,
              }}
            >
              <TriangleAlert size={13} />
              <span>Light pencil mark — tap C to confirm</span>
            </div>
          )}
        </NyCard>
      </div>

      {/* Blurred Assign Student Bottom Sheet */}
      {pickerOpen && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            backgroundColor: `rgba(9,9,11,${0.54 * pickerAnim})`,
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'flex-end',
            zIndex: 25,
          }}
        >
          <div
            style={{
              backgroundColor: TOKENS.bg,
              borderTopLeftRadius: 14,
              borderTopRightRadius: 14,
              padding: '14px 14px 20px 14px',
              borderTop: `1px solid ${TOKENS.border}`,
              transform: `translateY(${interpolate(pickerAnim, [0, 1], [190, 0])}px)`,
            }}
          >
            <div style={{ fontSize: 14, fontWeight: 700, marginBottom: 10 }}>
              Assign Student
            </div>
            {[
              { name: 'Dela Cruz, Juan', code: '2025-001', active: true },
              { name: 'Santos, Maria', code: '2025-002', active: false },
              { name: 'Reyes, Carlo', code: '2025-003', active: false },
            ].map((st) => (
              <div
                key={st.code}
                style={{
                  padding: '9px 10px',
                  borderRadius: 7,
                  marginBottom: 5,
                  backgroundColor: st.active ? TOKENS.muted : TOKENS.bg,
                  border: `1px solid ${st.active ? TOKENS.primary : TOKENS.border}`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  fontSize: 12.5,
                  fontWeight: 600,
                }}
              >
                <span>{st.name}</span>
                <span style={{ fontSize: 10.5, fontFamily: TOKENS.fontMono, color: TOKENS.mutedFg }}>
                  {st.code}
                </span>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Bottom Save Footer */}
      <div
        style={{
          padding: '10px 14px 18px 14px',
          backgroundColor: TOKENS.bg,
          borderTop: `1px solid ${TOKENS.border}`,
          display: 'flex',
          gap: 8,
        }}
      >
        <div style={{ flex: 1 }}>
          <NyOutlineButton
            fullWidth
            pressed={rf >= saveFinishRf - 1 && rf <= saveFinishRf + tapHold}
          >
            Save & Finish
          </NyOutlineButton>
        </div>
        <div style={{ flex: 1.7 }}>
          <NyPrimaryButton fullWidth leading={<Camera size={14} />}>
            Save & Scan Next
          </NyPrimaryButton>
        </div>
      </div>

      <TouchCursor
        localFrame={localFrame}
        keyframes={[
          { frame: cues.splitFrame + f30(16, fps), x: 195, y: 474 },
          { frame: cues.overrideTapFrame, x: 195, y: 474, tap: true },
          { frame: cues.pickerOpenFrame - f30(4, fps), x: 165, y: 294, tap: true },
          { frame: cues.studentPickedFrame - f30(10, fps), x: 195, y: 632 },
          { frame: cues.studentPickedFrame, x: 195, y: 632, tap: true },
          { frame: cues.saveFinishFrame - f30(10, fps), x: 76, y: 746 },
          { frame: cues.saveFinishFrame, x: 76, y: 746, tap: true },
        ]}
      />
    </div>
  );
};
