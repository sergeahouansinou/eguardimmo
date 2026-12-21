import 'package:flutter/material.dart';

import '../../../../../../core/widgets/action_row.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../common/models/charges_enums.dart';
import '../../common/models/charges_permissions.dart';
import '../models/exercise.dart';

typedef ExerciseActionHandlers = ({
  VoidCallback edit,
  VoidCallback compute,
  VoidCallback discard,
  VoidCallback exportCsv,
  VoidCallback keys,
});

class const ExerciseActions({
  super.key,
  required final ExerciseDetail detail,
  required final ChargesPermissions permissions,
  required final bool busy,
  required final ExerciseActionHandlers handlers,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = detail.exercise.status;
    final editable = status.editable;
    final readOnly = detail.hasSupplierInvoice;
    return ActionRow(
      alignment: WrapAlignment.start,
      children: [
        if (editable && permissions.write && !readOnly)
          _button('Modifier les postes', handlers.edit, busy),
        if (editable && permissions.write && detail.items.isNotEmpty)
          _button(
            status == ExerciseStatus.computed ? 'Recalculer' : 'Calculer',
            handlers.compute,
            busy,
          ),
        if (permissions.export && detail.statements.isNotEmpty)
          _button('Exporter en CSV', handlers.exportCsv, busy),
        _button('Clés du bien', handlers.keys, busy),
        if (editable && permissions.write)
          AppButton(
            label: 'Abandonner l’exercice',
            style: AppButtonStyle.dangerOutline,
            onPressed: busy ? null : handlers.discard,
          ),
      ],
    );
  }

  Widget _button(String label, VoidCallback onPressed, bool busy) => AppButton(
    label: label,
    style: AppButtonStyle.outline,
    onPressed: busy ? null : onPressed,
  );
}
