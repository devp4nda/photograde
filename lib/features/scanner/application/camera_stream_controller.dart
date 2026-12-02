import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/models/entities.dart';
import '../../../core/models/enums.dart';
import '../bordered/live_frame_analyzer.dart';
import '../bordered/live_preview_worker.dart';

/// Owns live camera lifecycle, torch state, and persistent background frame analysis.
class CameraStreamController extends ChangeNotifier {
  CameraStreamController({this.onAutoCaptureTriggered});

  static const int requiredSteadyFrames = 3;

  final void Function(Exam exam, List<AnswerKeyItem> answerKey)?
  onAutoCaptureTriggered;

  final ValueNotifier<LivePreviewAnalysis?> liveAnalysis = ValueNotifier(null);
  final ValueNotifier<int> steadyFrames = ValueNotifier(0);
  final ValueNotifier<bool> autoCaptureEnabled = ValueNotifier(true);
  final LivePreviewWorker _previewWorker = LivePreviewWorker();

  CameraController? _cameraController;
  bool _cameraReady = false;
  bool _initializingCamera = false;
  bool _permissionDenied = false;
  bool _torchOn = false;
  bool _processing = false;
  String? _cameraError;

  bool _streamRequested = false;
  bool _analyzingFrame = false;
  DateTime _lastFrameAnalyzedAt = DateTime.fromMillisecondsSinceEpoch(0);
  Exam? _activeExam;
  List<AnswerKeyItem>? _activeAnswerKey;
  bool _disposed = false;

  CameraController? get cameraController => _cameraController;
  bool get cameraReady => _cameraReady;
  bool get permissionDenied => _permissionDenied;
  bool get torchOn => _torchOn;
  bool get processing => _processing;
  String? get cameraError => _cameraError;

