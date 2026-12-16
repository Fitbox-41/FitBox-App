/// "2d 14h" until the weekly prize is decided; null once it has passed or when
/// the server didn't send a date.
String? seasonCountdown(DateTime? endsAt) {
  if (endsAt == null) return null;
  final Duration left = endsAt.difference(DateTime.now());
  if (left.isNegative) return null;
  if (left.inDays > 0) return '${left.inDays}d ${left.inHours % 24}h';
  if (left.inHours > 0) return '${left.inHours}h ${left.inMinutes % 60}m';
  return '${left.inMinutes}m';
}
