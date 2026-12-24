import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../shared/planche/planche.dart';

/// Cadre commun des feuilles de création : titre, champs, message d'échec du
/// serveur et boutons « Annuler » / « Créer ». La feuille se ferme sur succès.
class const TeamSheetFrame({
  super.key,
  required final String title,
  required final List<Widget> fields,
  required final Future<WriteResult> Function()? onSubmit,
  required final String? failure,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheSheetTitle(title),
        PlancheSheetBody(
          children: [
            PlancheFieldGroup(children: fields),
            if (failure != null)
              PlancheNote(
                text: failure!,
                icon: PlancheIcons.warning,
                color: PlancheColors.error,
              ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheOutlineButton(
                    label: 'Annuler',
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                Expanded(
                  child: PlancheButton(
                    label: 'Créer',
                    onPressed: onSubmit == null ? null : () => _run(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _run(BuildContext context) async {
    final navigator = Navigator.of(context);
    final result = await onSubmit!();
    if (result is WriteDone) navigator.pop(true);
  }
}

/// Champ à choix unique en puces (`.wrap` de `.chip`), avec son message
/// d'erreur.
class const TeamChipsField({
  super.key,
  required final String label,
  required final List<String> options,
  required final int? selected,
  required final ValueChanged<int> onSelected,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheField(
      label: label,
      required: required,
      stacked: true,
      error: error,
      child: PlancheChipRow(
        wrap: true,
        chips: [
          for (var i = 0; i < options.length; i++)
            PlancheChip(
              label: options[i],
              selected: selected == i,
              onTap: () => onSelected(i),
            ),
        ],
      ),
    );
  }
}