  Future<void> initCamera() async {
    if (_initializingCamera || _disposed) return;
    _initializingCamera = true;
    try {
      final status = await Permission.camera.request();
      if (_disposed) return;
      if (!status.isGranted) {
        _permissionDenied = true;
        _cameraReady = false;
        _notifySafely();
        return;
      }

      final cameras = await availableCameras();
      if (_disposed) return;
      if (cameras.isEmpty) {
        _cameraError =
            'No camera detected on this device. Use Gallery upload below.';
        _cameraReady = false;
        _notifySafely();
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (_disposed) {
        await controller.dispose();
        return;
      }
      _cameraController = controller;
      _cameraReady = true;
      _permissionDenied = false;
      _cameraError = null;
      _notifySafely();
      syncLiveStream();
    } on Object catch (e) {
      if (!_disposed) {
        _cameraError =
            'Camera unavailable: $e. You can still upload photos from Gallery.';
        _cameraReady = false;
        _notifySafely();
      }
    } finally {
      _initializingCamera = false;
    }
  }

  void handleLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final controller = _cameraController;
      if (controller == null) return;
      _stopImageStreamSync();
      _cameraController = null;
      unawaited(controller.dispose());
      _cameraReady = false;
      _streamRequested = false;
      _torchOn = false;
      _notifySafely();
    } else if (state == AppLifecycleState.resumed) {
      if (_cameraController == null && !_initializingCamera) {
        unawaited(initCamera());
      }
    }
  }

  void updateExamContext({
    required Exam exam,
    required List<AnswerKeyItem> answerKey,
  }) {
    _activeExam = exam;
    _activeAnswerKey = answerKey;
  }

  void setAutoCaptureEnabled(bool enabled) {
    if (_disposed) return;
    autoCaptureEnabled.value = enabled;
    steadyFrames.value = 0;
  }

  void setProcessing(bool value) {
    if (_disposed || _processing == value) return;
    _processing = value;
    if (value) {
      steadyFrames.value = 0;
    }
    _notifySafely();
  }

  void clearTelemetry() {
    if (_disposed) return;
    liveAnalysis.value = null;
    steadyFrames.value = 0;
  }

  void syncLiveStream() {
    if (_disposed) return;
    final controller = _cameraController;
    final exam = _activeExam;
    final shouldStream =
        _cameraReady &&
        !_processing &&
        controller != null &&
        controller.value.isInitialized &&
        exam != null &&
        exam.sheetMode == SheetMode.borderedColumns;

    if (shouldStream) {
      if (!controller.value.isStreamingImages && !_streamRequested) {
        unawaited(_startImageStream(controller));
      }
    } else {
      if (controller != null && controller.value.isStreamingImages) {
        unawaited(stopImageStreamSafe());
      }
      if (liveAnalysis.value != null || steadyFrames.value > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          clearTelemetry();
        });
      }
    }
  }

  Future<void> _startImageStream(CameraController controller) async {
    if (_streamRequested || _disposed) return;
    _streamRequested = true;
    try {
      await controller.startImageStream(_onCameraImage);
    } on Object catch (_) {
      _streamRequested = false;
    }
  }

  void _stopImageStreamSync() {
    final controller = _cameraController;
    _streamRequested = false;
    if (controller != null &&
        controller.value.isInitialized &&
        controller.value.isStreamingImages) {
      unawaited(controller.stopImageStream().catchError((Object _) {}));
    }
  }

  Future<void> stopImageStreamSafe() async {
    final controller = _cameraController;
    _streamRequested = false;
    if (controller != null &&
        controller.value.isInitialized &&
        controller.value.isStreamingImages) {
      try {
        await controller.stopImageStream();
      } on Object catch (_) {}
    }
  }

  void _onCameraImage(CameraImage image) {
    if (_disposed || _processing || _analyzingFrame) return;
    final exam = _activeExam;
    final answerKey = _activeAnswerKey;
    final controller = _cameraController;
    if (exam == null ||
        answerKey == null ||
        controller == null ||
        exam.sheetMode != SheetMode.borderedColumns) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastFrameAnalyzedAt).inMilliseconds < 220) {
      return;
    }
    if (image.planes.isEmpty) return;

    _lastFrameAnalyzedAt = now;
    _analyzingFrame = true;

    final plane = image.planes.first;
    final yCopy = Uint8List.fromList(plane.bytes);
    final srcWidth = image.width;
    final srcHeight = image.height;
    final bytesPerRow = plane.bytesPerRow;
    final bytesPerPixel = plane.bytesPerPixel ?? 1;
    final sensorOrientation = controller.description.sensorOrientation;
    final neededCols = ((answerKey.length - 1) ~/ exam.rowsPerColumn) + 1;
    final expectedCols = exam.sheetColumns > neededCols
        ? exam.sheetColumns
        : neededCols;

    unawaited(
      _previewWorker
          .analyzeYPlane(
            yBytes: yCopy,
            srcWidth: srcWidth,
            srcHeight: srcHeight,
            bytesPerRow: bytesPerRow,
            bytesPerPixel: bytesPerPixel,
            sensorOrientation: sensorOrientation,
            expectedColumns: expectedCols,
          )
          .then((analysis) {
            _analyzingFrame = false;
            if (_disposed || _processing) return;

            final nextSteady =
                analysis.isReadyToCapture ? steadyFrames.value + 1 : 0;
            liveAnalysis.value = analysis;
            steadyFrames.value = nextSteady;

            if (autoCaptureEnabled.value &&
                nextSteady >= requiredSteadyFrames &&
                !_processing &&
                _activeExam != null &&
                _activeAnswerKey != null) {
              unawaited(HapticFeedback.mediumImpact());
              steadyFrames.value = 0;
              onAutoCaptureTriggered?.call(_activeExam!, _activeAnswerKey!);
            }
          })
          .catchError((Object _) {
            _analyzingFrame = false;
          }),
    );
  }

  /// Toggles camera flash torch. Returns `false` if unavailable on device.
  Future<bool> toggleTorch() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return false;
    final next = !_torchOn;
    try {
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (!_disposed) {
        _torchOn = next;
        _notifySafely();
      }
      return true;
    } on Object catch (_) {
      return false;
    }
  }

  Future<({Uint8List bytes, String sourceName})?> takePictureBytes() async {
    final controller = _cameraController;
    if (controller == null) return null;
    await stopImageStreamSafe();
    final shot = await controller.takePicture();
    final bytes = await shot.readAsBytes();
    return (bytes: bytes, sourceName: shot.name);
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _stopImageStreamSync();
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    unawaited(_previewWorker.dispose());
    liveAnalysis.dispose();
    steadyFrames.dispose();
    autoCaptureEnabled.dispose();
    super.dispose();
  }
}
