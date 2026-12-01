import 'package:danhee_movil/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters.money', () {
    test('formats small amounts', () {
      expect(Formatters.money(0), '\$0.00 MXN');
      expect(Formatters.money(650), '\$650.00 MXN');
      expect(Formatters.money(99.5), '\$99.50 MXN');
    });

    test('adds thousands separators', () {
      expect(Formatters.money(1300), '\$1,300.00 MXN');
      expect(Formatters.money(3200), '\$3,200.00 MXN');
      expect(Formatters.money(1234567.8), '\$1,234,567.80 MXN');
    });
  });

  test('Formatters.date pads day and month', () {
    expect(Formatters.date(DateTime(2026, 3, 5)), '05/03/2026');
  });

  test('Formatters.time trims seconds', () {
    expect(Formatters.time('10:00:00'), '10:00');
    expect(Formatters.time('09:30'), '09:30');
  });
}
