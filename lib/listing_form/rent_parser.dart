int? parseRentUzs(String? input) {
  final text = (input ?? '').replaceAll(RegExp(r'\s'), '').toLowerCase();
  if (text.isEmpty) {
    return null;
  }

  if (RegExp(r'^\d{1,12}$').hasMatch(text)) {
    return int.parse(text);
  }

  final millions = RegExp(r'^(\d{1,4})(?:[.,](\d{1,6}))?m$').firstMatch(text);
  if (millions == null) {
    return null;
  }

  final whole = int.parse(millions.group(1)!);
  final fraction = (millions.group(2) ?? '').padRight(6, '0');
  return whole * 1000000 + int.parse(fraction);
}
