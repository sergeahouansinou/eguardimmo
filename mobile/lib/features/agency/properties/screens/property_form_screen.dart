import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../forms/form_page.dart';
import '../../forms/select_field.dart';
import '../models/catalog_tag.dart';
import '../models/country_catalog.dart';
import '../models/drafts.dart';
import '../models/property.dart';
import '../models/property_address.dart';
import '../viewmodels/property_form_viewmodel.dart';
import '../widgets/conflict_notice.dart';
import '../widgets/custom_fields_controller.dart';
import '../widgets/custom_fields_editor.dart';
import '../widgets/tag_picker.dart';

class const PropertyFormScreen({super.key, final String? defaultCountry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PropertyFormViewModel>();
    final title = viewModel.isEdition ? 'Modifier le bien' : 'Nouveau bien';
    final data = viewModel.state.dataOrNull;
    if (data != null) {
      return _PropertyFormBody(
        key: ValueKey(data.detail?.lockVersion),
        data: data,
        title: title,
        defaultCountry: defaultCountry,
      );
    }
    return SubPageScaffold(
      title: title,
      fallbackRoute: RouteName.agencyPropertiesHome,
      body: AsyncBody<PropertyFormData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) => const SizedBox.shrink(),
      ),
    );
  }
}

class const _PropertyFormBody({
  super.key,
  required final PropertyFormData data,
  required final String title,
  final String? defaultCountry,
}) extends StatefulWidget {
  @override
  State<_PropertyFormBody> createState() => _PropertyFormBodyState();
}

class _PropertyFormBodyState() extends State<_PropertyFormBody> {
  late final PropertyDetail? _detail = widget.data.detail;
  late final _name = TextEditingController(text: _detail?.name);
  late final _line1 = TextEditingController(text: _detail?.address.line1);
  late final _line2 = TextEditingController(text: _detail?.address.line2);
  late final _postal = TextEditingController(text: _detail?.address.postalCode);
  late final _city = TextEditingController(text: _detail?.address.city);
  late final CustomFieldsController _fields = CustomFieldsController(
    widget.data.fields,
    initial: _detail?.customFields ?? const {},
    currency: widget.data.currency,
  );
  late PropertyType _type = _detail?.type ?? PropertyType.building;
  late String _country =
      _detail?.address.country ?? _startingCountry(widget.defaultCountry);
  late final Set<String> _tags = {
    for (final tag in _detail?.tags ?? const <CatalogTag>[]) tag.id,
  };
  Map<String, String> _local = const {};

  static String _startingCountry(String? candidate) =>
      candidate != null && CountryCatalog.known(candidate)
      ? candidate
      : CountryCatalog.defaultCode;

  @override
  void dispose() {
    for (final controller in [_name, _line1, _line2, _postal, _city]) {
      controller.dispose();
    }
    _fields.dispose();
    super.dispose();
  }

  Map<String, String> _validate() {
    final postalRequired = !CountryCatalog.postalCodeOptional(_country);
    return {
      if (_name.text.trim().isEmpty) 'name': 'Le nom est obligatoire.',
      if (_line1.text.trim().isEmpty)
        'address.line1': 'La rue est obligatoire.',
      if (postalRequired && _postal.text.trim().isEmpty)
        'address.postal_code': 'Le code postal est obligatoire.',
      if (_city.text.trim().isEmpty)
        'address.city': 'La ville est obligatoire.',
      for (final entry in _fields.problems().entries)
        CustomFieldsEditor.errorKey(entry.key): entry.value,
    };
  }

  Future<void> _submit() async {
    final problems = _validate();
    setState(() => _local = problems);
    if (problems.isNotEmpty) return;
    final viewModel = context.read<PropertyFormViewModel>();
    final id = await viewModel.submit(
      PropertyDraft(
        name: _name.text,
        type: _type,
        address: PropertyAddress(
          line1: _line1.text,
          line2: _line2.text,
          postalCode: _postal.text,
          city: _city.text,
          country: _country,
        ),
        customFields: _fields.body(),
        tagIds: _tags.toList(),
      ),
    );
    if (id != null && mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PropertyFormViewModel>();
    final errors = viewModel.errors;
    String? error(String key) => _local[key] ?? errors.of(key);
    const shown = {
      'name',
      'type',
      'address.line1',
      'address.line2',
      'address.postal_code',
      'address.city',
      'address.country',
      'tag_ids',
    };
    final customErrors = {
      for (final field in widget.data.fields)
        field.key: ?_local[CustomFieldsEditor.errorKey(field.key)],
    };
    final unclaimed = errors.unclaimed({
      ...shown,
      for (final field in widget.data.fields)
        CustomFieldsEditor.errorKey(field.key),
    });
    final postalRequired = !CountryCatalog.postalCodeOptional(_country);
    return FormPage(
      title: widget.title,
      fallbackRoute: RouteName.agencyPropertiesHome,
      busy: viewModel.busy,
      error: viewModel.conflict ? null : unclaimed ?? viewModel.error,
      onSubmit: _submit,
      children: [
        if (viewModel.conflict)
          ConflictNotice(
            message: viewModel.error ?? 'Cette fiche a changé entre-temps.',
            onReload: viewModel.reloadAfterConflict,
          ),
        AppTextField(
          label: 'Nom du bien *',
          placeholder: 'Résidence Les Palmiers',
          controller: _name,
          errorText: error('name'),
          maxLength: 120,
          textInputAction: TextInputAction.next,
        ),
        SelectField<PropertyType>(
          label: 'Type de bien *',
          value: _type,
          errorText: error('type'),
          options: [
            for (final type in PropertyType.values)
              SelectOption(value: type, label: type.label),
          ],
          onChanged: (type) => setState(() => _type = type ?? _type),
        ),
        const FormGroupTitle('Adresse'),
        AppTextField(
          label: 'Rue *',
          placeholder: 'Numéro et nom de la rue',
          controller: _line1,
          errorText: error('address.line1'),
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Complément',
          placeholder: 'Bâtiment, étage, quartier',
          controller: _line2,
          errorText: error('address.line2'),
          textInputAction: TextInputAction.next,
        ),
        SelectField<String>(
          label: 'Pays *',
          value: _country,
          errorText: error('address.country'),
          searchFrom: 1,
          options: [
            for (final entry in CountryCatalog.entries)
              SelectOption(value: entry.code, label: entry.name),
          ],
          onChanged: (code) => setState(() => _country = code ?? _country),
        ),
        AppTextField(
          label: postalRequired ? 'Code postal *' : 'Code postal (facultatif)',
          placeholder: 'Code postal',
          controller: _postal,
          errorText: error('address.postal_code'),
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Ville *',
          placeholder: 'Ville',
          controller: _city,
          errorText: error('address.city'),
          textInputAction: TextInputAction.next,
        ),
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
      ],
    );
  }
}
