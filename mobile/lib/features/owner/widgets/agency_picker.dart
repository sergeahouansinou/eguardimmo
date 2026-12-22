import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../sebook/widgets/home/home_sheet.dart';
import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_access.dart';
import '../viewmodels/owner_access_viewmodel.dart';

/// Feuille de choix de l'agence, proposée seulement quand le compte en a
/// plusieurs ; renvoie `null` sinon.
VoidCallback? agencyPickerOf(BuildContext context) {
  final access = context.read<OwnerAccessViewModel>();
  if (access.accesses.length < 2) return null;
  return () => showHomeSheet<void>(
    context,
    builder: (sheet) => _AgencySheet(access: access),
  );
}

class const OwnerAccessNote({super.key, required final OwnerAccess access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final until = access.accessUntil;
    final messages = [
      if (access.inGrace)
        until == null
            ? 'Votre mandat est terminé : l’accès est maintenu pour une période limitée.'
            : 'Votre mandat est terminé : l’accès est maintenu jusqu’au ${SpDates.full(until)}.',
      if (access.readOnly) 'Accès en lecture seule.',
    ];
    if (messages.isEmpty) return const SizedBox.shrink();
    return NoteLine(icon: SpIcons.lock, text: messages.join(' '));
  }
}

class const _AgencySheet({required final OwnerAccessViewModel access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 22, 16, 6),
            child: Text('Agence', style: SpText.heading),
          ),
          for (final item in access.accesses)
            InkWell(
              onTap: () {
                access.select(item);
                Navigator.of(context).pop();
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          item.label,
                          style: SpText.body.copyWith(
                            fontWeight:
                                item.accessId == access.selected?.accessId
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (item.accessId == access.selected?.accessId)
                        const Icon(
                          SpIcons.check,
                          size: 18,
                          color: HomeColors.accent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}
