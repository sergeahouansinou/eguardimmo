import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../kit/kit_style.dart';
import '../models/mandate.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_terms.dart';

DateTime mandateToday([DateTime? now]) {
  final value = now ?? DateTime.now();
  return DateTime(value.year, value.month, value.day);
}

/// Ajoute des mois sans déborder sur le mois suivant (31 janv. + 1 mois =
/// 28 févr.), comme le serveur au renouvellement.
DateTime addMonthsClamped(DateTime date, int months) {
  final index = date.year * 12 + (date.month - 1) + months;
  final year = index ~/ 12;
  final month = index % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, date.day > lastDay ? lastDay : date.day);
}

abstract final class MandateText() {
  /// « 7,00 % » : centièmes de pour cent, jamais de flottant.
  static String percent(int basisPoints) =>
      '${basisPoints ~/ 100},${(basisPoints % 100).toString().padLeft(2, '0')} %';

  static String day(DateTime date) => Formatters.dateLong(date);

  static String period(Mandate mandate) =>
      '${day(mandate.startsOn)} → ${day(mandate.endDate)}';

  static String commission(MandateTerms? terms) {
    if (terms == null) return '—';
    return switch (terms.feeKind) {
      FeeKind.percentage => percent(terms.feeBasisPoints ?? 0),
      FeeKind.flat => '${terms.feeFlatAmount?.text ?? '—'} / mois',
    };
  }

  static String listFee(MandateTerms? terms) {
    if (terms == null) return '—';
    final tax = terms.taxMode == FeeTaxMode.exclTax ? 'HT' : 'TTC';
    return switch (terms.feeKind) {
      FeeKind.percentage => '${percent(terms.feeBasisPoints ?? 0)} $tax',
      FeeKind.flat => '${terms.feeFlatAmount?.text ?? '—'} / mois',
    };
  }

  static String optionalRate(int? basisPoints) =>
      basisPoints == null ? '—' : percent(basisPoints);

  static String feeBase(FeeBase? base) =>
      (base ?? FeeBase.rent) == FeeBase.rent ? 'Loyer' : 'Loyer + charges';

  static String count(int count, String one, String many) =>
      '$count ${count == 1 ? one : many}';

  static String unitsLine(Mandate mandate) {
    final current = mandate.currentUnits;
    if (current.isEmpty) return 'Aucun logement · à compléter';
    final names = <String>[];
    for (final line in current) {
      final name = line.propertyName ?? line.reference ?? 'Logement';
      if (!names.contains(name)) names.add(name);
    }
    return '${names.join(', ')} · ${count(current.length, 'logement', 'logements')}';
  }

  /// Une seule alerte par mandat : demande de fin, puis échéance, puis
  /// brouillon à signer.
  static String? alert(Mandate mandate, DateTime today) {
    if (mandate.isArchived) return null;
    if (mandate.hasEndRequest) return 'Demande de fin du propriétaire';
    if (mandate.status.isRunning) {
      final days = mandate.endDate.difference(today).inDays;
      if (days >= 0 && days <= 90) {
        if (days == 0) return 'Échéance aujourd’hui';
        if (days < 14) return 'Échéance dans ${count(days, 'jour', 'jours')}';
        return 'Échéance dans ${(days / 7).round()} semaines';
      }
    }
    if (mandate.status == MandateStatus.draft) {
      return mandate.currentUnits.isEmpty
          ? 'À compléter et signer'
          : 'À signer pour être activé';
    }
    return null;
  }

  static bool endsWithin90Days(Mandate mandate, DateTime today) {
    if (mandate.isArchived || !mandate.status.isRunning) return false;
    final days = mandate.endDate.difference(today).inDays;
    return days >= 0 && days <= 90;
  }

  static String statusLabel(Mandate mandate) =>
      mandate.isArchived ? 'Archivé' : mandate.status.label;

  static Color statusColor(Mandate mandate) {
    if (mandate.isArchived) return KitColors.muted;
    return switch (mandate.status) {
      MandateStatus.active => KitColors.okDark,
      MandateStatus.suspended => KitColors.night,
      MandateStatus.terminated => KitColors.error,
      MandateStatus.draft || MandateStatus.expired => KitColors.muted,
    };
  }
}
