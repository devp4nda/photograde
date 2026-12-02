import React from 'react';
import { Composition } from 'remotion';
import rawTimings from './generated/timings.json';
import { PhotoGradeGuide } from './PhotoGradeGuide';
import type { GuideTimings } from './types';

const timings = rawTimings as GuideTimings;

export const RemotionRoot: React.FC = () => {
  return (
    <Composition
      id="PhotoGradeQuickStart"
      component={PhotoGradeGuide}
      durationInFrames={timings.totalDurationInFrames}
      fps={timings.fps}
      width={timings.width}
      height={timings.height}
      defaultProps={{ timings }}
    />
  );
};
