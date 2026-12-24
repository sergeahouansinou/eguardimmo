import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../shared/planche/planche.dart';

/// Cadre commun des feuilles de décision : titre, champs, message d'échec du
/// serveur, « Annuler » et le bouton d'action. Elle se ferme sur succès.
class const RequestSheetFrame({
  super.key,
  required final String title,
  required final String confirmLabel,
  required final List<Widget> fields,
  required final Future<WriteResult> Function() onSubmit,
  required final String? message,
}) extends StatelessWidget {
  Future<void> _run(BuildContext context) async {
    final navigator = Navigator.of(context);
    final result = await onSubmit();
    if (result is WriteDone) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlancheSheetTitle(title),
          Flexible(
            child: SingleChildScrollView(
              child: PlancheSheetBody(
                children: [
                  PlancheFieldGroup(children: fields),
                  if (message != null)
                    PlancheNote(
                      text: message!,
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
                          label: confirmLabel,
                          onPressed: () => _run(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
