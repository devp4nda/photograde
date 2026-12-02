import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'live_frame_analyzer.dart';

/// Persistent background isolate analyzing live camera Y-plane frames via
/// [TransferableTypedData], eliminating per-frame `Isolate.run` spawn overhead.
class LivePreviewWorker {
  Isolate? _isolate;
  ReceivePort? _receivePort;
  StreamSubscription<Object?>? _rxSubscription;
  SendPort? _workerSendPort;
  Future<SendPort>? _startFuture;
  int _nextRequestId = 0;
  final Map<int, Completer<LivePreviewAnalysis>> _pending = {};
  bool _disposed = false;

  Future<LivePreviewAnalysis> analyzeYPlane({
    required Uint8List yBytes,
    required int srcWidth,
    required int srcHeight,
    required int bytesPerRow,
    int bytesPerPixel = 1,
    required int sensorOrientation,
    required int expectedColumns,
  }) async {
    if (_disposed) {
      throw StateError('LivePreviewWorker has been disposed.');
    }
    final sendPort = await _ensureStarted();
    if (_disposed) {
      throw StateError('LivePreviewWorker has been disposed.');
    }

    final reqId = ++_nextRequestId;
    final completer = Completer<LivePreviewAnalysis>();
    _pending[reqId] = completer;

    sendPort.send((
      id: reqId,
      yData: TransferableTypedData.fromList([yBytes]),
      srcWidth: srcWidth,
      srcHeight: srcHeight,
      bytesPerRow: bytesPerRow,
      bytesPerPixel: bytesPerPixel,
      sensorOrientation: sensorOrientation,
      expectedColumns: expectedColumns,
    ));

    return completer.future;
  }

  Future<SendPort> _ensureStarted() {
    final existingPort = _workerSendPort;
    if (existingPort != null) return Future<SendPort>.value(existingPort);
    final inflight = _startFuture;
    if (inflight != null) return inflight;

    final startCompleter = Completer<SendPort>();
    _startFuture = startCompleter.future;

    final receivePort = ReceivePort();
    _receivePort = receivePort;

    _rxSubscription = receivePort.listen((Object? message) {
      if (message is SendPort) {
        _workerSendPort = message;
        if (!startCompleter.isCompleted) {
          startCompleter.complete(message);
        }
        return;
      }

      if (message is ({int id, LivePreviewAnalysis? result, String? error})) {
        final completer = _pending.remove(message.id);
        if (completer == null || completer.isCompleted) return;
        if (message.result != null) {
          completer.complete(message.result!);
        } else {
          completer.completeError(
            StateError(message.error ?? 'Unknown live preview worker error'),
          );
        }
      }
    });

    unawaited(
      Isolate.spawn<SendPort>(_workerEntry, receivePort.sendPort).then(
        (isolate) {
          if (_disposed) {
            isolate.kill(priority: Isolate.immediate);
            return;
          }
          _isolate = isolate;
        },
        onError: (Object err, StackTrace st) {
          if (!startCompleter.isCompleted) {
            startCompleter.completeError(err, st);
          }
        },
      ),
    );

    return startCompleter.future;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('LivePreviewWorker disposed'));
      }
    }
    _pending.clear();

    _workerSendPort?.send(null);
    _workerSendPort = null;
    await _rxSubscription?.cancel();
    _rxSubscription = null;
    _receivePort?.close();
    _receivePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
  }

  static void _workerEntry(SendPort mainSendPort) {
    final workerRx = ReceivePort();
    mainSendPort.send(workerRx.sendPort);

    workerRx.listen((Object? raw) {
      if (raw == null) {
        workerRx.close();
        return;
      }
      if (raw is ({
        int id,
        TransferableTypedData yData,
        int srcWidth,
        int srcHeight,
        int bytesPerRow,
        int bytesPerPixel,
        int sensorOrientation,
        int expectedColumns,
      })) {
        try {
          final bytes = raw.yData.materialize().asUint8List();
          final result = LiveFrameAnalyzer.analyzeYPlaneSync(
            yBytes: bytes,
            srcWidth: raw.srcWidth,
            srcHeight: raw.srcHeight,
            bytesPerRow: raw.bytesPerRow,
            bytesPerPixel: raw.bytesPerPixel,
            sensorOrientation: raw.sensorOrientation,
            expectedColumns: raw.expectedColumns,
          );
          mainSendPort.send((id: raw.id, result: result, error: null));
        } on Object catch (e) {
          mainSendPort.send((id: raw.id, result: null, error: e.toString()));
        }
      }
    });
  }
}
