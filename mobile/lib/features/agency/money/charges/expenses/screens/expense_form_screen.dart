import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/reauth/reauth_guard.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/services/photo_picker.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_text_field.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../widgets/amount_field.dart';
import '../../../widgets/date_field.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../../common/viewmodels/charges_choices_viewmodel.dart';
import '../../common/widgets/charges_org_page.dart';
import '../../regularization/widgets/regularization_text.dart';
import '../../regularization/widgets/select_field.dart';
import '../models/expense_input.dart';
import '../viewmodels/new_expense_viewmodel.dart';
import '../widgets/proof_photo_zone.dart';

class const ExpenseFormScreen({super.key}) extends StatefulWidget {
  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState() extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _payee = TextEditingController();
  final _reference = TextEditingController();
  final _total = TextEditingController();
  final _tax = TextEditingController();
  final _recoverable = TextEditingController();
  String? _propertyId;
  String? _unitId;
  List<UnitChoice> _units = const [];
  String? _unitsError;
  String? _categoryId;
  String? _rubric;
  ExpenseKind _kind = ExpenseKind.payment;
  ExpenseSettlement? _settlement;
  DateTime? _documentOn;
  DateTime? _serviceFrom;
  DateTime? _serviceTo;
  DateTime? _paidOn;
  ExpenseDocument? _document;
  String? _photoError;
  String? _error;
  WriteRefused? _refused;

