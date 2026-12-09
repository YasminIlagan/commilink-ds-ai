/// 48500 -> "₱48,500", -650 -> "-₱650"
String formatPeso(num amount) {
  final negative = amount.round() < 0;
  final digits = amount.abs().round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return negative ? '-₱$buffer' : '₱$buffer';
}
