/// Typed application failures carrying teacher-friendly error messages.
sealed class AppFailure implements Exception {
  const AppFailure(this.userMessage, {this.cause, this.stackTrace});

  final String userMessage;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => userMessage;
}

final class UnsupportedFileFormatFailure extends AppFailure {
  const UnsupportedFileFormatFailure(
    super.userMessage, {
    super.cause,
    super.stackTrace,
  });
}

final class CorruptFileFailure extends AppFailure {
  const CorruptFileFailure(super.userMessage, {super.cause, super.stackTrace});
}

final class ExportWriteFailure extends AppFailure {
  const ExportWriteFailure(super.userMessage, {super.cause, super.stackTrace});
}

final class StorageFailure extends AppFailure {
  const StorageFailure(super.userMessage, {super.cause, super.stackTrace});
}

/// Converts internal exceptions into clean teacher-facing messages.
String userFriendlyError(Object error) {
  return switch (error) {
    AppFailure(:final userMessage) => userMessage,
    FormatException(:final message) => message,
    _ => error.toString(),
  };
}
