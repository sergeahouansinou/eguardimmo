import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../forms/form_page.dart';
import '../../forms/number_input.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';
import '../../shared/remote_picker.dart';
import '../models/catalog_tag.dart';
import '../models/drafts.dart';
import '../models/unit.dart';
import '../models/unit_characteristics.dart';
import '../viewmodels/unit_form_viewmodel.dart';
import '../widgets/characteristics_controller.dart';
import '../widgets/characteristics_editor.dart';
import '../widgets/conflict_notice.dart';
import '../widgets/custom_fields_controller.dart';
import '../widgets/custom_fields_editor.dart';
import '../widgets/tag_picker.dart';

class const UnitFormScreen({super.key, required final UnitFormArgs args})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitFormViewModel>();
    final title = viewModel.isEdition ? 'Modifier le lot' : 'Nouveau lot';
    final data = viewModel.state.dataOrNull;
    if (data != null) {
      return _UnitFormBody(
        key: ValueKey(data.detail?.summary.lockVersion),
        data: data,
        args: args,
        title: title,
      );
    }
    return SubPageScaffold(
      title: title,
      fallbackRoute: RouteName.agencyPropertiesHome,
      body: AsyncBody<UnitFormData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => const SizedBox.shrink(),
      ),
    );
  }
}

class const _UnitFormBody({
  super.key,
  required final UnitFormData data,
  required final UnitFormArgs args,
  required final String title,
}) extends StatefulWidget {
  @override
  State<_UnitFormBody> createState() => _UnitFormBodyState();
}

class _UnitFormBodyState() extends State<_UnitFormBody> {
  late final UnitSummary? _unit = widget.data.detail?.summary;
  late final _reference = TextEditingController(text: _unit?.reference);
  late final _floor = TextEditingController(text: '${_unit?.floor ?? ''}');
  late final _surface = TextEditingController(
    text: switch (_unit?.surfaceHundredths) {
      final hundredths? => NumberInput.minorToText(hundredths, decimals: 2),
      null => '',
    },
  );
  late final CharacteristicsController _characteristics =
      CharacteristicsController(_unit?.characteristics ?? const {});
  late final CustomFieldsController _fields = CustomFieldsController(
    widget.data.fields,
    initial: _unit?.customFields ?? const {},
    currency: widget.data.currency,
  );
  late final Set<String> _tags = {
    for (final tag in widget.data.detail?.tags ?? const <CatalogTag>[]) tag.id,
  };
  late String? _propertyId = _unit?.propertyId ?? widget.args.propertyId;
  late String? _propertyName = _unit?.propertyName ?? widget.args.propertyName;
  late String? _parentId = _unit?.parentUnitId ?? widget.args.parentUnitId;
  late String? _parentLabel =
      widget.data.parent?.reference ?? widget.args.parentLabel;
  late String? _typeId = _unit?.type.id;
  Map<String, String> _local = const {};
  Map<String, String> _localCharacteristics = const {};
  int _created = 0;

  bool get _propertyFixed => _unit != null || widget.args.propertyId != null;

  UnitSense? get _sense {
    for (final type in widget.data.types) {
      if (type.id == _typeId) return UnitSense.of(type.semanticKey);
    }
    return _unit?.type.sense;
  }

  @override
  void dispose() {
    for (final controller in [_reference, _floor, _surface]) {
      controller.dispose();
    }
    _characteristics.dispose();
    _fields.dispose();
    super.dispose();
  }

  int? get _floorValue => NumberInput.integer(_floor.text);

  int? get _surfaceValue => NumberInput.minor(_surface.text, decimals: 2);

  Map<String, String> _validate() {
    final floorText = _floor.text.trim();
    final surfaceText = _surface.text.trim();
    final reference = _reference.text.trim();
    final floor = _floorValue;
    return {
      if (_propertyId == null) 'property_id': 'Choisissez un bien.',
      if (_typeId == null) 'unit_type_term_id': 'Choisissez un type de lot.',
      if (reference.isEmpty) 'reference': 'La référence est obligatoire.',
      if (reference.length > 60) 'reference': '60 caractères maximum.',
      if (floorText.isNotEmpty && (floor == null || floor < -20 || floor > 300))
        'floor': 'Étage entre -20 et 300.',
      if (surfaceText.isNotEmpty && _surfaceValue == null)
        'surface_hundredths': 'Surface invalide (deux décimales au plus).',
      for (final entry in _fields.problems().entries)
        CustomFieldsEditor.errorKey(entry.key): entry.value,
    };
  }

  Future<void> _submit({required bool another}) async {
    final problems = _validate();
    final characteristicProblems = _characteristics.problems(
      UnitCharacteristics.of(_sense),
    );
    setState(() {
      _local = problems;
      _localCharacteristics = characteristicProblems;
    });
    final propertyId = _propertyId;
    final typeId = _typeId;
    if (problems.isNotEmpty ||
        characteristicProblems.isNotEmpty ||
        propertyId == null ||
        typeId == null) {
      return;
    }
    final viewModel = context.read<UnitFormViewModel>();
    final saved = await viewModel.submit(
      UnitDraft(
        propertyId: propertyId,
        parentUnitId: _parentId,
        unitTypeTermId: typeId,
        reference: _reference.text,
        floor: _floorValue,
        surfaceHundredths: _surfaceValue,
        characteristics: _characteristics.body(UnitCharacteristics.of(_sense)),
        customFields: _fields.body(),
        tagIds: _tags.toList(),
      ),
    );
    if (saved == null || !mounted) return;
    if (another && !viewModel.isEdition) {
      _again(saved);
    } else {
      Navigator.of(context).pop(saved.id);
    }
  }

