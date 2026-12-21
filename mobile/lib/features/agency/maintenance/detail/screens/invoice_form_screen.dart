import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../models/intervention_detail.dart';
import '../../../viewmodels/agency_intervention_viewmodel.dart';
import '../models/detail_commands.dart';
import '../models/tax_rate.dart';
import '../services/document_picker.dart';
import '../services/intervention_work_service.dart';
import '../viewmodels/document_slot.dart';
import '../viewmodels/form_submission.dart';
import '../viewmodels/invoice_tax_input.dart';
import '../viewmodels/tax_rates_viewmodel.dart';
import '../widgets/date_field.dart';
import '../widgets/detail_form_page.dart';
import '../widgets/document_field.dart';
import '../widgets/invoice_tax_editor.dart';

const _maxTaxes = 8;

class const InvoiceFormScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rates = context.watch<TaxRatesViewModel>();
    return DetailFormPage(
      title: 'Enregistrer une facture',
      builder: (context, detail, viewModel) => AsyncBody<List<TaxRateOption>>(
        state: rates.state,
        onRetry: rates.load,
        builder: (context, options) =>
            _InvoiceForm(detail: detail, viewModel: viewModel, rates: options),
      ),
    );
  }
}

class const _InvoiceForm({
  required final InterventionDetail detail,
  required final AgencyInterventionViewModel viewModel,
  required final List<TaxRateOption> rates,
}) extends StatefulWidget {
  @override
  State<_InvoiceForm> createState() => _InvoiceFormState();
}

