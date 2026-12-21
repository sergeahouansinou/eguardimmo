import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../common/models/charges_choices.dart';
import '../models/charge_key.dart';

enum KeyAction() {
  newVersion,
  archive,
}

/// Fiche d'une clé : versions successives et poids par lot ; les actions
/// ne sont proposées que si le rôle peut écrire et que la clé n'est pas
/// archivée.
Future<KeyAction?> showKeySheet(
  BuildContext context, {
  required ChargeKey chargeKey,
  required List<UnitChoice> units,
  required bool canWrite,
}) => showAppSheet<KeyAction>(
  context,
  builder: (_) => _KeySheet(chargeKey, units, canWrite),
);

class const _KeySheet(
  final ChargeKey chargeKey,
  final List<UnitChoice> units,
  final bool canWrite,
) extends StatelessWidget {
  String _unit(String id) =>
      units.where((u) => u.id == id).firstOrNull?.reference ?? 'Lot';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(chargeKey.label, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${chargeKey.kind.label}${chargeKey.archived ? ' · archivée' : ''}',
          style: muted,
        ),
        const SizedBox(height: AppSpacing.md),
        for (final version in chargeKey.versions.reversed) ...[
          Text(
            version.validTo == null
                ? 'Depuis le ${Formatters.dateLong(version.validFrom)}'
                : 'Du ${Formatters.dateLong(version.validFrom)} au ${Formatters.dateLong(version.validTo!)}',
            style: theme.textTheme.labelLarge,
          ),
          if (version.shares.isEmpty)
            Text(chargeKey.kind.hint, style: muted)
          else
            for (final share in version.shares)
              Text('${_unit(share.unitId)} : ${share.weight}', style: muted),
          const SizedBox(height: AppSpacing.md),
        ],
        if (canWrite && !chargeKey.archived) ...[
          AppButton(
            label: 'Nouvelle version',
            expanded: true,
            onPressed: () => Navigator.of(context).pop(KeyAction.newVersion),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Archiver la clé',
            style: AppButtonStyle.dangerOutline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(KeyAction.archive),
          ),
        ],
      ],
    );
  }
}
