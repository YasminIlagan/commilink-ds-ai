import 'package:commilink/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatPeso', () {
    test('adds thousands separators', () {
      expect(formatPeso(0), '₱0');
      expect(formatPeso(650), '₱650');
      expect(formatPeso(6500), '₱6,500');
      expect(formatPeso(48500), '₱48,500');
      expect(formatPeso(1234567), '₱1,234,567');
    });

    test('rounds to whole pesos', () {
      expect(formatPeso(1499.6), '₱1,500');
      expect(formatPeso(349.4), '₱349');
    });

    test('puts the minus sign before the peso sign', () {
      expect(formatPeso(-650), '-₱650');
      expect(formatPeso(-6500), '-₱6,500');
    });
  });
}
