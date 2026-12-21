import '../../../../core/utils/formatters.dart';

/// Taux en centièmes de pour cent (« 750 » = 7,5 %), jamais en flottant.
abstract final class BasisPoints() {
  static String text(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final cents = basisPoints % 100;
    if (cents == 0) return '$whole %';
    final fraction = cents
        .toString()
        .padLeft(2, '0')
        .replaceFirst(RegExp(r'0$'), '');
    return '$whole,$fraction %';
  }

  /// « 7,5 » ou « 7 » saisis par l'utilisateur → 750 ; null si illisible.
  static int? parse(String input) {
    final text = input.trim().replaceAll(',', '.').replaceAll('%', '').trim();
    final match = RegExp(r'^(\d{1,3})(?:\.(\d{1,2}))?$').firstMatch(text);
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    final cents = int.parse((match.group(2) ?? '').padRight(2, '0'));
    final value = whole * 100 + cents;
    return value > 10000 ? null : value;
  }

  static String input(int basisPoints) =>
      text(basisPoints).replaceAll(' %', '');
}

/// Montants saisis en unités principales → unités mineures de la devise.
abstract final class MinorUnits() {
  static int? parse(String input, String currency) {
    final decimals = Formatters.decimalsFor(currency);
    final text = input
        .trim()
        .replaceAll(RegExp(r'[\s\u00a0\u202f]'), '')
        .replaceAll(',', '.');
    final pattern = decimals == 0
        ? RegExp(r'^(\d{1,12})$')
        : RegExp('^(\\d{1,12})(?:\\.(\\d{1,$decimals}))?\$');
    final match = pattern.firstMatch(text);
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    if (decimals == 0) return whole;
    final fraction = int.parse((match.group(2) ?? '').padRight(decimals, '0'));
    return whole * 100 + fraction;
  }

  static String input(int minor, String currency) {
    final decimals = Formatters.decimalsFor(currency);
    if (decimals == 0) return '$minor';
    final whole = minor ~/ 100;
    final cents = minor % 100;
    return cents == 0 ? '$whole' : '$whole,${cents.toString().padLeft(2, '0')}';
  }
}
