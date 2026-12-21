import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../models/unpaid_item.dart';
import '../viewmodels/agency_viewmodels.dart';

/// Phrase d'accueil de l'agence : ce qui demande une action aujourd'hui,
/// composé seulement des chiffres déjà chargés.
class const AgencyHeadline({super.key}) extends StatelessWidget {
  static String lateTenants(int count) => switch (count) {
    0 => 'aucun locataire en retard',
    1 => '1 locataire en retard',
    _ => '$count locataires en retard',
  };

  static String mandatesToRenew(int count) => switch (count) {
    0 => 'aucun mandat à renouveler',
    1 => '1 mandat à renouveler',
    _ => '$count mandats à renouveler',
  };

  static int tenantsLate(List<UnpaidItem> items) =>
      items.map((item) => item.partyName ?? item.leaseReference).toSet().length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final name = context.watch<SessionViewModel>().user?.name.trim() ?? '';
    final first = name.isEmpty ? null : name.split(RegExp(r'\s+')).first;
    final unpaid = context.watch<UnpaidViewModel>().state.dataOrNull;
    final alerts = context.watch<AgencyAlertsViewModel>().state.dataOrNull;
    final style = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final late = unpaid == null ? null : tenantsLate(unpaid);
    final renew = alerts?.mandatesToRenewCount;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            TextSpan(text: first == null ? 'Bonjour,' : 'Bonjour $first,'),
            if (late != null || renew != null) const TextSpan(text: '\n'),
            if (late != null)
              TextSpan(
                text: lateTenants(late),
                style: TextStyle(color: late > 0 ? p.danger : p.textMuted),
              ),
            if (late != null && renew != null) const TextSpan(text: ', '),
            if (renew != null)
              TextSpan(
                text: mandatesToRenew(renew),
                style: TextStyle(
                  color: renew > 0 ? p.onWarningSoft : p.textMuted,
                ),
              ),
            if (late != null || renew != null) const TextSpan(text: '.'),
          ],
        ),
      ),
    );
  }
}
