import 'package:flutter/material.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/tenant_input.dart';
import '../models/tenant_party.dart';
import '../viewmodels/tenants_viewmodels.dart';

/// Formulaire de création et de modification d'un locataire. Les contrôles
/// locaux évitent un aller-retour ; le serveur reste l'autorité et ses
/// messages s'affichent sous les champs concernés.
class const TenantForm({
  super.key,
  required final TenantFormViewModel viewModel,
  required final String fallbackRoute,
  final TenantProfile? profile,
}) extends StatefulWidget {
  @override
  State<TenantForm> createState() => _TenantFormState();
}

class _TenantFormState() extends State<TenantForm> {
  final _formKey = GlobalKey<FormState>();
  late final TenantInput _initial = widget.profile == null
      ? const TenantInput(kind: PartyKind.person)
      : TenantInput.from(widget.profile!);
  late PartyKind _kind = _initial.kind;
  late DateTime? _birthDate = _initial.birthDate;
  IdentifierScheme? _scheme;
  late final _lastName = TextEditingController(text: _initial.lastName);
  late final _firstName = TextEditingController(text: _initial.firstName);
  late final _company = TextEditingController(text: _initial.companyName);
  late final _email = TextEditingController(text: _initial.email);
  late final _phone = TextEditingController(text: _initial.phone);
  late final _profession = TextEditingController(text: _initial.profession);
  late final _line1 = TextEditingController(text: _initial.addressLine1);
  late final _line2 = TextEditingController(text: _initial.addressLine2);
  late final _postal = TextEditingController(text: _initial.postalCode);
  late final _city = TextEditingController(text: _initial.city);
  late final _idNumber = TextEditingController(text: _initial.idNumber);
  late final _note = TextEditingController(text: _initial.note);
  Map<String, List<String>> _server = const {};
  String? _banner;
  bool _saving = false;

  bool get _editing => widget.profile != null;

