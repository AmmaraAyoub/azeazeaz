/// 150 -> "1,50 €", 600 -> "6 €"
String formatPrice(int cents) {
  final euros = cents ~/ 100;
  final rest = (cents % 100).abs();
  if (rest == 0) return '$euros €';
  return '$euros,${rest.toString().padLeft(2, '0')} €';
}

/// "1,5" / "1.50" / "6" -> centimes. Retourne null si invalide.
int? parsePrice(String input) {
  final s = input.replaceAll('€', '').replaceAll(' ', '').replaceAll(',', '.');
  if (s.isEmpty) return null;
  final v = double.tryParse(s);
  if (v == null || v < 0) return null;
  return (v * 100).round();
}

String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

String formatElapsed(Duration d) {
  if (d.inMinutes < 1) return "à l'instant";
  if (d.inMinutes < 60) return '${d.inMinutes} min';
  return '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';
}
