import React from 'react';
import { Audio, Easing, Sequence, Series, interpolate, staticFile, useVideoConfig } from 'remotion';
import { StudioStage } from './components/StudioLayout';
import { Scene01Hook } from './scenes/Scene01Hook';
import { Scene02ClassRoster } from './scenes/Scene02ClassRoster';
import { Scene03CreateExam } from './scenes/Scene03CreateExam';
import { Scene04AnswerKey } from './scenes/Scene04AnswerKey';
import { Scene05ScanAndReview } from './scenes/Scene05ScanAndReview';
import { Scene06DashboardExport } from './scenes/Scene06DashboardExport';
import { Scene07Outro } from './scenes/Scene07Outro';
import { sec } from './theme/motion';
import {
  getScene01Cues,
  getScene02Cues,
  getScene03Cues,
  getScene04Cues,
  getScene05Cues,
  getScene06Cues,
} from './theme/sceneCues';
import type { GuideTimings, SceneTiming } from './types';

type PhoneSceneRenderer = React.FC<{ scene: SceneTiming; localFrame: number }>;

const PHONE_SCENES: Record<string, PhoneSceneRenderer> = {
  '01_hook': Scene01Hook,
  '02_class_roster': Scene02ClassRoster,
  '03_create_exam': Scene03CreateExam,
  '04_answer_key': Scene04AnswerKey,
  '05_scan_review': Scene05ScanAndReview,
  '06_dashboard_export': Scene06DashboardExport,
};

interface SfxEvent {
  atFrame: number;
  file: string;
  volume: number;
}

const getSceneSfxEvents = (scene: SceneTiming, fps: number): SfxEvent[] => {
  const dur = scene.durationInFrames;
  switch (scene.id) {
    case '01_hook': {
      const c = getScene01Cues(fps);
      return [{ atFrame: c.checkPopAt, file: 'sfx/success.wav', volume: 0.14 }];
    }
    case '02_class_roster': {
      const c = getScene02Cues(dur, fps);
      return [
        { atFrame: 0, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.tapNewClass, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.saveModal, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.enterClassDetail, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.tapStudentsTab, file: 'sfx/tap.wav', volume: 0.2 },
        { atFrame: c.tapImportCsv, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.rosterLoadedAt, file: 'sfx/success.wav', volume: 0.14 },
      ];
    }
    case '03_create_exam': {
      const c = getScene03Cues(dur);
      return [
        { atFrame: 0, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.tapFiveChoices, file: 'sfx/tap.wav', volume: 0.2 },
        { atFrame: c.tapSheetMode, file: 'sfx/tap.wav', volume: 0.2 },
        { atFrame: c.tapNoErasures, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.tapContinue, file: 'sfx/tap.wav', volume: 0.24 },
      ];
    }
    case '04_answer_key': {
      const c = getScene04Cues(dur, fps);
      return [
        { atFrame: 0, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.tapUploadKey, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.pickFileAt, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.populatedAt, file: 'sfx/success.wav', volume: 0.14 },
        { atFrame: c.tapSaveKey, file: 'sfx/tap.wav', volume: 0.24 },
      ];
    }
    case '05_scan_review': {
      const c = getScene05Cues(dur, fps);
      return [
        { atFrame: 0, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.lockFrame, file: 'sfx/success.wav', volume: 0.11 },
        { atFrame: c.shutterFrame, file: 'sfx/shutter.wav', volume: 0.28 },
        { atFrame: c.splitFrame, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.overrideTapFrame, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.overrideTapFrame + 3, file: 'sfx/success.wav', volume: 0.13 },
        { atFrame: c.pickerOpenFrame - 4, file: 'sfx/tap.wav', volume: 0.2 },
        { atFrame: c.studentPickedFrame, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.saveFinishFrame, file: 'sfx/tap.wav', volume: 0.24 },
      ];
    }
    case '06_dashboard_export': {
      const c = getScene06Cues(dur, fps);
      return [
        { atFrame: 0, file: 'sfx/whoosh.wav', volume: 0.1 },
        { atFrame: c.itemAnalysisTapFrame, file: 'sfx/tap.wav', volume: 0.2 },
        { atFrame: c.exportTapFrame, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.excelTapFrame, file: 'sfx/tap.wav', volume: 0.22 },
        { atFrame: c.savedFrame, file: 'sfx/success.wav', volume: 0.16 },
      ];
    }
    case '07_outro':
      return [
        { atFrame: 0, file: 'sfx/whoosh.wav', volume: 0.12 },
        { atFrame: sec(0.55, fps), file: 'sfx/success.wav', volume: 0.15 },
      ];
    default:
      return [];
  }
};

export const PhotoGradeGuide: React.FC<{ timings: GuideTimings }> = ({ timings }) => {
  const { fps } = useVideoConfig();
  const transitionFrames = sec(0.36, fps);

  return (
    <>
      {/* Narration + Tactile SFX Audio Layer (strictly synced to scene timings) */}
      <Series>
        {timings.scenes.map((scene) => {
          const sfxEvents = getSceneSfxEvents(scene, fps);
          return (
            <Series.Sequence key={scene.id} durationInFrames={scene.durationInFrames}>
              <Audio src={staticFile(scene.audioFile)} />
              {sfxEvents.map((ev, idx) => (
                <Sequence key={idx} from={Math.max(0, ev.atFrame)}>
                  <Audio src={staticFile(ev.file)} volume={ev.volume} />
                </Sequence>
              ))}
            </Series.Sequence>
          );
        })}
      </Series>

      {/* Visual Continuous Studio Stage + Shared-Axis Screen Transitions */}
      <StudioStage
        scenes={timings.scenes}
        renderPhoneContent={(activeIdx, localFrame, activeScene) => {
          const ActiveComp = PHONE_SCENES[activeScene.id];
          if (!ActiveComp) return null;

          const prevScene = activeIdx > 0 ? timings.scenes[activeIdx - 1] : null;
          const PrevComp = prevScene ? PHONE_SCENES[prevScene.id] : null;
          const inTransition =
            prevScene !== null &&
            PrevComp !== undefined &&
            localFrame < transitionFrames;

          const p = inTransition
            ? interpolate(localFrame, [0, transitionFrames], [0, 1], {
                easing: Easing.out(Easing.cubic),
                extrapolateLeft: 'clamp',
                extrapolateRight: 'clamp',
              })
            : 1;

          return (
            <div style={{ flex: 1, position: 'relative', overflow: 'hidden', display: 'flex' }}>
              {inTransition && prevScene && PrevComp && (
                <div
                  style={{
                    position: 'absolute',
                    inset: 0,
                    display: 'flex',
                    transform: `translateX(${-84 * p}px) scale(${1 - 0.04 * p})`,
                  }}
                >
                  <PrevComp
                    scene={prevScene}
                    localFrame={Math.max(0, prevScene.durationInFrames - 1)}
                  />
                  <div
                    style={{
                      position: 'absolute',
                      inset: 0,
                      backgroundColor: `rgba(9, 9, 11, ${0.22 * p})`,
                    }}
                  />
                </div>
              )}

              <div
                style={{
                  position: 'absolute',
                  inset: 0,
                  display: 'flex',
                  transform: `translateX(${inTransition ? 390 * (1 - p) : 0}px)`,
                  boxShadow: inTransition ? '-12px 0 28px rgba(0, 0, 0, 0.18)' : 'none',
                }}
              >
                <ActiveComp scene={activeScene} localFrame={localFrame} />
              </div>
            </div>
          );
        }}
        renderOutroContent={(localFrame) => (
          <Scene07Outro localFrame={localFrame} />
        )}
      />
    </>
  );
};
