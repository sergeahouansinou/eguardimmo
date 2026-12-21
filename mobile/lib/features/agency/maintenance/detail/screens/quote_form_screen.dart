import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../models/intervention_detail.dart';
import '../../../models/intervention_parts.dart';
import '../../../viewmodels/agency_intervention_viewmodel.dart';
import '../models/detail_commands.dart';
import '../models/tax_rate.dart';
import '../services/document_picker.dart';
import '../services/intervention_work_service.dart';
import '../viewmodels/document_slot.dart';
import '../viewmodels/form_submission.dart';
import '../viewmodels/quote_line_input.dart';
import '../viewmodels/tax_rates_viewmodel.dart';
import '../widgets/date_field.dart';
import '../widgets/detail_form_page.dart';
import '../widgets/document_field.dart';
import '../widgets/quote_line_editor.dart';
import '../widgets/totals_preview.dart';

const _maxLines = 50;

class const QuoteFormScreen({super.key, final String? quoteId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rates = context.watch<TaxRatesViewModel>();
    return DetailFormPage(
      title: quoteId == null ? 'Nouveau devis' : 'Modifier le devis',
      builder: (context, detail, viewModel) => AsyncBody<List<TaxRateOption>>(
        state: rates.state,
        onRetry: rates.load,
        builder: (context, options) => _QuoteForm(
          detail: detail,
          viewModel: viewModel,
          rates: options,
          quoteId: quoteId,
        ),
      ),
    );
  }
}

class const _QuoteForm({
  required final InterventionDetail detail,
  required final AgencyInterventionViewModel viewModel,
  required final List<TaxRateOption> rates,
  final String? quoteId,
}) extends StatefulWidget {
  @override
  State<_QuoteForm> createState() => _QuoteFormState();
}

