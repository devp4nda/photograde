/// Shared SQLite scalar encoding/decoding helpers.
class DbCodec {
  const DbCodec._();

  static String encodeUtc(DateTime dt) => dt.toUtc().toIso8601String();

  static DateTime decodeLocal(Object? raw) =>
      DateTime.parse(raw! as String).toLocal();

  static int encodeBool(bool value) => value ? 1 : 0;

  static bool decodeBool(Object? raw, {bool defaultValue = false}) {
    if (raw == null) return defaultValue;
    return (raw as num).toInt() == 1;
  }

  static bool listEquals<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
