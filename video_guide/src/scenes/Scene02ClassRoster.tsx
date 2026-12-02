import React from 'react';
import { Easing, interpolate, spring, useVideoConfig } from 'remotion';
import {
  Check,
  MoreVertical,
  Plus,
  School,
  Upload,
  UserPlus,
  Users,
} from 'lucide-react';
import {
  NyBottomNav,
  NyCard,
  NyHeaderBar,
  NyOutlineButton,
  NyPill,
  NyPrimaryButton,
  NySectionHeader,
  NySlidingSegmentedControl,
  NyThemeButton,
} from '../components/AppChrome';
import { TouchCursor, type TouchKeyframe } from '../components/TouchCursor';
import { SPRING_SNAPPY, SPRING_SMOOTH, f30, sec } from '../theme/motion';
import { getScene02Cues } from '../theme/sceneCues';
import { TOKENS } from '../theme/tokens';
import type { SceneTiming } from '../types';

const ROSTER = [
  { name: 'Dela Cruz, Juan', code: '2025-001' },
  { name: 'Mendoza, Sofia', code: '2025-002' },
  { name: 'Reyes, Carlo', code: '2025-003' },
  { name: 'Santos, Maria', code: '2025-004' },
  { name: 'Villanueva, Paolo', code: '2025-005' },
];