class _QuoteFormState()
    extends State<_QuoteForm>
    with FormSubmission<_QuoteForm> {
  late final InterventionWorkService _service;
  late final DocumentSlot _slot;
  late final InterventionQuote? _existing;
  late final _reference = TextEditingController(
    text: _existing?.reference ?? '',
  );
  late final _message = TextEditingController(text: _existing?.message ?? '');
  late QuoteKind _kind = _existing?.kind ?? QuoteKind.initial;
  late DateTime? _issuedOn = _existing?.issuedOn ?? dayOf(DateTime.now());
  late DateTime? _validUntil = _existing?.validUntil;
  late DateTime? _proposedOn = _existing?.proposedOn;
  late final List<QuoteLineInput> _lines;
  String? _localError;
  String? _documentError;
  bool _loadingFile = false;

  @override
  void initState() {
    super.initState();
    final viewModel = widget.viewModel;
    _service = context.read<InterventionWorkService>();
    _slot = DocumentSlot(
      _service,
      viewModel.organization,
      viewModel.id,
      UploadKind.quote,
      context.read<DocumentPicker>(),
    );
    _existing = widget.quoteId == null
        ? null
        : widget.detail.quotes
              .where((quote) => quote.id == widget.quoteId)
              .firstOrNull;
    final currency = widget.detail.currency;
    final existing = _existing;
    _lines = existing != null && existing.lines.isNotEmpty
        ? [
            for (final line in existing.lines)
              QuoteLineInput.from(line, currency, widget.rates),
          ]
        : [QuoteLineInput(taxKey: _options.firstOrNull?.key)];
    if (existing != null) _loadExistingFile(existing);
  }

  Future<void> _loadExistingFile(InterventionQuote quote) async {
    setState(() => _loadingFile = true);
    try {
      final fileId = await _service.quoteFileId(
        widget.viewModel.organization,
        quote.id,
      );
      _slot.useExisting(fileId, 'Devis ${quote.reference}');
    } on Exception {
      _documentError = 'La pièce actuelle du devis est illisible : choisissez de nouveau le PDF.';
    }
    if (mounted) setState(() => _loadingFile = false);
  }

  @override
  void dispose() {
    _reference.dispose();
    _message.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    _slot.dispose();
    super.dispose();
  }

  List<TaxRateOption> get _options => [
    for (final rate in widget.rates)
      if (rate.availableFor(
        widget.detail.place?.country,
        _issuedOn ?? DateTime.now(),
      ))
        rate,
  ];

  QuoteDraft? _validate() {
    final options = _options;
    final reference = _reference.text.trim();
    String? problem;
    if (!_slot.hasDocument) {
      problem = 'Ajoutez le PDF du devis.';
    } else if (reference.isEmpty) {
      problem = 'La référence du devis est requise.';
    } else if (_issuedOn == null) {
      problem = 'Choisissez la date d’émission.';
    } else if (_validUntil != null && _validUntil!.isBefore(_issuedOn!)) {
      problem = 'La validité ne peut pas précéder l’émission.';
    } else if (options.isEmpty) {
      problem = 'Aucun taux de TVA applicable à cette date.';
    }
    final drafts = <QuoteLineDraft>[];
    for (final line in _lines) {
      final draft = line.draft(widget.detail.currency, options);
      if (draft != null) drafts.add(draft);
    }
    if (problem == null && drafts.length != _lines.length) {
      problem = 'Corrigez les lignes signalées.';
    }
    setState(() => _localError = problem);
    if (problem != null) return null;
    return QuoteDraft(
      reference: reference,
      kind: _kind,
      issuedOn: _issuedOn!,
      fileId: '',
      lines: drafts,
      validUntil: _validUntil,
      proposedOn: _proposedOn,
      message: _message.text.trim(),
    );
  }

  Future<void> _save() async {
    final preview = _validate();
    if (preview == null) return;
    final totals = QuoteTotals.of(preview.lines);
    final confirmed = await confirmAction(
      context,
      title: widget.quoteId == null
          ? 'Enregistrer ce devis ?'
          : 'Enregistrer les modifications du devis ?',
      message:
          'Devis ${preview.reference} (${preview.kind.label.toLowerCase()}), ${preview.lines.length} ligne(s), environ ${totalText(totals.gross, widget.detail.currency)} TTC. Le serveur recalcule les totaux.',
      confirmLabel: 'Confirmer le devis',
      keepLabel: 'Revenir',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    final viewModel = widget.viewModel;
    final quoteId = widget.quoteId;
    final done = await submit(
      () => viewModel.act(
        'quote-save|${quoteId ?? 'new'}|${jsonEncode(preview.toJson())}|${_slot.label}',
        (_, _) async {
          final fileId = await _slot.ensureUploaded();
          final draft = preview.withFile(fileId);
          if (quoteId == null) {
            await _service.createQuote(
              viewModel.organization,
              viewModel.id,
              draft,
            );
          } else {
            await _service.updateQuote(
              viewModel.organization,
              viewModel.id,
              quoteId,
              draft,
            );
          }
        },
      ),
      'Devis enregistré.',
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
    final issued = _issuedOn ?? today;
    final busy = widget.viewModel.busy || _loadingFile;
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
          label: 'PDF du devis',
          error: _documentError ?? fieldError('file_id'),
        ),
        AppTextField(
          label: 'Référence du devis',
          placeholder: 'Ex. : DEV-2026-014',
          controller: _reference,
          maxLength: 60,
        ),
        under('reference'),
        Text('Type', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final kind in QuoteKind.values)
              AppChoiceChip(
                label: kind.label,
                selected: kind == _kind,
                onSelected: () => setState(() => _kind = kind),
              ),
          ],
        ),
        under('kind'),
        DateField(
          label: 'Date d’émission',
          value: _issuedOn,
          firstDate: DateTime(today.year - 2, today.month, today.day),
          lastDate: today,
          onChanged: (date) => setState(() => _issuedOn = date),
        ),
        under('issued_on'),
        DateField(
          label: 'Valable jusqu’au (facultatif)',
          value: _validUntil,
          firstDate: issued,
          lastDate: DateTime(today.year + 3, today.month, today.day),
          clearable: true,
          onChanged: (date) => setState(() => _validUntil = date),
        ),
        under('valid_until'),
        DateField(
          label: 'Date d’exécution proposée (facultative)',
          value: _proposedOn,
          firstDate: today,
          lastDate: DateTime(today.year + 3, today.month, today.day),
          clearable: true,
          onChanged: (date) => setState(() => _proposedOn = date),
        ),
        under('proposed_on'),
        AppTextField(
          label: 'Message du prestataire (facultatif)',
          placeholder: 'Ex. : intervention possible sous 8 jours',
          controller: _message,
          maxLines: 3,
          maxLength: 1000,
        ),
        if (options.isEmpty)
          const InlineMessage(
            message: 'Aucun taux de TVA n’est applicable à cette date.',
          ),
        for (var i = 0; i < _lines.length; i++)
          QuoteLineEditor(
            key: ObjectKey(_lines[i]),
            position: i + 1,
            input: _lines[i],
            currency: currency,
            rates: options,
            onChanged: _refresh,
            onRemove: _lines.length > 1
                ? () => setState(() => _lines.removeAt(i).dispose())
                : null,
          ),
        if (_lines.length < _maxLines)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Ajouter une ligne',
              style: AppButtonStyle.outline,
              onPressed: () => setState(
                () => _lines.add(
                  QuoteLineInput(taxKey: options.firstOrNull?.key),
                ),
              ),
            ),
          ),
        TotalsPreview(
          currency: currency,
          listenable: Listenable.merge([
            for (final line in _lines) ...[line.quantity, line.price],
          ]),
          compute: () => QuoteTotals.of([
            for (final line in _lines) ?line.draft(currency, options),
          ]),
        ),
        if (error != null) InlineMessage(message: error),
        for (final message in unplacedErrors(const {
          'file_id',
          'reference',
          'kind',
          'issued_on',
          'valid_until',
          'proposed_on',
        }))
          InlineMessage(message: message),
        AppButton(
          label: widget.quoteId == null
              ? 'Enregistrer le devis'
              : 'Enregistrer',
          expanded: true,
          loading: busy,
          onPressed: busy ? null : _save,
        ),
      ],
    );
  }
}
