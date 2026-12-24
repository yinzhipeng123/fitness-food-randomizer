class NumberFormatters {
  const NumberFormatters._();

  static String formatNullableNumber(
    double? value, {
    String unit = '',
    int decimals = 1,
    String missingText = '暂无数据',
  }) {
    if (value == null || value.isNaN || value.isInfinite) {
      return missingText;
    }
    final String formatted = _trimTrailingZeros(value, decimals);
    return unit.isEmpty ? formatted : '$formatted $unit';
  }

  static String formatGrams(double grams) {
    return '${grams.round()} g';
  }

  static String formatGramsRange(double minG, double maxG) {
    final int minRounded = minG.round();
    final int maxRounded = maxG.round();
    if (minRounded == maxRounded) {
      return '$minRounded g';
    }
    return '$minRounded–$maxRounded g';
  }

  static double roundToStep(double value, double step) {
    if (step <= 0) return value;
    return (value / step).round() * step;
  }

  static String _trimTrailingZeros(double value, int decimals) {
    if (decimals <= 0) {
      return value.round().toString();
    }
    final String fixed = value.toStringAsFixed(decimals);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
