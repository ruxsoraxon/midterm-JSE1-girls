String formatRentUzs(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write(' ');
    }
    buffer.write(digits[i]);
  }
  return '$buffer UZS / month';
}

/// Approximate straight-line distance, for example "≈ 440 m" or "≈ 2.4 km".
String formatDistanceKm(double km) {
  if (km < 0.01) return '< 10 m';
  if (km < 1) {
    final meters = (km * 100).round() * 10;
    if (meters < 1000) return '≈ $meters m';
  }
  return '≈ ${km.toStringAsFixed(1)} km';
}