export const Scene02ClassRoster: React.FC<{
  scene: SceneTiming;
  localFrame: number;
}> = ({ scene, localFrame }) => {
  const { fps } = useVideoConfig();
  const dur = scene.durationInFrames;
  const cues = getScene02Cues(dur, fps);

  const modalEnterOffset = f30(5, fps);
  const classReadyOffset = f30(4, fps);
  const studentsReadyOffset = f30(4, fps);
  const slideDur = sec(0.32, fps);

  const isDetailScreen = localFrame >= cues.enterClassDetail;
  const isModalOpen =
    localFrame >= cues.tapNewClass + modalEnterOffset &&
    localFrame < cues.saveModal + classReadyOffset;
  const isClassCreated = localFrame >= cues.saveModal + classReadyOffset;
  const isStudentsTab = localFrame >= cues.tapStudentsTab + studentsReadyOffset;
  const isRosterImported = localFrame >= cues.rosterLoadedAt;

  const modalProgress = isModalOpen
    ? spring({
        frame: localFrame - (cues.tapNewClass + modalEnterOffset),
        fps,
        config: SPRING_SNAPPY,
      })
    : 0;

  const slideDetail = isDetailScreen
    ? interpolate(
        localFrame,
        [cues.enterClassDetail, cues.enterClassDetail + slideDur],
        [390, 0],
        {
          easing: Easing.out(Easing.cubic),
          extrapolateLeft: 'clamp',
          extrapolateRight: 'clamp',
        },
      )
    : 390;

  const prevSlideOffset = isDetailScreen
    ? interpolate(
        localFrame,
        [cues.enterClassDetail, cues.enterClassDetail + slideDur],
        [0, -78],
        {
          easing: Easing.out(Easing.cubic),
          extrapolateLeft: 'clamp',
          extrapolateRight: 'clamp',
        },
      )
    : 0;

  const typedChars = isModalOpen
    ? Math.min(
        7,
        Math.floor(
          ((localFrame - (cues.tapNewClass + f30(12, fps))) / fps) * 14,
        ),
      )
    : 7;
  const typedClassName = 'BSCS 2A'.slice(0, Math.max(0, typedChars));
  const showCaret = isModalOpen && typedChars < 7 && Math.floor((localFrame / fps) * 3) % 2 === 0;

  const classPop = isClassCreated
    ? spring({
        frame: localFrame - (cues.saveModal + classReadyOffset),
        fps,
        config: SPRING_SMOOTH,
      })
    : 0;

  const tapHold = f30(5, fps);
  const cursorKeyframes: TouchKeyframe[] = [
    { frame: sec(0.55, fps), x: 260, y: 120 },
    { frame: cues.tapNewClass, x: 332, y: 26, tap: true },
    { frame: cues.saveModal - f30(8, fps), x: 292, y: 452 },
    { frame: cues.saveModal, x: 292, y: 452, tap: true },
    { frame: cues.tapStudentsTab - f30(10, fps), x: 282, y: 74 },
    { frame: cues.tapStudentsTab, x: 282, y: 74, tap: true },
    { frame: cues.tapImportCsv - f30(12, fps), x: 108, y: 118 },
    { frame: cues.tapImportCsv, x: 108, y: 118, tap: true },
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
      {/* Screen A: Classes Home */}
      <div
        style={{
          position: 'absolute',
          inset: 0,
          display: 'flex',
          flexDirection: 'column',
          filter: isModalOpen ? `blur(${2.4 * modalProgress}px)` : 'none',
          transform: `translateX(${prevSlideOffset}px) scale(${isDetailScreen ? interpolate(localFrame, [cues.enterClassDetail, cues.enterClassDetail + slideDur], [1, 0.96], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }) : 1})`,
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
              <NyPrimaryButton
                small
                pressed={
                  localFrame >= cues.tapNewClass - 1 &&
                  localFrame <= cues.tapNewClass + tapHold
                }
              >
                + New Class
              </NyPrimaryButton>
            </>
          }
        />

        <div style={{ flex: 1, padding: '14px', display: 'flex', flexDirection: 'column', gap: 10 }}>
          <NySectionHeader
            label={isClassCreated ? 'Classes (1)' : 'Classes (0)'}
            trailing="2026–2027"
          />

          {isClassCreated ? (
            <div
              style={{
                opacity: interpolate(classPop, [0, 1], [0, 1]),
                transform: `translateY(${interpolate(classPop, [0, 1], [12, 0])}px)`,
              }}
            >
              <NyCard padding="13px" highlighted>
                <div style={{ display: 'flex', alignItems: 'center', gap: 11 }}>
                  <div
                    style={{
                      width: 38,
                      height: 38,
                      borderRadius: 7,
                      backgroundColor: TOKENS.primary,
                      color: TOKENS.primaryFg,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      flexShrink: 0,
                    }}
                  >
                    <School size={18} />
                  </div>
                  <div style={{ flex: 1 }}>
                    <div style={{ fontSize: 14.5, fontWeight: 700, color: TOKENS.foreground }}>
                      BSCS 2A
                    </div>
                    <div style={{ fontSize: 11.5, color: TOKENS.mutedFg, marginTop: 1 }}>
                      Data Structures • 2026–2027
                    </div>
                  </div>
                  <MoreVertical size={15} color={TOKENS.mutedFg} />
                </div>
                <div style={{ display: 'flex', gap: 6, marginTop: 10 }}>
                  <NyPill label="0 Students" />
                  <NyPill label="0 Exams" />
                </div>
              </NyCard>
            </div>
          ) : (
            <div
              style={{
                flex: 1,
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                justifyContent: 'center',
                paddingBottom: 40,
                gap: 8,
                color: TOKENS.mutedFg,
              }}
            >
              <div
                style={{
                  width: 48,
                  height: 48,
                  borderRadius: 10,
                  backgroundColor: TOKENS.muted,
                  border: `1px solid ${TOKENS.border}`,
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <School size={22} />
              </div>
              <div style={{ fontSize: 14.5, fontWeight: 700, color: TOKENS.foreground }}>
                Create your first class
              </div>
              <div style={{ fontSize: 11.5, textAlign: 'center', maxWidth: 240 }}>
                Organize your exams, student rosters, and offline gradebooks.
              </div>
            </div>
          )}
        </div>

        <NyBottomNav active="classes" />
      </div>

      {/* Blurred New Class Modal */}
      {isModalOpen && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            backgroundColor: `rgba(9, 9, 11, ${0.52 * modalProgress})`,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            padding: 18,
            zIndex: 20,
          }}
        >
          <div
            style={{
              width: '100%',
              backgroundColor: TOKENS.bg,
              borderRadius: 10,
              border: `1px solid ${TOKENS.border}`,
              padding: 16,
              boxShadow: '0 22px 50px rgba(0,0,0,0.28)',
              transform: `scale(${interpolate(modalProgress, [0, 1], [0.93, 1])})`,
            }}
          >
            <div style={{ fontSize: 15, fontWeight: 700, color: TOKENS.foreground }}>
              New Class / Section
            </div>
            <div style={{ fontSize: 11.5, color: TOKENS.mutedFg, marginTop: 2 }}>
              Keep sections separated cleanly offline.
            </div>

            <div style={{ marginTop: 12, display: 'flex', flexDirection: 'column', gap: 10 }}>
              <div>
                <div style={{ fontSize: 11, fontWeight: 600, color: TOKENS.foreground, marginBottom: 4 }}>
                  Class / Section Name *
                </div>
                <div
                  style={{
                    padding: '8px 10px',
                    borderRadius: 6,
                    border: `1.5px solid ${TOKENS.primary}`,
                    fontSize: 13,
                    fontWeight: 600,
                    color: TOKENS.foreground,
                    minHeight: 19,
                  }}
                >
                  {typedClassName || ' '}
                  {showCaret && <span style={{ color: TOKENS.mutedFg }}>|</span>}
                </div>
              </div>
              <div>
                <div style={{ fontSize: 11, fontWeight: 600, color: TOKENS.mutedFg, marginBottom: 4 }}>
                  Subject (optional)
                </div>
                <div
                  style={{
                    padding: '8px 10px',
                    borderRadius: 6,
                    border: `1px solid ${TOKENS.border}`,
                    fontSize: 12.5,
                    color: TOKENS.foreground,
                  }}
                >
                  Data Structures
                </div>
              </div>
              <div>
                <div style={{ fontSize: 11, fontWeight: 600, color: TOKENS.mutedFg, marginBottom: 4 }}>
                  School Year / Term (optional)
                </div>
                <div
                  style={{
                    padding: '8px 10px',
                    borderRadius: 6,
                    border: `1px solid ${TOKENS.border}`,
                    fontSize: 12.5,
                    color: TOKENS.foreground,
                  }}
                >
                  2026–2027
                </div>
              </div>
            </div>

            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 14 }}>
              <NyOutlineButton small>Cancel</NyOutlineButton>
              <NyPrimaryButton
                small
                pressed={
                  localFrame >= cues.saveModal - 1 &&
                  localFrame <= cues.saveModal + tapHold
                }
              >
                Save Class
              </NyPrimaryButton>
            </div>
          </div>
        </div>
      )}

      {/* Screen B: Class Detail -> Students Roster */}
      {isDetailScreen && (
        <div
          style={{
            position: 'absolute',
            inset: 0,
            backgroundColor: TOKENS.canvas,
            display: 'flex',
            flexDirection: 'column',
            transform: `translateX(${slideDetail}px)`,
            boxShadow: '-12px 0 32px rgba(0,0,0,0.18)',
            zIndex: 15,
          }}
        >
          <NyHeaderBar
            title="BSCS 2A"
            subtitle="Data Structures • 2026–2027"
            showBack
            trailing={
              <NyPrimaryButton small leading={<Plus size={13} />}>
                New Exam
              </NyPrimaryButton>
            }
          />

          <div
            style={{
              padding: '10px 14px 10px 14px',
              backgroundColor: TOKENS.bg,
              borderBottom: `1px solid ${TOKENS.border}`,
              display: 'flex',
              flexDirection: 'column',
              gap: 9,
            }}
          >
            {/* Spring Sliding Segmented Bar: Exams vs Students */}
            <NySlidingSegmentedControl
              options={['Exams', 'Students']}
              prevIndex={0}
              activeIndex={1}
              switchFrame={cues.tapStudentsTab}
              localFrame={localFrame}
            />

            {isStudentsTab && (
              <div style={{ display: 'flex', gap: 8 }}>
                <div style={{ flex: 1 }}>
                  <NyOutlineButton
                    small
                    fullWidth
                    pressed={
                      localFrame >= cues.tapImportCsv - 1 &&
                      localFrame <= cues.tapImportCsv + tapHold
                    }
                    leading={<Upload size={13} />}
                  >
                    Import CSV/XLSX
                  </NyOutlineButton>
                </div>
                <div style={{ flex: 1 }}>
                  <NyOutlineButton small fullWidth leading={<UserPlus size={13} />}>
                    Add Student
                  </NyOutlineButton>
                </div>
              </div>
            )}
          </div>

          <div style={{ flex: 1, padding: '12px 14px', overflow: 'hidden' }}>
            {!isStudentsTab ? (
              <div
                style={{
                  paddingTop: 70,
                  textAlign: 'center',
                  color: TOKENS.mutedFg,
                  fontSize: 12,
                }}
              >
                No exams yet — add students or create an exam
              </div>
            ) : !isRosterImported ? (
              <div
                style={{
                  paddingTop: 55,
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  gap: 8,
                  color: TOKENS.mutedFg,
                }}
              >
                <Users size={26} />
                <div style={{ fontSize: 13.5, fontWeight: 700, color: TOKENS.foreground }}>
                  No students in roster
                </div>
                <div style={{ fontSize: 11.5 }}>Import a .csv or .xlsx roster offline</div>
              </div>
            ) : (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                <div
                  style={{
                    padding: '7px 10px',
                    borderRadius: 7,
                    backgroundColor: TOKENS.successSoft,
                    border: `1px solid ${TOKENS.successBorder}`,
                    display: 'flex',
                    alignItems: 'center',
                    gap: 6,
                    fontSize: 11.5,
                    fontWeight: 600,
                    color: TOKENS.success,
                  }}
                >
                  <Check size={14} />
                  <span>Imported 32 students from BSCS2A_roster.csv</span>
                </div>

                <NySectionHeader label="Roster (32)" trailing="SORTED A–Z" />

                {ROSTER.map((st, idx) => {
                  const rowAppear = spring({
                    frame: Math.max(
                      0,
                      localFrame - (cues.rosterLoadedAt + idx * f30(3, fps)),
                    ),
                    fps,
                    config: SPRING_SNAPPY,
                  });
                  return (
                    <div
                      key={st.code}
                      style={{
                        opacity: interpolate(rowAppear, [0, 1], [0, 1]),
                        transform: `translateY(${interpolate(rowAppear, [0, 1], [10, 0])}px)`,
                      }}
                    >
                      <NyCard padding="9px 11px">
                        <div
                          style={{
                            display: 'flex',
                            alignItems: 'center',
                            justifyContent: 'space-between',
                          }}
                        >
                          <div>
                            <div style={{ fontSize: 12.5, fontWeight: 700, color: TOKENS.foreground }}>
                              {st.name}
                            </div>
                            <div
                              style={{
                                fontSize: 10.5,
                                fontFamily: TOKENS.fontMono,
                                color: TOKENS.mutedFg,
                              }}
                            >
                              ID: {st.code}
                            </div>
                          </div>
                          <NyPill label="Roster" />
                        </div>
                      </NyCard>
                    </div>
                  );
                })}
              </div>
            )}
          </div>
        </div>
      )}

      <TouchCursor keyframes={cursorKeyframes} localFrame={localFrame} />
    </div>
  );
};
