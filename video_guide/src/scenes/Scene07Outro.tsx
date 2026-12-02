import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import { CheckCircle2, ShieldCheck } from 'lucide-react';
import { SPRING_SNAPPY, SPRING_SMOOTH, f30, sec } from '../theme/motion';
import { TOKENS } from '../theme/tokens';

const SUMMARY_STEPS = [
  { num: '1', title: 'Create Class & Import Roster', sub: 'CSV or multi-sheet XLSX' },
  { num: '2', title: 'Configure Exam & Erasure Rules', sub: 'A–D / A–E, 1–100 items' },
  { num: '3', title: 'Upload or Tap Answer Key', sub: 'DOCX, PDF, XLSX, CSV, MD' },
  { num: '4', title: 'Auto-Capture & Review Flagged Items', sub: 'Live green border lock-on' },
  { num: '5', title: 'Export Offline Reports', sub: 'Excel, CSV & printable PDF' },
];

export const Scene07Outro: React.FC<{ localFrame: number }> = ({ localFrame }) => {
  const { fps } = useVideoConfig();

  const cardEnter = spring({
    frame: Math.max(0, localFrame - f30(3, fps)),
    fps,
    config: SPRING_SMOOTH,
  });

  const sheen = interpolate(localFrame, [sec(0.5, fps), sec(1.6, fps)], [-0.4, 1.5], {
    easing: Easing.inOut(Easing.cubic),
    extrapolateLeft: 'clamp',
    extrapolateRight: 'clamp',
  });

  return (
    <div
      style={{
        width: 820,
        borderRadius: 24,
        backgroundColor: '#18181B',
        border: `1.5px solid ${TOKENS.studioBorderStrong}`,
        padding: '38px 36px',
        boxShadow: '0 32px 84px rgba(0,0,0,0.65)',
        opacity: interpolate(cardEnter, [0, 1], [0, 1]),
        transform: `translateY(${interpolate(cardEnter, [0, 1], [28, 0])}px) scale(${interpolate(cardEnter, [0, 1], [0.94, 1])})`,
        position: 'relative',
        overflow: 'hidden',
      }}
    >
      {sheen > -0.3 && sheen < 1.4 && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            background: `linear-gradient(115deg, transparent ${(sheen - 0.16) * 100}%, rgba(255,255,255,0.06) ${sheen * 100}%, transparent ${(sheen + 0.16) * 100}%)`,
            pointerEvents: 'none',
          }}
        />
      )}

      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          marginBottom: 24,
          paddingBottom: 18,
          borderBottom: `1px solid ${TOKENS.studioBorder}`,
        }}
      >
        <div>
          <div style={{ fontSize: 30, fontWeight: 800, color: '#FAFAFA', letterSpacing: '-0.02em' }}>
            5-Step Quick-Start Recap
          </div>
          <div style={{ fontSize: 19, color: TOKENS.studioMuted, marginTop: 4 }}>
            No internet or cloud uploads required
          </div>
        </div>
        <div
          style={{
            display: 'inline-flex',
            alignItems: 'center',
            gap: 8,
            padding: '9px 14px',
            borderRadius: 10,
            backgroundColor: 'rgba(74, 222, 128, 0.14)',
            border: '1px solid rgba(74, 222, 128, 0.45)',
            boxShadow: '0 0 20px rgba(74, 222, 128, 0.18)',
            color: TOKENS.successBright,
            fontSize: 16,
            fontWeight: 700,
            fontFamily: TOKENS.fontMono,
          }}
        >
          <ShieldCheck size={20} />
          <span>OFFLINE</span>
        </div>
      </div>

      <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
        {SUMMARY_STEPS.map((st, idx) => {
          const rowPop = spring({
            frame: Math.max(0, localFrame - (f30(5, fps) + idx * f30(5, fps))),
            fps,
            config: SPRING_SNAPPY,
          });
          return (
            <div
              key={st.num}
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 16,
                padding: '15px 18px',
                borderRadius: 14,
                backgroundColor: '#09090B',
                border: `1px solid ${TOKENS.studioBorder}`,
                opacity: interpolate(rowPop, [0, 1], [0, 1]),
                transform: `translateX(${interpolate(rowPop, [0, 1], [-18, 0])}px)`,
              }}
            >
              <div
                style={{
                  width: 40,
                  height: 40,
                  borderRadius: 10,
                  backgroundColor: '#FAFAFA',
                  color: '#09090B',
                  fontSize: 20,
                  fontWeight: 800,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  fontVariantNumeric: 'tabular-nums',
                  flexShrink: 0,
                }}
              >
                {st.num}
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 23, fontWeight: 700, color: '#FAFAFA' }}>
                  {st.title}
                </div>
                <div style={{ fontSize: 18, color: TOKENS.studioMuted, marginTop: 2 }}>
                  {st.sub}
                </div>
              </div>
              <CheckCircle2 size={26} color={TOKENS.successBright} />
            </div>
          );
        })}
      </div>
    </div>
  );
};