  @override
  void dispose() {
    for (final controller in [
      _lastName,
      _firstName,
      _company,
      _email,
      _phone,
      _profession,
      _line1,
      _line2,
      _postal,
      _city,
      _idNumber,
      _note,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  TenantInput _input() => TenantInput(
    kind: _kind,
    lastName: _lastName.text,
    firstName: _firstName.text,
    companyName: _company.text,
    birthDate: _birthDate,
    email: _email.text,
    phone: _phone.text,
    profession: _profession.text,
    note: _note.text,
    addressLine1: _line1.text,
    addressLine2: _line2.text,
    postalCode: _postal.text,
    city: _city.text,
    idScheme: _scheme,
    idNumber: _idNumber.text,
  );

  String? _check(String field, String? value, {bool required = false}) {
    if (required && (value ?? '').trim().isEmpty) return 'Ce champ est requis.';
    return _server[field]?.firstOrNull;
  }

  String? _checkEmail(String? value) {
    final text = (value ?? '').trim();
    if (text.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Adresse e-mail invalide.';
    }
    return _server['contact_points.0.value']?.firstOrNull;
  }

  String? _checkAddress(String field, String? value) {
    final partial =
        _line1.text.trim().isNotEmpty ||
        _postal.text.trim().isNotEmpty ||
        _city.text.trim().isNotEmpty;
    if (partial && (value ?? '').trim().isEmpty) return 'Adresse incomplète.';
    return _server['address.$field']?.firstOrNull;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _submit({bool allowDuplicate = false}) async {
    setState(() {
      _server = const {};
      _banner = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final result = await widget.viewModel.save(
      _input(),
      allowDuplicate: allowDuplicate,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_editing ? 'Fiche mise à jour.' : 'Locataire créé.'),
          ),
        );
        Navigator.of(context).pop(widget.viewModel.savedId);
      case WriteRefused(:final status, :final message, :final fieldErrors):
        if (!_editing && status == 409 && !allowDuplicate) {
          final proceed = await confirmAction(
            context,
            title: 'Doublon possible',
            message: 'Un contact de votre agence ressemble à celui-ci (même e-mail, téléphone ou pièce d’identité). Créer quand même cette fiche ?',
            confirmLabel: 'Créer quand même',
            keepLabel: 'Revenir',
            destructive: false,
          );
          if (proceed && mounted) await _submit(allowDuplicate: true);
          return;
        }
        setState(() {
          _server = fieldErrors;
          _banner = fieldErrors.isEmpty
              ? message
              : 'Corrigez les champs signalés.';
        });
        _formKey.currentState?.validate();
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final company = _kind == PartyKind.company;
    return SubPageScaffold(
      title: _editing ? 'Modifier le locataire' : 'Nouveau locataire',
      fallbackRoute: widget.fallbackRoute,
      footer: AppButton(
        label: _editing ? 'Enregistrer' : 'Créer le locataire',
        expanded: true,
        loading: _saving,
        onPressed: _saving ? null : _submit,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (_banner case final message?) ...[
              InlineMessage(message: message),
              const SizedBox(height: AppSpacing.md),
            ],
            if (!_editing) ...[
              ChoiceWrap(
                children: [
                  for (final kind in PartyKind.values)
                    AppChoiceChip(
                      label: kind.label,
                      selected: kind == _kind,
                      onSelected: () => setState(() {
                        _kind = kind;
                        _scheme = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            const SectionLabel(title: 'Identité'),
            if (company)
              _field(
                'Raison sociale',
                'Ex. : SCI Les Lilas',
                _company,
                (v) => _check('company_name', v, required: true),
              )
            else ...[
              _field(
                'Nom',
                'Ex. : Hernandez',
                _lastName,
                (v) => _check('last_name', v, required: true),
              ),
              _field(
                'Prénom',
                'Ex. : Camille',
                _firstName,
                (v) => _check('first_name', v, required: true),
              ),
              AppButton(
                label: _birthDate == null
                    ? 'Date de naissance (facultatif)'
                    : 'Né(e) le ${Formatters.dateLong(_birthDate!)}',
                style: AppButtonStyle.outline,
                expanded: true,
                onPressed: _pickBirthDate,
              ),
              if (_server['birth_date']?.firstOrNull case final error?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(error),
                ),
              const SizedBox(height: AppSpacing.md),
              _field(
                'Profession (facultatif)',
                'Ex. : Infirmière',
                _profession,
                (v) => _check('profession', v),
              ),
            ],
            const SectionLabel(title: 'Coordonnées'),
            _field(
              'E-mail',
              'Ex. : camille.hernandez@example.com',
              _email,
              _checkEmail,
              keyboard: TextInputType.emailAddress,
            ),
            _field(
              'Téléphone',
              'Ex. : +33 6 12 34 56 78',
              _phone,
              (v) => _server['contact_points.1.value']?.firstOrNull,
              keyboard: TextInputType.phone,
            ),
            _field(
              'Adresse',
              'Ex. : 12 rue des Lilas',
              _line1,
              (v) => _checkAddress('line1', v),
            ),
            _field(
              'Complément (facultatif)',
              'Ex. : Bâtiment B, 3e étage',
              _line2,
              (v) => _check('address.line2', v),
            ),
            _field(
              'Code postal',
              'Ex. : 75011',
              _postal,
              (v) => _checkAddress('postal_code', v),
            ),
            _field(
              'Ville',
              'Ex. : Paris',
              _city,
              (v) => _checkAddress('city', v),
            ),
            if (!_editing) ...[
              const SectionLabel(title: 'Pièce justificative (facultatif)'),
              ChoiceWrap(
                children: [
                  for (final scheme in IdentifierScheme.forKind(_kind))
                    AppChoiceChip(
                      label: scheme.label,
                      selected: scheme == _scheme,
                      onSelected: () => setState(
                        () => _scheme = scheme == _scheme ? null : scheme,
                      ),
                    ),
                ],
              ),
              if (_scheme != null) ...[
                const SizedBox(height: AppSpacing.md),
                _field(
                  'Numéro',
                  'Ex. : 12AB34567',
                  _idNumber,
                  (v) => _check('identifiers.0.value', v, required: true),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
            ],
            const SectionLabel(title: 'Note interne (facultatif)'),
            AppTextField(
              label: 'Note',
              placeholder: 'Ex. : préfère être contacté le matin',
              controller: _note,
              maxLines: 3,
              maxLength: 2000,
              validator: (v) => _check('note', v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    String label,
    String placeholder,
    TextEditingController controller,
    String? Function(String?) validator, {
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: AppTextField(
      label: label,
      placeholder: placeholder,
      controller: controller,
      validator: validator,
      keyboardType: keyboard,
    ),
  );
}
