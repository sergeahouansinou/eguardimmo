import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../ui/ag_style.dart';
import '../models/lot_unit_status.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import 'lot_dialog.dart';
import 'lot_icons.dart';
import 'lot_sheet.dart';
import 'lot_toast.dart';

/// Zone critique : archivage du bien, refusé tant qu'un lot actif subsiste.
class const LotPropertyZone({super.key, required final VoidCallback onArchived})
    extends StatefulWidget {
  @override
  State<LotPropertyZone> createState() => _LotPropertyZoneState();
}

class _LotPropertyZoneState() extends State<LotPropertyZone> {
  String? _refusal;

  List<UnitRow> _active(BuildContext context) => [
    for (final row
        in context.read<UnitListViewModel>().state.dataOrNull?.rows ??
            const <UnitRow>[])
      if (!row.unit.isArchived) row,
  ];

  Future<void> _archive() async {
    final active = _active(context);
    if (active.isNotEmpty) {
      final leases = [
        for (final row in active)
          if (LotUnitStatus.of(row)?.isLive ?? false)
            row.occupancy?.lease?.reference ?? row.unit.reference,
      ];
      final lots = active.map((row) => row.unit.reference).join(', ');
      setState(
        () => _refusal = leases.isEmpty
            ? 'Archivez d’abord les lots actifs : $lots.'
            : 'Clôturez d’abord ${leases.length > 1 ? 'ces baux actifs' : 'ce bail actif'} : ${leases.join(', ')}, puis archivez ${active.length > 1 ? 'les lots' : 'le lot'} $lots.',
      );
      return;
    }
    final viewModel = context.read<PropertyViewModel>();
    final confirmed = await showLotDialog(
      context,
      title: 'Attention',
      icon: LotIcons.alert,
      tone: AgColors.error,
      message: 'Archiver ce bien ? Il disparaît des listes mais reste dans l’historique. Vous pourrez le restaurer.',
      cancelLabel: 'Non',
      confirmLabel: 'Oui, archiver',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final outcome = await viewModel.archive();
    if (!mounted) return;
    switch (outcome) {
      case WriteSaved():
        showLotToast(context, 'Bien archivé avec succès');
        widget.onArchived();
      case WriteRejected(:final message):
        showLotToast(context, message, error: true);
      case WriteSkipped():
        showLotToast(context, 'Une action est déjà en cours.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<UnitListViewModel>();
    final active = _active(context);
    final live = active
        .where((row) => LotUnitStatus.of(row)?.isLive ?? false)
        .length;
    final blocked = active.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LotSheetSection(
          title: 'Zone critique',
          children: [
            LotGroupRow(
              icon: LotIcons.lock,
              label: 'Archiver le bien',
              hint: blocked
                  ? 'Impossible : ${active.length} ${active.length > 1 ? 'lots actifs' : 'lot actif'}${live == 0 ? '' : ', $live ${live > 1 ? 'baux en cours' : 'bail en cours'}'}'
                  : null,
              locked: blocked,
              onTap: _archive,
            ),
          ],
        ),
        if (_refusal case final text?)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0x14B42318),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const Icon(LotIcons.alert, size: 16, color: AgColors.error),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: AgText.of(12, 16, color: AgColors.error),
                        children: [
                          const TextSpan(
                            text: 'Archivage refusé\n',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: text),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