  void _again(UnitDetail saved) {
    setState(() {
      _created++;
      _reference.clear();
      _floor.clear();
      _surface.clear();
      _characteristics.clear();
      _local = const {};
      _localCharacteristics = const {};
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Lot ${saved.summary.reference} créé.')),
    );
  }

  Future<List<SelectOption<UnitOption>>> _roots(String query) async {
    final propertyId = _propertyId;
    if (propertyId == null) return const [];
    return [
      for (final unit in await context.read<LookupService>().units(
        context.read<UnitFormViewModel>().organization,
        q: query,
        propertyId: propertyId,
        rootOnly: true,
      ))
        if (unit.id != _unit?.id)
          SelectOption(
            value: unit,
            label: unit.reference,
            hint: unit.typeLabel,
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitFormViewModel>();
    final errors = viewModel.errors;
    String? error(String key) => _local[key] ?? errors.of(key);
    final specs = UnitCharacteristics.of(_sense);
    final shown = {
      'property_id',
      'parent_unit_id',
      'unit_type_term_id',
      UnitFormViewModel.referenceKey,
      'floor',
      'surface_hundredths',
      'tag_ids',
      for (final spec in specs) CharacteristicsEditor.errorKey(spec.key),
      for (final field in widget.data.fields)
        CustomFieldsEditor.errorKey(field.key),
    };
    final customErrors = {
      for (final field in widget.data.fields)
        field.key: ?_local[CustomFieldsEditor.errorKey(field.key)],
    };
    return FormPage(
      title: widget.title,
      fallbackRoute: RouteName.agencyPropertiesHome,
      busy: viewModel.busy,
      error: viewModel.conflict
          ? null
          : errors.unclaimed(shown) ?? viewModel.error,
      onSubmit: () => _submit(another: false),
      submitLabel: viewModel.isEdition ? 'Enregistrer' : 'Créer le lot',
      children: [
        if (viewModel.conflict)
          ConflictNotice(
            message: viewModel.error ?? 'Cette fiche a changé entre-temps.',
            onReload: viewModel.reloadAfterConflict,
          ),
        if (_propertyFixed)
          _Fixed(label: 'Bien', value: _propertyName ?? 'Bien du lot')
        else
          RemotePickerField<PropertyOption>(
            label: 'Bien *',
            valueLabel: _propertyName,
            errorText: error('property_id'),
            search: (query) async => [
              for (final property
                  in await context.read<LookupService>().properties(
                    context.read<UnitFormViewModel>().organization,
                    q: query,
                  ))
                SelectOption(
                  value: property,
                  label: property.name,
                  hint: property.city,
                ),
            ],
            onChanged: (option) => setState(() {
              _propertyId = option?.value.id;
              _propertyName = option?.value.name;
              _parentId = null;
              _parentLabel = null;
            }),
          ),
        RemotePickerField<UnitOption>(
          label: 'Lot parent (annexe)',
          placeholder: 'Aucun : lot principal',
          clearable: true,
          valueLabel: _parentLabel,
          errorText: error('parent_unit_id'),
          search: _roots,
          onChanged: (option) => setState(() {
            _parentId = option?.value.id;
            _parentLabel = option?.value.reference;
          }),
        ),
        SelectField<String>(
          label: 'Type de lot *',
          value: _typeId,
          errorText: error('unit_type_term_id'),
          options: [
            for (final type in widget.data.types)
              SelectOption(value: type.id, label: type.label),
          ],
          onChanged: (id) => setState(() => _typeId = id),
        ),
        AppTextField(
          label: 'Référence *',
          placeholder: 'A12, RDC gauche…',
          controller: _reference,
          errorText: error(UnitFormViewModel.referenceKey),
          maxLength: 60,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Étage',
          placeholder: '0 pour le rez-de-chaussée',
          controller: _floor,
          errorText: error('floor'),
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Surface (m²)',
          placeholder: '68,5',
          controller: _surface,
          errorText: error('surface_hundredths'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        if (specs.isNotEmpty) ...[
          const FormGroupTitle('Caractéristiques'),
          CharacteristicsEditor(
            controller: _characteristics,
            sense: _sense,
            errors: errors,
            localErrors: _localCharacteristics,
          ),
        ],
        TagPicker(
          tags: widget.data.tags,
          selected: _tags,
          onToggle: (id) => setState(
            () => _tags.contains(id) ? _tags.remove(id) : _tags.add(id),
          ),
        ),
        if (widget.data.fields.isNotEmpty) ...[
          const FormGroupTitle('Informations complémentaires'),
          CustomFieldsEditor(
            controller: _fields,
            terms: widget.data.terms,
            errors: errors,
            localErrors: customErrors,
          ),
        ],
        if (!viewModel.isEdition)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: viewModel.busy ? null : () => _submit(another: true),
              child: Text(
                _created == 0
                    ? 'Créer et ajouter un autre'
                    : 'Créer et ajouter un autre ($_created créé${_created > 1 ? 's' : ''})',
              ),
            ),
          ),
      ],
    );
  }
}

class const _Fixed({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        Text(value, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}
