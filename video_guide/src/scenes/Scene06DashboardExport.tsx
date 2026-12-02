import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import {
  Camera,
  Check,
  Download,
  FileSpreadsheet,
  FileText,
  Grid3X3,
  KeyRound,
  Pencil,
  Printer,
  Trash2,
} from 'lucide-react';
import {
  NyCard,
  NyHeaderBar,
  NyOutlineButton,
  NyOutlineIconButton,
  NyPill,
  NyPrimaryButton,
  NySectionHeader,
  NySlidingSegmentedControl,
} from '../components/AppChrome';
import { TouchCursor } from '../components/TouchCursor';
import { SPRING_GENTLE, SPRING_SNAPPY, SPRING_SMOOTH, countUp, f30, sec } from '../theme/motion';
import { getScene06Cues } from '../theme/sceneCues';
import { TOKENS } from '../theme/tokens';
import type { SceneTiming } from '../types';

const SCORE_BANDS = [
  { band: '<60', count: 2, h: 14 },
  { band: '60–69', count: 3, h: 20 },
  { band: '70–79', count: 6, h: 38 },
  { band: '80–89', count: 12, h: 72 },
  { band: '90–100', count: 9, h: 56 },
];

export const Scene06DashboardExport: React.FC<{
  scene: SceneTiming;
  localFrame: number;
}> = ({ scene, localFrame }) => {
  const { fps } = useVideoConfig();
  const dur = scene.durationInFrames;
  const cues = getScene06Cues(dur, fps);

  const tapDelay = f30(4, fps);
  const showItemAnalysis = localFrame >= cues.itemAnalysisTapFrame + tapDelay;
  const showExportSheet = localFrame >= cues.exportTapFrame + f30(6, fps);
  const exportSaved = localFrame >= cues.savedFrame;

  const kpiDur = sec(0.65, fps);
  const gradedCount = Math.round(countUp(localFrame, f30(4, fps), kpiDur, 0, 32));
  const meanPct = countUp(localFrame, f30(4, fps), kpiDur, 0, 84.5).toFixed(1);
  const passRatePct = countUp(localFrame, f30(4, fps), kpiDur, 0, 90.6).toFixed(1);

  const sheetSlide = showExportSheet
    ? spring({
        frame: Math.max(0, localFrame - (cues.exportTapFrame + f30(6, fps))),
        fps,
        config: SPRING_SMOOTH,
      })
    : 0;

  const savedPop = exportSaved
    ? spring({ frame: Math.max(0, localFrame - cues.savedFrame), fps, config: SPRING_SNAPPY })
    : 0;

  const tapHold = f30(5, fps);

  return (
    <div style={{ flex: 1, display: 'flex', flexDirection: 'column', position: 'relative' }}>
      <div
        style={{
          flex: 1,
          display: 'flex',
          flexDirection: 'column',
          filter: showExportSheet ? `blur(${2.5 * sheetSlide}px)` : 'none',
        }}
      >
        <NyHeaderBar
          title="Midterm Exam"
        subtitle="School Bordered Sheet • No Erasures (0)"
        showBack
        trailing={
          <>
            <NyOutlineIconButton icon={<Pencil size={13} />} />
            <NyOutlineIconButton icon={<Trash2 size={13} color={TOKENS.danger} />} />
          </>
        }
      />

      {/* Top Action Bar + Rolling KPIs + Sliding Segmented Tabs */}
      <div
        style={{
          padding: '11px 14px',
          backgroundColor: TOKENS.bg,
          borderBottom: `1px solid ${TOKENS.border}`,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 10 }}>
          <div style={{ flex: 1 }}>
            <NyPrimaryButton fullWidth small leading={<Camera size={13} />}>
              Scan Papers
            </NyPrimaryButton>
          </div>
          <NyOutlineButton small leading={<KeyRound size={12} />}>
            Key (50)
          </NyOutlineButton>
          <NyOutlineIconButton icon={<Printer size={14} />} />
          <NyOutlineIconButton
            icon={<Download size={14} />}
            pressed={
              localFrame >= cues.exportTapFrame - 1 &&
              localFrame <= cues.exportTapFrame + tapHold
            }
            highlighted={showExportSheet}
          />
        </div>

        <div style={{ display: 'flex', gap: 7, marginBottom: 10 }}>
          {[
            { label: 'Graded', val: `${gradedCount}`, color: TOKENS.foreground },
            { label: 'Mean', val: `${meanPct}%`, color: TOKENS.foreground },
            { label: 'Pass Rate', val: `${passRatePct}%`, color: TOKENS.success },
          ].map((k) => (
            <div
              key={k.label}
              style={{
                flex: 1,
                padding: '8px 9px',
                borderRadius: 7,
                backgroundColor: TOKENS.canvas,
                border: `1px solid ${TOKENS.border}`,
              }}
            >
              <div style={{ fontSize: 10, fontWeight: 600, color: TOKENS.mutedFg }}>
                {k.label}
              </div>
              <div
                style={{
                  fontSize: 16,
                  fontWeight: 800,
                  fontVariantNumeric: 'tabular-nums',
                  color: k.color,
                  marginTop: 2,
                }}
              >
                {k.val}
              </div>
            </div>
          ))}
        </div>

        <NySlidingSegmentedControl
          options={['Grades (32)', 'Item Analysis']}
          prevIndex={0}
          activeIndex={1}
          switchFrame={cues.itemAnalysisTapFrame}
          localFrame={localFrame}
        />
      </div>

      {/* Tab Body */}
      <div
        style={{
          flex: 1,
          backgroundColor: TOKENS.canvas,
          padding: 14,
          display: 'flex',
          flexDirection: 'column',
          gap: 10,
          overflow: 'hidden',
        }}
      >
        {!showItemAnalysis ? (
          <NyCard padding="0">
            {[
              { name: 'Dela Cruz, Juan', score: '47/50', pct: '94.0%' },
              { name: 'Santos, Maria', score: '44/50', pct: '88.0%' },
              { name: 'Reyes, Carlo', score: '40/50', pct: '80.0%' },
              { name: 'Mendoza, Sofia', score: '38/50', pct: '76.0%' },
            ].map((row, idx) => (
              <div
                key={row.name}
                style={{
                  padding: '9px 12px',
                  borderBottom: idx < 3 ? `1px solid ${TOKENS.border}` : 'none',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                }}
              >
                <div>
                  <div style={{ fontSize: 12.5, fontWeight: 600 }}>{row.name}</div>
                  <div style={{ fontSize: 10.5, color: TOKENS.mutedFg, fontVariantNumeric: 'tabular-nums' }}>
                    Score: {row.score}
                  </div>
                </div>
                <NyPill label={row.pct} variant="success" mono />
              </div>
            ))}
          </NyCard>
        ) : (
          <>
            <NyCard padding="12px">
              <NySectionHeader label="Score Distribution" trailing="32 papers" />
              <div
                style={{
                  height: 92,
                  display: 'flex',
                  alignItems: 'flex-end',
                  justifyContent: 'space-between',
                  gap: 10,
                  paddingTop: 10,
                }}
              >
                {SCORE_BANDS.map((b, idx) => {
                  const barS = spring({
                    frame: Math.max(
                      0,
                      localFrame - (cues.itemAnalysisTapFrame + tapDelay + idx * f30(3, fps)),
                    ),
                    fps,
                    config: SPRING_GENTLE,
                  });
                  return (
                    <div
                      key={b.band}
                      style={{
                        flex: 1,
                        display: 'flex',
                        flexDirection: 'column',
                        alignItems: 'center',
                        gap: 4,
                      }}
                    >
                      <span
                        style={{
                          fontSize: 9.5,
                          fontWeight: 700,
                          color: TOKENS.foreground,
                          fontVariantNumeric: 'tabular-nums',
                          opacity: interpolate(barS, [0, 1], [0.2, 1]),
                        }}
                      >
                        {b.count}
                      </span>
                      <div
                        style={{
                          width: '100%',
                          height: Math.max(4, b.h * interpolate(barS, [0, 1], [0.08, 1])),
                          borderRadius: 4,
                          backgroundColor:
                            b.band === '80–89' || b.band === '90–100'
                              ? TOKENS.primary
                              : '#A1A1AA',
                        }}
                      />
                      <span style={{ fontSize: 9, color: TOKENS.mutedFg, fontWeight: 600 }}>
                        {b.band}
                      </span>
                    </div>
                  );
                })}
              </div>
            </NyCard>

            <NyCard padding="12px">
              <NySectionHeader label="Top Most-Missed Questions" />
              {[
                { q: 'Question 14', key: 'C', pct: '43.8%' },
                { q: 'Question 27', key: 'E', pct: '56.3%' },
              ].map((m, idx) => (
                <div
                  key={m.q}
                  style={{
                    padding: '7px 0',
                    borderBottom: idx === 0 ? `1px solid ${TOKENS.border}` : 'none',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: 7 }}>
                    <span style={{ fontSize: 12, fontWeight: 700 }}>{m.q}</span>
                    <NyPill label={`Key ${m.key}`} variant="muted" mono />
                  </div>
                  <NyPill label={`${m.pct} correct`} variant="warning" mono />
                </div>
              ))}
            </NyCard>
          </>
        )}
        </div>
      </div>

      {/* Save & Export Grades Bottom Sheet */}
      {showExportSheet && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            backgroundColor: `rgba(9, 9, 11, ${0.52 * sheetSlide})`,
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
              padding: '16px 14px 24px 14px',
              borderTop: `1px solid ${TOKENS.border}`,
              transform: `translateY(${interpolate(sheetSlide, [0, 1], [300, 0])}px)`,
            }}
          >
            <div style={{ fontSize: 15.5, fontWeight: 700, color: TOKENS.foreground }}>
              Save & Export Grades
            </div>
            <div style={{ fontSize: 11, color: TOKENS.mutedFg, marginTop: 2, marginBottom: 12 }}>
              32 graded paper(s) • Saved locally offline and ready to share.
            </div>

            {[
              {
                title: 'Excel (.xlsx)',
                sub: 'Grades Summary, Student Responses & Item Analysis',
                icon: <FileSpreadsheet size={16} />,
                active: localFrame >= cues.excelTapFrame - f30(3, fps),
              },
              {
                title: 'CSV (.csv)',
                sub: 'UTF-8 spreadsheet CSV (opens cleanly in Excel)',
                icon: <Grid3X3 size={16} />,
                active: false,
              },
              {
                title: 'PDF Report (.pdf)',
                sub: 'Printable Class Grade Report & Most Missed Items',
                icon: <FileText size={16} />,
                active: false,
              },
            ].map((opt) => (
              <div
                key={opt.title}
                style={{
                  padding: '10px 11px',
                  borderRadius: 8,
                  marginBottom: 8,
                  backgroundColor: opt.active ? TOKENS.muted : TOKENS.bg,
                  border: `1.5px solid ${opt.active ? TOKENS.primary : TOKENS.border}`,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 10,
                }}
              >
                <div
                  style={{
                    width: 32,
                    height: 32,
                    borderRadius: 7,
                    backgroundColor: TOKENS.muted,
                    border: `1px solid ${TOKENS.border}`,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    flexShrink: 0,
                  }}
                >
                  {opt.icon}
                </div>
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: 12.5, fontWeight: 700, color: TOKENS.foreground }}>
                    {opt.title}
                  </div>
                  <div style={{ fontSize: 10.5, color: TOKENS.mutedFg }}>{opt.sub}</div>
                </div>
              </div>
            ))}

            {exportSaved && (
              <div
                style={{
                  marginTop: 6,
                  padding: '8px 10px',
                  borderRadius: 7,
                  backgroundColor: TOKENS.successSoft,
                  border: `1px solid ${TOKENS.successBorder}`,
                  color: TOKENS.success,
                  fontSize: 11.5,
                  fontWeight: 700,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 6,
                  opacity: interpolate(savedPop, [0, 1], [0, 1]),
                  transform: `translateY(${interpolate(savedPop, [0, 1], [6, 0])}px)`,
                }}
              >
                <Check size={14} />
                <span>Saved Midterm_Exam.xlsx • Ready to share offline</span>
              </div>
            )}
          </div>
        </div>
      )}

      <TouchCursor
        localFrame={localFrame}
        keyframes={[
          { frame: f30(18, fps), x: 245, y: 246 },
          { frame: cues.itemAnalysisTapFrame, x: 280, y: 246, tap: true },
          { frame: cues.exportTapFrame - f30(12, fps), x: 356, y: 120 },
          { frame: cues.exportTapFrame, x: 356, y: 120, tap: true },
          { frame: cues.excelTapFrame - f30(10, fps), x: 195, y: 500 },
          { frame: cues.excelTapFrame, x: 195, y: 500, tap: true },
        ]}
      />
    </div>
  );
};
