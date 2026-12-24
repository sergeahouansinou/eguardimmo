import 'lease_regime.dart';

extension RegimeText on Regime {
  static final RegExp _qualifier = RegExp(r'\s*\(([^)]*)\)\s*$');

  String get title {
    final base = label.replaceFirst(_qualifier, '').trim();
    return base.isEmpty ? label : base;
  }

  String get summary {
    final parts = <String>[];
    final qualifier = _qualifier.firstMatch(label)?.group(1)?.trim();
    if (qualifier != null && qualifier.isNotEmpty) {
      parts.add('${qualifier[0].toUpperCase()}${qualifier.substring(1)}');
    }
    final bounds = defaults;
    final unbounded =
        bounds.depositCapMonths == null &&
        bounds.maximumDurationMonths == null &&
        bounds.minimumDurationMonths <= 1;
    if (unbounded) {
      parts.add('conditions libres');
    } else {
      parts.add(_duration(bounds));
      final cap = bounds.depositCapMonths;
      if (cap == 0) parts.add('aucun dépôt');
      if (cap != null && cap > 0) parts.add('dépôt max. $cap mois');
      if (!bounds.tacitRenewal && bounds.renewalMonths == null) {
        parts.add('non renouvelable');
      }
    }
    return parts.join(' · ');
  }

  bool get _isLease => title.toLowerCase().startsWith('bail ');

  String get definite =>
      _isLease ? 'le ${title.toLowerCase()}' : 'ce type de bail';

  String get indefinite =>
      _isLease ? 'un ${title.toLowerCase()}' : 'ce type de bail';

  bool get allowsTacitRenewal =>
      defaults.tacitRenewal || defaults.renewalMonths != null;

  static String _duration(RegimeDefaults bounds) {
    final maximum = bounds.maximumDurationMonths;
    if (maximum != null && maximum != bounds.minimumDurationMonths) {
      return '${bounds.minimumDurationMonths} à $maximum mois';
    }
    final months = bounds.durationMonths;
    if (months % 12 != 0) return '$months mois';
    final years = months ~/ 12;
    return years == 1 ? '1 an' : '$years ans';
  }
}
