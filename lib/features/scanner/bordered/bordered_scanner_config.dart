/// Typed configuration constants for [BorderedColumnBoxDetector].
class BorderedBoxDetectionConfig {
  const BorderedBoxDetectionConfig({
    this.adaptiveRadiusFraction = 0.025,
    this.minAdaptiveRadius = 6,
    this.pass1BrightDelta = 5.0,
    this.pass1NormalDelta = 4.0,
    this.pass2BrightDelta = 4.2,
    this.pass2NormalDelta = 3.8,
    this.pass3BrightDelta = 3.0,
    this.pass3NormalDelta = 2.8,
    this.minWidthFractionNarrow = 0.075,
    this.minWidthFractionStandard = 0.10,
    this.maxWidthFraction = 0.48,
    this.minHeightFraction = 0.22,
    this.maxHeightFraction = 0.90,
    this.minAspectRatio = 1.15,
    this.maxAspectRatio = 4.8,
    this.maxFillRatio = 0.55,
    this.minEdgeBalance = 0.78,
    this.maxEdgeBalance = 1.28,
    this.bubbleZoneUprightMinU = 0.49,
    this.orientationImprovementMargin = 0.02,
  });

  final double adaptiveRadiusFraction;
  final int minAdaptiveRadius;
  final double pass1BrightDelta;
  final double pass1NormalDelta;
  final double pass2BrightDelta;
  final double pass2NormalDelta;
  final double pass3BrightDelta;
  final double pass3NormalDelta;
  final double minWidthFractionNarrow;
  final double minWidthFractionStandard;
  final double maxWidthFraction;
  final double minHeightFraction;
  final double maxHeightFraction;
  final double minAspectRatio;
  final double maxAspectRatio;
  final double maxFillRatio;
  final double minEdgeBalance;
  final double maxEdgeBalance;
  final double bubbleZoneUprightMinU;
  final double orientationImprovementMargin;
}

/// Typed configuration constants for [ColumnGridAligner].
class ColumnGridLayoutConfig {
  const ColumnGridLayoutConfig({
    this.defaultU0 = 0.275,
    this.defaultDuSpan = 0.625,
    this.defaultV0 = 0.045,
    this.defaultDvSpan = 0.910,
    this.refinedDefaultU0 = 0.285,
    this.fiveChoiceDuSpan = 0.585,
    this.fourChoiceDuSpan = 0.60,
    this.vProfileSteps = 220,
    this.uProfileSteps = 180,
    this.rowCenterMaxShiftFraction = 0.22,
  });

  final double defaultU0;
  final double defaultDuSpan;
  final double defaultV0;
  final double defaultDvSpan;
  final double refinedDefaultU0;
  final double fiveChoiceDuSpan;
  final double fourChoiceDuSpan;
  final int vProfileSteps;
  final int uProfileSteps;
  final double rowCenterMaxShiftFraction;
}

/// Typed configuration constants for [BubblePhotometrySampler].
class BubbleMeasurementConfig {
  const BubbleMeasurementConfig({
    this.enableCoarseToFineGate = true,
    this.coarseEmptyCutoff = 0.09,
    this.peakFillSnapThreshold = 0.17,
    this.peakFillCutoffRatio = 0.92,
    this.maxRecenterShiftX = 3.5,
    this.maxRecenterShiftY = 3.0,
    this.darkStrokeMinDelta = 24.0,
    this.darkStrokeBgRatio = 0.19,
  });

  final bool enableCoarseToFineGate;
  final double coarseEmptyCutoff;
  final double peakFillSnapThreshold;
  final double peakFillCutoffRatio;
  final double maxRecenterShiftX;
  final double maxRecenterShiftY;
  final double darkStrokeMinDelta;
  final double darkStrokeBgRatio;
}

/// Typed configuration constants for [SelfCalibratedRowClassifier].
class RowClassificationConfig {
  const RowClassificationConfig({
    this.crossOutCutoff = 0.135,
    this.fallbackShadedMedianMin = 0.38,
    this.fallbackShadedDelta = 0.24,
    this.minSpan = 0.14,
  });

  final double crossOutCutoff;
  final double fallbackShadedMedianMin;
  final double fallbackShadedDelta;
  final double minSpan;
}

/// Unified configuration bundle for bordered and calibrated bubble sheet scanning.
class BorderedScannerConfig {
  const BorderedScannerConfig({
    this.boxDetection = const BorderedBoxDetectionConfig(),
    this.gridLayout = const ColumnGridLayoutConfig(),
    this.bubbleMeasurement = const BubbleMeasurementConfig(),
    this.classification = const RowClassificationConfig(),
  });

  final BorderedBoxDetectionConfig boxDetection;
  final ColumnGridLayoutConfig gridLayout;
  final BubbleMeasurementConfig bubbleMeasurement;
  final RowClassificationConfig classification;
}
