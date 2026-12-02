import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import { Check, FileText, Plus, SlidersHorizontal, Upload } from 'lucide-react';
import {
  NyHeaderBar,
  NyOutlineButton,
  NyOutlineIconButton,
  NyPill,
  NyPrimaryButton,
} from '../components/AppChrome';
import { TouchCursor, type TouchKeyframe } from '../components/TouchCursor';
import { SPRING_SNAPPY, f30, sec } from '../theme/motion';
import { getScene04Cues } from '../theme/sceneCues';
import { TOKENS } from '../theme/tokens';
import type { SceneTiming } from '../types';

const SAMPLE_KEY = [
  { q: 1, ans: 'A', pts: '1 pt' },
  { q: 2, ans: 'C', pts: '1 pt' },
  { q: 3, ans: 'E', pts: '1 pt' },
  { q: 4, ans: 'B', pts: '1 pt' },
  { q: 5, ans: 'D', pts: '2 pts' },
  { q: 6, ans: 'A', pts: '1 pt' },
  { q: 7, ans: 'E', pts: '1 pt' },
  { q: 8, ans: 'C', pts: '1 pt' },
];

export const Scene04AnswerKey: React.FC<{
  scene: SceneTiming;
  localFrame: number;
}> = ({ scene, localFrame }) => {
  const { fps } = useVideoConfig();
  const dur = scene.durationInFrames;
  const cues = getScene04Cues(dur, fps);

  const showPicker =
    localFrame >= cues.tapUploadKey + f30(4, fps) &&
    localFrame < cues.populatedAt;
  const isImported = localFrame >= cues.populatedAt;

  const pickerAnim = showPicker
    ? spring({
        frame: localFrame - (cues.tapUploadKey + f30(4, fps)),
        fps,
        config: SPRING_SNAPPY,
      })
    : 0;

  const bannerPop = isImported
    ? spring({ frame: localFrame - cues.populatedAt, fps, config: SPRING_SNAPPY })
    : 0;
  const bannerSheen = isImported
    ? interpolate(
        localFrame,
        [cues.populatedAt, cues.populatedAt + sec(0.75, fps)],
        [-0.3, 1.4],
        { easing: Easing.inOut(Easing.cubic), extrapolateLeft: 'clamp', extrapolateRight: 'clamp' },
      )
    : -0.3;

  const tapHold = f30(5, fps);
  const cursorKeyframes: TouchKeyframe[] = [
    { frame: f30(6, fps), x: 240, y: 120 },
    { frame: cues.tapUploadKey, x: 325, y: 82, tap: true },
    { frame: cues.pickFileAt - f30(8, fps), x: 195, y: 295 },
    { frame: cues.pickFileAt, x: 195, y: 295, tap: true },
    { frame: cues.tapSaveKey - f30(10, fps), x: 195, y: 724 },
    { frame: cues.tapSaveKey, x: 195, y: 724, tap: true },
  ];

  const formats = ['.docx', '.pdf', '.xlsx', '.csv', '.md'];

  return (
    <div
      style={{
        flex: 1,
        backgroundColor: TOKENS.bg,
        display: 'flex',
        flexDirection: 'column',
        position: 'relative',
        overflow: 'hidden',
      }}
    >
      <NyHeaderBar
        title="Answer Key (A–E)"
        subtitle="Midterm Exam • 50 items (51 pts)"
        showBack
        trailing={
          <>
            <NyOutlineIconButton icon={<SlidersHorizontal size={14} />} />
            <NyOutlineIconButton icon={<Plus size={14} />} />
          </>
        }
      />

      {/* Offline 5-Format Import Header Bar */}
      <div
        style={{
          padding: '11px 14px',
          borderBottom: `1px solid ${TOKENS.border}`,
          backgroundColor: TOKENS.bg,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 10 }}>
          <div>
            <div style={{ fontSize: 12.5, fontWeight: 700, color: TOKENS.foreground }}>
              Offline 5-Format Import
            </div>
            <div style={{ fontSize: 11, color: TOKENS.mutedFg, marginTop: 1 }}>
              DOCX, PDF, CSV, Excel, or Markdown (A–E)
            </div>
          </div>
          <NyOutlineButton
            small
            pressed={
              localFrame >= cues.tapUploadKey - 1 &&
              localFrame <= cues.tapUploadKey + tapHold
            }
            leading={<Upload size={13} />}
          >
            Upload Key
          </NyOutlineButton>
        </div>

        {/* 5 supported format pills */}
        <div style={{ display: 'flex', gap: 5, marginTop: 8, flexWrap: 'wrap' }}>
          {formats.map((ext, idx) => {
            const pPop = spring({
              frame: Math.max(0, localFrame - idx * f30(2, fps)),
              fps,
              config: SPRING_SNAPPY,
            });
            return (
              <div
                key={ext}
                style={{
                  transform: `scale(${interpolate(pPop, [0, 1], [0.85, 1])})`,
                  opacity: interpolate(pPop, [0, 1], [0.4, 1]),
                }}
              >
                <NyPill
                  label={ext}
                  mono
                  variant={isImported && ext === '.docx' ? 'dark' : 'muted'}
                />
              </div>
            );
          })}
        </div>

        {isImported && (
          <div
            style={{
              marginTop: 8,
              padding: '6px 10px',
              borderRadius: 6,
              backgroundColor: TOKENS.successSoft,
              border: `1px solid ${TOKENS.successBorder}`,
              display: 'flex',
              alignItems: 'center',
              gap: 6,
              fontSize: 11,
              fontWeight: 600,
              color: TOKENS.success,
              opacity: interpolate(bannerPop, [0, 1], [0, 1]),
              transform: `translateY(${interpolate(bannerPop, [0, 1], [6, 0])}px)`,
              position: 'relative',
              overflow: 'hidden',
            }}
          >
            {bannerSheen > -0.2 && bannerSheen < 1.3 && (
              <div
                style={{
                  position: 'absolute',
                  inset: 0,
                  background: `linear-gradient(105deg, transparent ${(bannerSheen - 0.16) * 100}%, rgba(21,128,61,0.16) ${bannerSheen * 100}%, transparent ${(bannerSheen + 0.16) * 100}%)`,
                }}
              />
            )}
            <Check size={13} />
            <span>Loaded Midterm_Key.docx (50 A–E items)</span>
          </div>
        )}
      </div>

      {/* Table Header */}
      <div
        style={{
          padding: '7px 14px',
          backgroundColor: TOKENS.canvas,
          borderBottom: `1px solid ${TOKENS.border}`,
          display: 'flex',
          alignItems: 'center',
          fontSize: 10,
          fontWeight: 700,
          color: TOKENS.mutedFg,
          letterSpacing: '0.06em',
        }}
      >
        <span style={{ width: 32 }}>Q#</span>
        <span style={{ flex: 1 }}>ANSWER</span>
        <span>WEIGHT</span>
      </div>

      {/* Answer Rows */}
      <div style={{ flex: 1, overflow: 'hidden' }}>
        {SAMPLE_KEY.map((row, idx) => {
          const rowWave = isImported
            ? spring({
                frame: Math.max(0, localFrame - (cues.populatedAt + idx * f30(2, fps))),
                fps,
                config: SPRING_SNAPPY,
              })
            : 0;
          return (
            <div
              key={row.q}
              style={{
                padding: '7px 14px',
                borderBottom: `1px solid ${TOKENS.border}`,
                display: 'flex',
                alignItems: 'center',
                gap: 6,
              }}
            >
              <span
                style={{
                  width: 26,
                  fontSize: 12,
                  fontWeight: 700,
                  color: TOKENS.mutedFg,
                  fontVariantNumeric: 'tabular-nums',
                }}
              >
                {row.q}.
              </span>

              <div style={{ flex: 1, display: 'flex', gap: 5 }}>
                {['A', 'B', 'C', 'D', 'E'].map((ch) => {
                  const active = isImported && row.ans === ch;
                  return (
                    <div
                      key={ch}
                      style={{
                        width: 30,
                        height: 27,
                        borderRadius: 6,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        fontSize: 11.5,
                        fontWeight: 700,
                        backgroundColor: active ? TOKENS.primary : TOKENS.bg,
                        color: active ? TOKENS.primaryFg : TOKENS.foreground,
                        border: `1px solid ${active ? TOKENS.primary : TOKENS.border}`,
                        transform: active
                          ? `scale(${interpolate(rowWave, [0, 1], [0.78, 1])})`
                          : 'scale(1)',
                      }}
                    >
                      {ch}
                    </div>
                  );
                })}
              </div>

              <div
                style={{
                  padding: '4px 8px',
                  borderRadius: 5,
                  backgroundColor:
                    row.pts !== '1 pt' ? 'rgba(24,24,27,0.1)' : TOKENS.muted,
                  border: `1px solid ${TOKENS.border}`,
                  fontSize: 10.5,
                  fontWeight: 700,
                  fontVariantNumeric: 'tabular-nums',
                }}
              >
                {row.pts}
              </div>
            </div>
          );
        })}
      </div>

      {/* Bottom Save Button */}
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
            localFrame >= cues.tapSaveKey - 1 &&
            localFrame <= cues.tapSaveKey + tapHold
          }
          leading={<Check size={15} />}
        >
          Save Answer Key (50 items)
        </NyPrimaryButton>
      </div>

      {/* Simulated Device File Picker Sheet */}
      {showPicker && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            backgroundColor: `rgba(9,9,11, ${0.52 * pickerAnim})`,
            display: 'flex',
            flexDirection: 'column',
            justifyContent: 'center',
            padding: 18,
            zIndex: 20,
          }}
        >
          <div
            style={{
              backgroundColor: TOKENS.bg,
              borderRadius: 10,
              border: `1px solid ${TOKENS.border}`,
              padding: 14,
              boxShadow: '0 20px 44px rgba(0,0,0,0.28)',
              transform: `scale(${interpolate(pickerAnim, [0, 1], [0.93, 1])})`,
            }}
          >
            <div style={{ fontSize: 13.5, fontWeight: 700, marginBottom: 8 }}>
              Choose Answer Key File
            </div>
            {[
              { name: 'Midterm_Key.docx', size: '18 KB • Word Document', highlight: true },
              { name: 'Midterm_Key.pdf', size: '42 KB • Text PDF', highlight: false },
              { name: 'Midterm_Key.xlsx', size: '12 KB • Excel Sheet', highlight: false },
            ].map((f) => (
              <div
                key={f.name}
                style={{
                  padding: '9px 10px',
                  borderRadius: 7,
                  border: `1.5px solid ${f.highlight ? TOKENS.primary : TOKENS.border}`,
                  backgroundColor: f.highlight ? TOKENS.muted : TOKENS.bg,
                  marginBottom: 6,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 9,
                }}
              >
                <FileText size={16} />
                <div>
                  <div style={{ fontSize: 12, fontWeight: 700 }}>{f.name}</div>
                  <div style={{ fontSize: 10.5, color: TOKENS.mutedFg }}>{f.size}</div>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      <TouchCursor keyframes={cursorKeyframes} localFrame={localFrame} />
    </div>
  );
};
