import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/agency_intervention.dart';
import '../../planning/models/date_input.dart';
import '../../planning/widgets/planche_pickers.dart';
import '../../shared/planche/planche.dart';
import '../models/maintenance_new.dart';
import '../viewmodels/maintenance_new_viewmodel.dart';

/// Champ texte du formulaire : le contrôleur appartient à l'écran du type
/// choisi, la saisie est recopiée dans le ViewModel qui la valide.
class const NewTextField({
  super.key,
  required final NewField field,
  required final String label,
  required final String hint,
  final bool required = false,
  final bool area = false,
  final int maxLength = 120,
  final TextInputType? keyboardType,
}) extends StatefulWidget {
  @override
  State<NewTextField> createState() => _NewTextFieldState();
}

class _NewTextFieldState() extends State<NewTextField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: context.read<MaintenanceNewViewModel>().text(widget.field),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MaintenanceNewViewModel>();
    final error = viewModel.fieldError(widget.field);
    return PlancheField(
      label: widget.label,
      required: widget.required,
      stacked: widget.area,
      error: error,
      child: PlancheTextInput(
        controller: _controller,
        hint: widget.hint,
        boxed: widget.area,
        maxLines: widget.area ? 4 : 1,
        maxLength: widget.maxLength,
        keyboardType: widget.keyboardType,
        invalid: error != null,
        semanticLabel: widget.label,
        inputFormatters: widget.keyboardType == TextInputType.number
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        onChanged: (value) => viewModel.setText(widget.field, value),
      ),
    );
  }
}

class const NewDayField({
  super.key,
  required final NewField field,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MaintenanceNewViewModel>();
    return PlancheDateField(
      label: label,
      clearable: true,
      value: DayInput.parse(viewModel.text(field)),
      error: viewModel.fieldError(field),
      onChanged: (day) =>
          viewModel.setText(field, day == null ? '' : DateInput.format(day)),
    );
  }
}

class const NewPickField({
  super.key,
  required final String label,
  required final String? value,
  required final VoidCallback onTap,
  final bool required = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheField(
    label: label,
    required: required,
    error: error,
    child: PlancheSelectField(
      value: value,
      placeholder: 'Choisir',
      semanticLabel: label,
      invalid: error != null,
      onTap: onTap,
    ),
  );
}

class const NewPrioritySegments({
  super.key,
  required final InterventionPriority selected,
  required final ValueChanged<InterventionPriority> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheField(
    label: 'Priorité',
    required: true,
    stacked: true,
    child: PlancheSegments<InterventionPriority>(
      options: [
        for (final priority in InterventionPriority.values)
          (priority, priority.label),
      ],
      selected: selected,
      onSelected: onSelected,
      semanticLabel: 'Priorité',
    ),
  );
}
