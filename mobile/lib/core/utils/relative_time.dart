abstract final class RelativeTime() {
  /// Ancienneté courte d'une publication : « 5 min », « 3 h », « 2 j », « 3 sem. »
  /// puis la date au-delà de quatre semaines.
  static String short(DateTime moment, {required DateTime now}) {
    final gap = now.difference(moment);
    if (gap.inMinutes < 1) return 'À l’instant';
    if (gap.inMinutes < 60) return '${gap.inMinutes} min';
    if (gap.inHours < 24) return '${gap.inHours} h';
    if (gap.inDays < 7) return '${gap.inDays} j';
    if (gap.inDays < 28) return '${gap.inDays ~/ 7} sem.';
    final local = moment.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }
}
