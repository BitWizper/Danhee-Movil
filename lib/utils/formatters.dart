/// Utilidades de formato compartidas por las pantallas.
class Formatters {
  const Formatters._();

  /// Formatea un monto en pesos mexicanos: `$1,250.00 MXN`.
  static String money(num value) {
    final fixed = value.toStringAsFixed(2);
    final parts = fixed.split('.');
    final digits = parts[0];
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write(',');
    }
    return '\$${buffer.toString()}.${parts[1]} MXN';
  }

  /// Fecha en formato dd/mm/aaaa.
  static String date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  /// Hora `HH:MM` a partir de un valor `HH:MM:SS` de la base de datos.
  static String time(String value) =>
      value.length >= 5 ? value.substring(0, 5) : value;
}
