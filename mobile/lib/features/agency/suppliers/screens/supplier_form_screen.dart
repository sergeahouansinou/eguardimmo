import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/supplier_party.dart';
import '../models/supplier_profile.dart';
import '../viewmodels/supplier_form_viewmodel.dart';
import '../widgets/existing_party_picker.dart';
import '../widgets/new_party_fields.dart';
import '../widgets/party_draft.dart';
import '../widgets/supplier_profile_fields.dart';

enum _PartyMode(final String label) {
  existing('Contact existant'),
  create('Nouveau contact'),
}

class const SupplierFormScreen({super.key, final SupplierProfile? editing})
    extends StatefulWidget {
  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState() extends State<SupplierFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _draft = PartyDraft();
  late final _payment = TextEditingController(
    text: widget.editing?.paymentTermsDays?.toString() ?? '',
  );
  late final _note = TextEditingController(
    text: widget.editing?.internalNote ?? '',
  );
  late final Set<String> _trades = {...?widget.editing?.tradeTermIds};
  late bool _preferred = widget.editing?.preferred ?? false;
  _PartyMode _mode = _PartyMode.existing;
  PartyHit? _picked;
  bool _countryApplied = false;
  Map<String, List<String>> _serverErrors = const {};
  String? _error;
  String? _partyError;

  @override
  void dispose() {
    _draft.dispose();
    _payment.dispose();
    _note.dispose();
    super.dispose();
  }

  void _applyCountry(SupplierFormData data) {
    if (_countryApplied) return;
    _countryApplied = true;
    if (_draft.country.text.isEmpty) _draft.country.text = data.country ?? '';
  }

  SupplierInput _input() {
    final days = _payment.text.trim();
    final note = _note.text.trim();
    return SupplierInput(
      tradeTermIds: _trades.toList(),
      preferred: _preferred,
      paymentTermsDays: days.isEmpty ? null : int.parse(days),
      internalNote: note.isEmpty ? null : note,
      customFields: widget.editing?.customFields,
    );
  }

  Future<void> _submit(
    SupplierFormViewModel viewModel, {
    bool allowDuplicate = false,
  }) async {
    final editing = widget.editing;
    final hadServerErrors = _serverErrors.isNotEmpty;
    setState(() {
      _serverErrors = const {};
      _error = null;
      _partyError = null;
    });
    if (hadServerErrors) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    final fieldsValid = _formKey.currentState?.validate() ?? false;
    final needsParty =
        editing == null &&
        viewModel.createdParty == null &&
        _mode == _PartyMode.existing &&
        _picked == null;
    if (needsParty) {
      setState(() => _partyError = 'Sélectionnez un contact de l’annuaire.');
    }
    if (!fieldsValid || needsParty) return;
    final input = _input();
    final result = editing != null
        ? await viewModel.update(input)
        : await viewModel.create(
            existing: _mode == _PartyMode.existing ? _picked : null,
            newParty: _mode == _PartyMode.create ? _draft.toNewParty() : null,
            input: input,
            allowDuplicate: allowDuplicate,
          );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        _finish(viewModel, editing != null);
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _serverErrors = fieldErrors;
          _error = fieldErrors.isEmpty ? message : null;
        });
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _formKey.currentState?.validate(),
        );
      case WriteIgnored():
        break;
    }
  }

  void _finish(SupplierFormViewModel viewModel, bool edited) {
    final saved = viewModel.saved;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(edited ? 'Prestataire modifié.' : 'Prestataire créé.'),
      ),
    );
    if (edited || saved == null) {
      Navigator.of(context).pop(true);
    } else {
      Navigator.pushReplacementNamed<Object?, Object?>(
        context,
        RouteName.agencySupplier,
        arguments: ResourceArgs(saved.id),
        result: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierFormViewModel>();
    final editing = widget.editing;
    return SubPageScaffold(
      title: editing == null
          ? 'Nouveau prestataire'
          : 'Modifier le prestataire',
      fallbackRoute: RouteName.agencySuppliers,
      footer: viewModel.state.dataOrNull == null
          ? null
          : AppButton(
              label: editing == null
                  ? 'Créer le prestataire'
                  : 'Enregistrer les modifications',
              expanded: true,
              loading: viewModel.busy,
              onPressed: () => _submit(viewModel),
            ),
      body: AsyncBody<SupplierFormData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          _applyCountry(data);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (_error case final message?) ...[
                  InlineMessage(message: message),
                  if (viewModel.possibleDuplicate)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Vous pouvez aussi choisir le contact existant dans l’annuaire.',
                          ),
                          AppButton(
                            label: 'Créer quand même',
                            style: AppButtonStyle.outline,
                            onPressed: viewModel.busy
                                ? null
                                : () =>
                                      _submit(viewModel, allowDuplicate: true),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _partySection(viewModel),
                const SizedBox(height: AppSpacing.section),
                SupplierProfileFields(
                  terms: data.terms,
                  trades: _trades,
                  onToggleTrade: (id) => setState(
                    () => _trades.contains(id)
                        ? _trades.remove(id)
                        : _trades.add(id),
                  ),
                  preferred: _preferred,
                  onPreferred: (value) => setState(() => _preferred = value),
                  payment: _payment,
                  note: _note,
                  serverErrors: _serverErrors,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _partySection(SupplierFormViewModel viewModel) {
    final editing = widget.editing;
    final created = viewModel.createdParty;
    if (editing != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel(title: 'Contact de l’annuaire'),
          KeyValueRow(label: 'Nom', value: editing.name),
          Text(
            'Identité et coordonnées proviennent de l’annuaire ; modifiez-les '
            'depuis la fiche du contact.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
    }
    if (created != null) {
      return InlineMessage(
        message:
            'Le contact « ${created.name} » est créé. Il sera réutilisé si '
            'vous renvoyez le formulaire.',
        tone: PillTone.success,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        const SectionLabel(title: 'Contact de l’annuaire'),
        ChoiceWrap(
          children: [
            for (final mode in _PartyMode.values)
              AppChoiceChip(
                label: mode.label,
                selected: mode == _mode,
                onSelected: () => setState(() => _mode = mode),
              ),
          ],
        ),
        if (_mode == _PartyMode.existing)
          ExistingPartyPicker(
            selected: _picked,
            onSelect: (hit) => setState(() {
              _picked = hit;
              _partyError = null;
            }),
          )
        else
          NewPartyFields(
            draft: _draft,
            serverErrors: _serverErrors,
            onKind: (kind) => setState(() => _draft.kind = kind),
          ),
        if (_partyError case final message?)
          Text(
            message,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
