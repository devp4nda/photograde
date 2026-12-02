import 'dart:math' as math;

/// Rounds [value] to [places] decimal places using arithmetic scaling.
double roundTo(double value, int places) {
  if (!value.isFinite) return value;
  if (places <= 0) return value.roundToDouble();
  final factor = math.pow(10, places).toDouble();
  return (value * factor).roundToDouble() / factor;
}

/// Formats exam/question points consistently across UI and exports.
///
/// Whole values drop `.0` (`2.0 -> '2'`), while fractional scores retain up to
/// two significant decimal places (`2.5 -> '2.5'`, `2.25 -> '2.25'`).
String formatPoints(double value) {
  if (!value.isFinite) return '0';
  final rounded = roundTo(value, 2);
  if (rounded == rounded.roundToDouble()) {
    return rounded.toInt().toString();
  }
  final twoDec = rounded.toStringAsFixed(2);
  return twoDec.endsWith('0') ? twoDec.substring(0, twoDec.length - 1) : twoDec;
}

/// Formats percentage values with [decimals] precision (`87.5%`).
String formatPercent(double value, {int decimals = 1}) {
  if (!value.isFinite) return '0%';
  return '${value.toStringAsFixed(decimals)}%';
}
