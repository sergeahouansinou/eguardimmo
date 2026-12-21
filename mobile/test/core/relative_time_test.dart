import 'package:eguardimmo/core/utils/relative_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 21, 12);

  String at(Duration ago) => RelativeTime.short(now.subtract(ago), now: now);

  test('moins d’une minute, minutes, heures, jours, semaines', () {
    expect(at(const Duration(seconds: 20)), 'À l’instant');
    expect(at(const Duration(minutes: 7)), '7 min');
    expect(at(const Duration(minutes: 59)), '59 min');
    expect(at(const Duration(hours: 1)), '1 h');
    expect(at(const Duration(hours: 23, minutes: 59)), '23 h');
    expect(at(const Duration(days: 1)), '1 j');
    expect(at(const Duration(days: 6)), '6 j');
    expect(at(const Duration(days: 7)), '1 sem.');
    expect(at(const Duration(days: 27)), '3 sem.');
  });

  test('au-delà de quatre semaines : la date', () {
    expect(
      RelativeTime.short(DateTime.utc(2026, 11, 2, 12), now: now),
      '02/11/2026',
    );
  });
}
