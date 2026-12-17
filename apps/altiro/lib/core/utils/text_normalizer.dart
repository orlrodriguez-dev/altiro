/// Utilidades de normalización de texto (sin tildes, minúsculas) y formato CLP.
String normalizeSearchText(String input) {
  const accented = 'áéíóúüñÁÉÍÓÚÜÑ';
  const plain = 'aeiouunAEIOUUN';
  final buffer = StringBuffer();
  for (final codeUnit in input.codeUnits) {
    final ch = String.fromCharCode(codeUnit);
    final idx = accented.indexOf(ch);
    buffer.write(idx >= 0 ? plain[idx] : ch);
  }
  return buffer.toString().toLowerCase().trim();
}

String formatClp(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}\$${buffer.toString()}';
}
