import 'package:flutter/material.dart';

import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/api_error_text.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../forms/select_field.dart';
import '../../../shared/lookup_models.dart';
import '../../../shared/lookup_service.dart';

Future<SelectOption<PartyOption>?> showNewContactSheet(
  BuildContext context, {
  required LookupService lookup,
  required String organization,
}) => showAppSheet<SelectOption<PartyOption>>(
  context,
  builder: (_) => _NewContact(lookup: lookup, organization: organization),
);

class const _NewContact({
  required final LookupService lookup,
  required final String organization,
}) extends StatefulWidget {
  @override
  State<_NewContact> createState() => _NewContactState();
}

class _NewContactState() extends State<_NewContact> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;
  String? _missing;
  bool _busy = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  String? _of(String key) => _fieldErrors[key]?.firstOrNull;

  Future<void> _submit() async {
    if (_busy) return;
    if (_first.text.trim().isEmpty || _last.text.trim().isEmpty) {
      setState(() => _missing = 'Indiquez le prénom et le nom du contact.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _missing = null;
      _fieldErrors = const {};
    });
    try {
      final party = await widget.lookup.createParty(
        widget.organization,
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(
        SelectOption<PartyOption>(
          value: party,
          label: party.name,
          hint: party.contact,
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _fieldErrors = error.fieldErrors;
          _error = ApiErrorText.of(error);
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AsyncViewModel.genericFailure;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      Semantics(
        header: true,
        child: Text(
          'Nouveau contact',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      AppTextField(
        label: 'Prénom',
        placeholder: 'Awa',
        controller: _first,
        errorText: _of('first_name'),
      ),
      AppTextField(
        label: 'Nom',
        placeholder: 'Diallo',
        controller: _last,
        errorText: _of('last_name'),
      ),
      AppTextField(
        label: 'E-mail (facultatif)',
        placeholder: 'awa.diallo@exemple.fr',
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        errorText: _of('contact_points.0.value'),
      ),
      AppTextField(
        label: 'Téléphone (facultatif)',
        placeholder: '06 12 34 56 78',
        controller: _phone,
        keyboardType: TextInputType.phone,
      ),
      if (_missing ?? _error case final message?)
        InlineMessage(message: message),
      AppButton(
        label: 'Créer le contact',
        expanded: true,
        loading: _busy,
        onPressed: _submit,
      ),
    ],
  );
}
