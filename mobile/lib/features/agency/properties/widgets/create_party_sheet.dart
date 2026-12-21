import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../forms/select_field.dart';
import '../../shared/lookup_models.dart';
import '../../shared/lookup_service.dart';

Future<SelectOption<PartyOption>?> showCreatePartySheet(
  BuildContext context, {
  required LookupService lookup,
  required String organization,
}) => showAppSheet<SelectOption<PartyOption>>(
  context,
  builder: (_) => _CreatePartySheet(lookup: lookup, organization: organization),
);

class const _CreatePartySheet({
  required final LookupService lookup,
  required final String organization,
}) extends StatefulWidget {
  @override
  State<_CreatePartySheet> createState() => _CreatePartySheetState();
}

class _CreatePartySheetState() extends State<_CreatePartySheet> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  String? _firstError;
  String? _lastError;
  String? _emailError;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    setState(() {
      _firstError = Validators.required(_first.text);
      _lastError = Validators.required(_last.text);
      _emailError = email.isEmpty ? null : Validators.email(email);
      _error = null;
    });
    if (_firstError != null || _lastError != null || _emailError != null) {
      return;
    }
    setState(() => _busy = true);
    try {
      final party = await widget.lookup.createParty(
        widget.organization,
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        email: email,
        phone: _phone.text.trim(),
      );
      if (mounted) {
        Navigator.of(context).pop(
          SelectOption(value: party, label: party.name, hint: party.contact),
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = ApiErrorText.of(error));
    } on Exception {
      if (mounted) setState(() => _error = AsyncViewModel.genericFailure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FormSheet(
    title: 'Nouveau contact',
    submitLabel: _busy ? 'Création…' : 'Créer le contact',
    error: _error,
    onSubmit: _submit,
    children: [
      AppTextField(
        label: 'Prénom',
        placeholder: 'Prénom',
        controller: _first,
        errorText: _firstError,
        textInputAction: TextInputAction.next,
      ),
      AppTextField(
        label: 'Nom',
        placeholder: 'Nom',
        controller: _last,
        errorText: _lastError,
        textInputAction: TextInputAction.next,
      ),
      AppTextField(
        label: 'E-mail (facultatif)',
        placeholder: 'nom@exemple.com',
        controller: _email,
        errorText: _emailError,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
      ),
      AppTextField(
        label: 'Téléphone (facultatif)',
        placeholder: '+229 01 00 00 00 00',
        controller: _phone,
        keyboardType: TextInputType.phone,
      ),
    ],
  );
}
