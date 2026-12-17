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

String slugifyRestaurantId(String name) {
  const accented = 'áéíóúüñÁÉÍÓÚÜÑ';
  const plain = 'aeiouunAEIOUUN';
  final sb = StringBuffer();
  for (final code in name.codeUnits) {
    final ch = String.fromCharCode(code);
    final idx = accented.indexOf(ch);
    final clean = (idx >= 0 ? plain[idx] : ch).toLowerCase();
    if (RegExp(r'[a-z0-9]').hasMatch(clean)) {
      sb.write(clean);
    } else if (clean == ' ' || clean == '-') {
      sb.write('-');
    }
  }
  final base = sb
      .toString()
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
  final suffix = DateTime.now().millisecondsSinceEpoch.toString().substring(9);
  return base.isEmpty ? 'local-$suffix' : '$base-$suffix';
}
