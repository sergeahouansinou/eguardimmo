import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/lease_detail.dart';
import '../viewmodels/lease_renewal_viewmodel.dart';
import '../widgets/end/end_lease_summary.dart';
import '../widgets/end/renewal_sheet.dart';

/// Renouvellement : rappel du bail en fond, feuille ouverte d'office.
class const LeaseRenewalScreen({super.key}) extends StatefulWidget {
  @override
  State<LeaseRenewalScreen> createState() => _LeaseRenewalScreenState();
}

class _LeaseRenewalScreenState() extends State<LeaseRenewalScreen> {
  bool _opened = false;

  Future<void> _open(LeaseRenewalViewModel viewModel) async {
    final message = await showKitSheet<String>(
      context,
      builder: (_) => RenewalSheet(viewModel: viewModel),
    );
    if (message != null && mounted) showKitToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseRenewalViewModel>();
    final lease = viewModel.state.dataOrNull;
    if (!_opened && lease != null && lease.canRenew) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _open(viewModel);
      });
    }
    return KitScreen(
      title: 'Contrat',
      dock: lease != null && lease.canRenew
          ? KitDock(
              left: KitDockAction(
                label: 'Renouveler le bail',
                onPressed: () => _open(viewModel),
              ),
            )
          : null,
      body: AsyncBody<Lease>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, lease) {
          final inForce = [
            for (final term in lease.terms)
              if (term.inForce && !term.component.isDeposit) term,
          ];
          final rent = inForce.where((t) => t.component.isRent).firstOrNull;
          final charges = inForce
              .where(
                (t) => (t.component.semanticKey ?? '').startsWith('charges'),
              )
              .firstOrNull;
          final end = lease.summary.endDate;
          return KitList(
            onRefresh: viewModel.load,
            children: [
              EndLeaseSummary(lease: lease),
              if (!lease.canRenew)
                const KitNote(
                  text:
                      'Ce bail ne peut pas être renouvelé : il doit être en '
                      'cours, avoir un terme et aucun congé enregistré.',
                ),
              EndFacts(
                rows: [
                  (
                    'Loyer actuel',
                    [
                      ?rent?.amount.text,
                      ?charges?.amount.text,
                    ].join(' + ').ifEmpty('—'),
                    null,
                  ),
                  (
                    'Échéance actuelle',
                    end == null ? 'Sans terme' : Formatters.dateLong(end),
                    null,
                  ),
                  (
                    'Reconduction tacite',
                    lease.summary.tacitRenewal ? 'Activée' : 'Désactivée',
                    lease.summary.tacitRenewal ? KitColors.okDark : null,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