  @override
  void dispose() {
    for (final c in [_payee, _reference, _total, _tax, _recoverable]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _field(String name) => RegularizationText.field(_refused, name);

  Future<void> _chooseProperty(String? id) async {
    setState(() {
      _propertyId = id;
      _unitId = null;
      _units = const [];
      _unitsError = null;
    });
    if (id == null) return;
    try {
      final units = await context.read<ChargesChoicesViewModel>().unitsOf(id);
      if (mounted && _propertyId == id) setState(() => _units = units);
    } on ApiException catch (error) {
      if (mounted && _propertyId == id) {
        setState(() => _unitsError = ApiErrorText.of(error));
      }
    }
  }

  Future<void> _pick(PhotoSource source) async {
    setState(() => _photoError = null);
    final photo = await context.read<PhotoPicker>().pick(source);
    if (photo == null || !mounted) return;
    final document = ExpenseDocument.tryOf(photo.bytes);
    setState(() {
      _document = document;
      if (document == null) {
        _photoError = 'Ce format d’image n’est pas accepté.';
      }
    });
  }

  ExpenseInput? _build(String currency) {
    final settlement = _settlement;
    final total = AmountField.read(_total, currency);
    final tax = AmountField.read(_tax, currency) ?? 0;
    final recoverable = AmountField.read(_recoverable, currency) ?? 0;
    if (_propertyId == null ||
        _categoryId == null ||
        settlement == null ||
        _documentOn == null ||
        _serviceFrom == null ||
        _serviceTo == null ||
        total == null) {
      return null;
    }
    return ExpenseInput(
      propertyId: _propertyId!,
      unitId: _unitId,
      kind: _kind,
      categoryTermId: _categoryId!,
      payeeLabel: _payee.text.trim(),
      reference: _reference.text.trim(),
      documentOn: _documentOn!,
      serviceFrom: _serviceFrom!,
      serviceToInclusive: _serviceTo!,
      totalGross: total,
      taxAmount: tax,
      recoverableAmount: recoverable,
      recoverableRubric: _rubric,
      settlement: settlement,
      paidOn: _paidOn,
      document: _document,
    );
  }

  String? _validate(String currency) {
    if (_propertyId == null) return 'Choisissez le bien.';
    if (_categoryId == null) return 'Choisissez la catégorie.';
    if (_settlement == null) return 'Choisissez le mode de règlement.';
    if (_documentOn == null) return 'Indiquez la date de la pièce.';
    if (_serviceFrom == null || _serviceTo == null) {
      return 'Indiquez la période de service.';
    }
    if (_serviceTo!.isBefore(_serviceFrom!)) {
      return 'Le dernier jour de service précède le premier.';
    }
    final total = AmountField.read(_total, currency);
    final recoverable = AmountField.read(_recoverable, currency) ?? 0;
    if (total != null && recoverable > total) {
      return 'Le montant récupérable dépasse le total.';
    }
    if (recoverable > 0 && _rubric == null) {
      return 'Choisissez la rubrique de charges récupérables.';
    }
    if (_settlement!.needsDocument && _document == null) {
      return 'Ce mode de règlement demande un justificatif : ajoutez une photo.';
    }
    return null;
  }

  Future<void> _submit(NewExpenseViewModel viewModel, String currency) async {
    final valid = _formKey.currentState!.validate();
    final problem = _validate(currency);
    if (!valid || problem != null) {
      setState(() => _error = problem ?? 'Corrigez les champs signalés.');
      return;
    }
    final input = _build(currency);
    if (input == null) return;
    setState(() {
      _error = null;
      _refused = null;
    });
    final result = await viewModel.record(
      input,
      (action) => ReauthGuard.runWrite(context, action),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        if (viewModel.pendingApproval) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Dépense enregistrée, en attente de validation.'),
            ),
          );
        }
        await Navigator.pushReplacementNamed<Object?, Object?>(
          context,
          ChargesRoutes.expense,
          arguments: ResourceArgs(viewModel.createdId!),
        );
      case WriteRefused():
        setState(() {
          _refused = result;
          _error = RegularizationText.refusal(result);
        });
      case WriteIgnored():
        break;
    }
  }

  List<ExpenseSettlement> _allowed(bool thirdParty) => [
    for (final s in ExpenseSettlement.values)
      if (thirdParty || !s.movesThirdPartyFunds) s,
  ];

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<NewExpenseViewModel>();
    final choices = context.chargesChoices;
    final permissions = context.chargesPermissions;
    return SubPageScaffold(
      title: 'Nouvelle dépense',
      fallbackRoute: ChargesRoutes.expenseRegister,
      footer: AppButton(
        label: 'Enregistrer la dépense',
        expanded: true,
        loading: viewModel.busy,
        onPressed: viewModel.busy || choices == null
            ? null
            : () => _submit(viewModel, choices.currency),
      ),
      body: choices == null
          ? const Padding(
              padding: EdgeInsets.all(AppSpacing.screenGutter),
              child: InlineMessage(
                message: 'Chargement des biens et des catégories…',
                tone: PillTone.info,
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                children: [
                  if (_error case final message?) ...[
                    InlineMessage(message: message),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _fields(choices, permissions.thirdParty),
                ],
              ),
            ),
    );
  }

  Widget _fields(ChargesChoices choices, bool thirdParty) {
    final settlement = _settlement;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        SelectField<String>(
          label: 'Bien',
          value: _propertyId,
          placeholder: 'Choisir un bien',
          options: [for (final p in choices.properties) (p.id, p.name)],
          errorText: _field('property_id'),
          onChanged: _chooseProperty,
        ),
        if (_unitsError case final message?) InlineMessage(message: message),
        if (_units.isNotEmpty)
          SelectField<String>(
            label: 'Lot (facultatif)',
            value: _unitId,
            emptyLabel: 'Tout le bien',
            options: [for (final u in _units) (u.id, u.reference)],
            errorText: _field('unit_id'),
            onChanged: (value) => setState(() => _unitId = value),
          ),
        SelectField<ExpenseKind>(
          label: 'Nature',
          value: _kind,
          options: [for (final k in ExpenseKind.values) (k, k.label)],
          onChanged: (value) =>
              setState(() => _kind = value ?? ExpenseKind.payment),
        ),
        SelectField<String>(
          label: 'Catégorie',
          value: _categoryId,
          placeholder: 'Choisir une catégorie',
          options: [for (final c in choices.categories) (c.id, c.label)],
          errorText: _field('category_term_id'),
          onChanged: (value) => setState(() {
            _categoryId = value;
            final term = choices.categories
                .where((c) => c.id == value)
                .firstOrNull;
            if (term != null && term.recoverableByDefault && _rubric == null) {
              _rubric = choices.rubrics.firstOrNull?.key;
            }
          }),
        ),
        AppTextField(
          label: 'Fournisseur (facultatif)',
          placeholder: 'Ex. Veolia Eau',
          controller: _payee,
          maxLength: 120,
          errorText: _field('payee_label'),
        ),
        AppTextField(
          label: 'Référence de la pièce (facultatif)',
          placeholder: 'Ex. F-2026-118',
          controller: _reference,
          maxLength: 64,
          errorText: _field('reference'),
        ),
        DateField(
          label: 'Date de la pièce',
          value: _documentOn,
          errorText: _field('document_on'),
          onChanged: (value) => setState(() => _documentOn = value),
        ),
        DateField(
          label: 'Premier jour du service',
          value: _serviceFrom,
          errorText: _field('service_from'),
          onChanged: (value) => setState(() => _serviceFrom = value),
        ),
        DateField(
          label: 'Dernier jour du service',
          value: _serviceTo,
          errorText: _field('service_to'),
          onChanged: (value) => setState(() => _serviceTo = value),
        ),
        AmountField(
          controller: _total,
          currency: choices.currency,
          label: 'Total TTC',
          errorText: _field('total_gross'),
        ),
        AmountField(
          controller: _tax,
          currency: choices.currency,
          label: 'dont TVA',
          required: false,
          errorText: _field('tax_amount'),
        ),
        AmountField(
          controller: _recoverable,
          currency: choices.currency,
          label: 'Récupérable sur les locataires',
          required: false,
          errorText: _field('recoverable_amount'),
        ),
        SelectField<String>(
          label: 'Rubrique des charges récupérables',
          value: _rubric,
          emptyLabel: 'Aucune',
          options: [for (final r in choices.rubrics) (r.key, r.label)],
          errorText: _field('recoverable_rubric'),
          onChanged: (value) => setState(() => _rubric = value),
        ),
        SelectField<ExpenseSettlement>(
          label: 'Règlement',
          value: settlement,
          placeholder: 'Choisir un mode de règlement',
          options: [for (final s in _allowed(thirdParty)) (s, s.label)],
          errorText: _field('settlement'),
          onChanged: (value) => setState(() => _settlement = value),
        ),
        if (settlement != null)
          Text(settlement.hint, style: Theme.of(context).textTheme.bodySmall),
        DateField(
          label: 'Payée le (facultatif)',
          value: _paidOn,
          errorText: _field('paid_on'),
          onChanged: (value) => setState(() => _paidOn = value),
        ),
        ProofPhotoZone(
          title: _document == null
              ? 'Justificatif'
              : 'Justificatif prêt à l’envoi',
          error: _photoError ?? _field('document'),
          onPick: _pick,
        ),
      ],
    );
  }
}
