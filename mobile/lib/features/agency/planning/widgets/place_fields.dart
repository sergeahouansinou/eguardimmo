import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/inline_message.dart';
import '../models/planning_member.dart';
import '../models/planning_parts.dart';
import 'picker_fields.dart';

/// Rattachement à un bien puis à l'un de ses lots, choisis dans les listes
/// du serveur. Changer de bien efface le lot.
class const PlaceFields({
  super.key,
  required final List<NamedRef> properties,
  required final String? propertyId,
  required final String? unitId,
  required final Future<List<PlanningUnit>> Function(String propertyId)
  loadUnits,
  required final void Function(String? propertyId, String? unitId) onChanged,
  final Map<String, List<String>> errors = const {},
}) extends StatefulWidget {
  @override
  State<PlaceFields> createState() => _PlaceFieldsState();
}

class _PlaceFieldsState() extends State<PlaceFields> {
  List<PlanningUnit> _units = const [];
  String? _unitsError;

  @override
  void initState() {
    super.initState();
    _refreshUnits();
  }

  Future<void> _refreshUnits() async {
    final property = widget.propertyId;
    if (property == null) {
      setState(() {
        _units = const [];
        _unitsError = null;
      });
      return;
    }
    try {
      final units = await widget.loadUnits(property);
      if (!mounted || property != widget.propertyId) return;
      setState(() {
        _units = units;
        _unitsError = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _unitsError = ApiErrorText.of(error));
    } on FormatException {
      if (!mounted) return;
      setState(() => _unitsError = 'Liste des lots illisible.');
    }
  }

  Future<void> _pickProperty() async {
    final chosen = await showChoiceSheet<String>(
      context,
      title: 'Bien',
      searchFrom: 1,
      selected: widget.propertyId,
      options: [
        const ChoiceOption(value: null, label: 'Aucun bien'),
        for (final property in widget.properties)
          ChoiceOption(value: property.id, label: property.name),
      ],
    );
    if (chosen == null || chosen.value == widget.propertyId) return;
    widget.onChanged(chosen.value, null);
    setState(() => _units = const []);
    await _refreshUnits();
  }

  Future<void> _pickUnit() async {
    final chosen = await showChoiceSheet<String>(
      context,
      title: 'Lot',
      selected: widget.unitId,
      options: [
        const ChoiceOption(value: null, label: 'Aucun lot'),
        for (final unit in _units)
          ChoiceOption(value: unit.id, label: unit.reference),
      ],
    );
    if (chosen != null) widget.onChanged(widget.propertyId, chosen.value);
  }

  @override
  Widget build(BuildContext context) {
    final property = [
      for (final p in widget.properties)
        if (p.id == widget.propertyId) p.name,
    ].firstOrNull;
    final unit = [
      for (final u in _units)
        if (u.id == widget.unitId) u.reference,
    ].firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        PickerField(
          label: 'Bien',
          value: widget.propertyId == null
              ? 'Aucun bien'
              : property ?? 'Bien sélectionné',
          onPressed: _pickProperty,
        ),
        ServerFieldError(errors: widget.errors, field: 'property_id'),
        if (widget.propertyId != null) ...[
          PickerField(
            label: 'Lot',
            value: widget.unitId == null
                ? 'Aucun lot'
                : unit ?? 'Lot sélectionné',
            onPressed: _unitsError == null ? _pickUnit : _refreshUnits,
          ),
          if (_unitsError case final message?)
            InlineMessage(message: '$message Touchez le lot pour réessayer.'),
        ],
        ServerFieldError(errors: widget.errors, field: 'unit_id'),
        ServerFieldError(errors: widget.errors, field: 'lease_id'),
      ],
    );
  }
}