class _InvoiceFormState()
    extends State<_InvoiceForm>
    with FormSubmission<_InvoiceForm> {
  late final InterventionWorkService _service;
  late final DocumentSlot _slot;
  final _number = TextEditingController();
  DateTime? _invoiceOn = dayOf(DateTime.now());
  DateTime? _dueOn;
  late final List<InvoiceTaxInput> _taxes = [
    InvoiceTaxInput(taxKey: _options.firstOrNull?.key),
  ];
  String? _localError;

  @override
  void initState() {
    super.initState();
    _service = context.read<InterventionWorkService>();
    _slot = DocumentSlot(
      _service,
      widget.viewModel.organization,
      widget.viewModel.id,
      UploadKind.invoice,
      context.read<DocumentPicker>(),
    );
  }

  @override
  void dispose() {
    _number.dispose();
    for (final tax in _taxes) {
      tax.dispose();
    }
    _slot.dispose();
    super.dispose();
  }

  List<TaxRateOption> get _options => [
    for (final rate in widget.rates)
      if (rate.availableFor(
        widget.detail.place?.country,
        _invoiceOn ?? DateTime.now(),
      ))
        rate,
  ];

  InvoiceDraft? _validate() {
    final options = _options;
    final number = _number.text.trim();
    String? problem;
    if (!_slot.hasDocument) {
      problem = 'Ajoutez le PDF de la facture.';
    } else if (number.isEmpty) {
      problem = 'Le numéro de facture est requis.';
    } else if (_invoiceOn == null) {
      problem = 'Choisissez la date de la facture.';
    } else if (_dueOn != null && _dueOn!.isBefore(_invoiceOn!)) {
      problem = 'L’échéance ne peut pas précéder la facture.';
    } else if (options.isEmpty) {
      problem = 'Aucun taux de TVA applicable à cette date.';
    }
    final drafts = <InvoiceTaxDraft>[];
    for (final tax in _taxes) {
      final draft = tax.draft(widget.detail.currency, options);
      if (draft != null) drafts.add(draft);
    }
    if (problem == null && drafts.length != _taxes.length) {
      problem = 'Corrigez la ventilation signalée.';
    }
    if (problem == null &&
        drafts.map((d) => d.taxRateKey).toSet().length != drafts.length) {
      problem = 'Un taux de TVA ne peut figurer qu’une fois.';
    }
    setState(() => _localError = problem);
    if (problem != null) return null;
    return InvoiceDraft(
      number: number,
      invoiceOn: _invoiceOn!,
      fileId: '',
      taxes: drafts,
      dueOn: _dueOn,
    );
  }

  Future<void> _save() async {
    final preview = _validate();
    if (preview == null) return;
    final currency = widget.detail.currency;
    final gross = preview.taxes.fold<int>(0, (sum, t) => sum + t.base + t.tax);
    final confirmed = await confirmAction(
      context,
      title: 'Enregistrer cette facture ?',
      message:
          'Facture ${preview.number} du ${Formatters.dateLong(preview.invoiceOn)} : ${Formatters.money(gross, currency: currency)} TTC. Le serveur contrôle la ventilation et le montant engagé.',
      confirmLabel: 'Confirmer la facture',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final viewModel = widget.viewModel;
    final done = await submit(
      () => viewModel.act(
        'invoice-save|${jsonEncode(preview.toJson(''))}|${_slot.label}',
        (_, key) async {
          final fileId = await _slot.ensureUploaded();
          await _service.createInvoice(
            viewModel.organization,
            viewModel.id,
            preview.withFile(fileId),
            idempotencyKey: key,
          );
        },
      ),
      'Facture enregistrée.',
    );
    if (done && mounted) Navigator.of(context).pop(true);
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currency = widget.detail.currency;
    final options = _options;
    final today = dayOf(DateTime.now());
    final busy = widget.viewModel.busy;
    final error = _localError ?? formError;
    Widget under(String key) => switch (fieldError(key)) {
      final message? => Text(
        message,
        style: TextStyle(color: theme.colorScheme.error),
      ),
      null => const SizedBox.shrink(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Text(
          '${widget.detail.summary.reference} · ${widget.detail.summary.supplierName ?? 'Prestataire'}',
          style: theme.textTheme.bodySmall,
        ),
        DocumentField(
          slot: _slot,
          label: 'PDF de la facture',
          error: fieldError('file_id'),
        ),
        AppTextField(
          label: 'Numéro de facture',
          placeholder: 'Ex. : F-2026-031',
          controller: _number,
          maxLength: 60,
        ),
        under('number'),
        DateField(
          label: 'Date de la facture',
          value: _invoiceOn,
          firstDate: DateTime(today.year - 2, today.month, today.day),
          lastDate: today,
          onChanged: (date) => setState(() => _invoiceOn = date),
        ),
        under('invoice_on'),
        DateField(
          label: 'Échéance (facultative)',
          value: _dueOn,
          firstDate: _invoiceOn ?? today,
          lastDate: DateTime(today.year + 3, today.month, today.day),
          clearable: true,
          onChanged: (date) => setState(() => _dueOn = date),
        ),
        under('due_on'),
        if (options.isEmpty)
          const InlineMessage(
            message: 'Aucun taux de TVA n’est applicable à cette date.',
          ),
        for (var i = 0; i < _taxes.length; i++)
          InvoiceTaxEditor(
            key: ObjectKey(_taxes[i]),
            position: i + 1,
            input: _taxes[i],
            currency: currency,
            rates: options,
            onChanged: _refresh,
            onRemove: _taxes.length > 1
                ? () => setState(() => _taxes.removeAt(i).dispose())
                : null,
          ),
        if (_taxes.length < _maxTaxes)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Ajouter un taux',
              style: AppButtonStyle.outline,
              onPressed: () => setState(
                () => _taxes.add(
                  InvoiceTaxInput(taxKey: options.firstOrNull?.key),
                ),
              ),
            ),
          ),
        if (error != null) InlineMessage(message: error),
        for (final message in unplacedErrors(const {
          'file_id',
          'number',
          'invoice_on',
          'due_on',
        }))
          InlineMessage(message: message),
        AppButton(
          label: 'Enregistrer la facture',
          expanded: true,
          loading: busy,
          onPressed: busy ? null : _save,
        ),
      ],
    );
  }
}
