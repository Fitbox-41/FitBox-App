/// Minutes per kilometre as "6'12"; a dash when there is no distance.
String formatPace(double minPerKm) {
  if (minPerKm <= 0 || !minPerKm.isFinite) return '–';
  final int total = (minPerKm * 60).round();
  return "${total ~/ 60}'${(total % 60).toString().padLeft(2, '0')}";
}
