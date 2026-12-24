import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../viewmodels/inspection_config_viewmodel.dart';

typedef CatalogInput = ({String name, String floor});

/// Boîte de création ou de modification d'une zone ou d'un type d'élément
/// (planches 109 et 111). Le champ d'étage n'existe que pour une zone de la
/// configuration ; sans nom, la boîte reste ouverte (avec message si
/// [showNameError]).
Future<CatalogInput?> showCatalogDialog(
  BuildContext context, {
  required String title,
  required String namePlaceholder,
  required String confirmLabel,
  String initialName = '',
  String initialFloor = '',
  bool withFloor = false,
  bool showNameError = false,
}) => showPlancheDialog<CatalogInput>(
  context,
  builder: (_) => _CatalogDialog(
    title: title,
    namePlaceholder: namePlaceholder,
    confirmLabel: confirmLabel,
    initialName: initialName,
    initialFloor: initialFloor,
    withFloor: withFloor,
    showNameError: showNameError,
  ),
);

class const _CatalogDialog({
  required final String title,
  required final String namePlaceholder,
  required final String confirmLabel,
  required final String initialName,
  required final String initialFloor,
  required final bool withFloor,
  required final bool showNameError,
}) extends StatefulWidget {
  @override
  State<_CatalogDialog> createState() => _CatalogDialogState();
}

class _CatalogDialogState() extends State<_CatalogDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  late final _floor = TextEditingController(text: widget.initialFloor);
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _floor.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop((name: _name.text.trim(), floor: _floor.text));
  }

  @override
  Widget build(BuildContext context) {
    final nameError = _tried && widget.showNameError
        ? InspectionConfigViewModel.nameRequired
        : null;
    return PlancheDialog(
      title: widget.title,
      textActions: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlancheFieldGroup(
            children: [
              PlancheField(
                label: 'Nom',
                required: true,
                error: nameError,
                child: PlancheTextInput(
                  controller: _name,
                  hint: widget.namePlaceholder,
                  semanticLabel: widget.title,
                  maxLength: 80,
                  invalid: nameError != null,
                  onChanged: (_) {
                    if (_tried) setState(() {});
                  },
                ),
              ),
              if (widget.withFloor)
                PlancheField(
                  label: 'Étage',
                  child: PlancheTextInput(
                    controller: _floor,
                    hint: '0 = RDC, -1 = Sous-sol',
                    semanticLabel: 'Étage',
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        PlancheTextButton(
          label: 'Annuler',
          neutral: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        PlancheTextButton(label: widget.confirmLabel, onPressed: _save),
      ],
    );
  }
}
