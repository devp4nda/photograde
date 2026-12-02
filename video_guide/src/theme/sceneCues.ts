import { f30, sec } from './motion';

export const getScene01Cues = (fps: number) => ({
  scoreCountStart: sec(0.22, fps),
  scoreCountDur: sec(0.85, fps),
  checkPopAt: sec(1.15, fps),
});

export const getScene02Cues = (dur: number, fps: number) => {
  const tapNewClass = Math.round(dur * 0.14);
  const saveModal = Math.round(dur * 0.34);
  const enterClassDetail = Math.round(dur * 0.44);
  const tapStudentsTab = Math.round(dur * 0.54);
  const tapImportCsv = Math.round(dur * 0.72);
  const rosterLoadedAt = tapImportCsv + f30(10, fps);
  return {
    tapNewClass,
    saveModal,
    enterClassDetail,
    tapStudentsTab,
    tapImportCsv,
    rosterLoadedAt,
  };
};

export const getScene03Cues = (dur: number) => ({
  tapFiveChoices: Math.round(dur * 0.25),
  scrollStart: Math.round(dur * 0.36),
  scrollEnd: Math.round(dur * 0.54),
  tapSheetMode: Math.round(dur * 0.62),
  tapNoErasures: Math.round(dur * 0.78),
  tapContinue: Math.round(dur * 0.91),
});

export const getScene04Cues = (dur: number, fps: number) => {
  const tapUploadKey = Math.round(dur * 0.16);
  const pickFileAt = Math.round(dur * 0.42);
  const populatedAt = pickFileAt + f30(6, fps);
  const tapSaveKey = Math.round(dur * 0.85);
  return {
    tapUploadKey,
    pickFileAt,
    populatedAt,
    tapSaveKey,
  };
};

export const getScene05Cues = (dur: number, fps: number) => {
  const splitFrame = Math.round(dur * 0.44);
  const lockFrame = Math.round(splitFrame * 0.42);
  const shutterFrame = splitFrame - f30(12, fps);
  const reviewLen = Math.max(f30(80, fps), dur - splitFrame);
  const overrideTapFrame = splitFrame + Math.round(reviewLen * 0.24);
  const pickerOpenFrame = splitFrame + Math.round(reviewLen * 0.44);
  const studentPickedFrame = splitFrame + Math.round(reviewLen * 0.7);
  const saveFinishFrame =
    splitFrame + Math.max(reviewLen - f30(20, fps), Math.round(reviewLen * 0.7) + f30(18, fps));
  return {
    splitFrame,
    lockFrame,
    shutterFrame,
    reviewLen,
    overrideTapFrame,
    pickerOpenFrame,
    studentPickedFrame,
    saveFinishFrame,
  };
};

export const getScene06Cues = (dur: number, fps: number) => {
  const itemAnalysisTapFrame = Math.round(dur * 0.14);
  const exportTapFrame = Math.round(dur * 0.46);
  const excelTapFrame = Math.round(dur * 0.72);
  const savedFrame = excelTapFrame + f30(14, fps);
  return {
    itemAnalysisTapFrame,
    exportTapFrame,
    excelTapFrame,
    savedFrame,
  };
};
