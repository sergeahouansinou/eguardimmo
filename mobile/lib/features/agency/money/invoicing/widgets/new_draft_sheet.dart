import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../widgets/amount_field.dart';
import '../models/catalog_models.dart';
import '../models/draft_input.dart';
import '../models/invoice_detail.dart';
import '../models/quantity.dart';
import '../services/invoicing_session.dart';
import '../viewmodels/invoice_form_viewmodel.dart';
import '../viewmodels/lookup_viewmodels.dart';
import 'choice_parts.dart';
import 'list_parts.dart';
import 'lookup_sheets.dart';

typedef CreatedDraft = ({InvoiceDetail draft, String recipient});

/// Feuille « Nouveau brouillon de facture » : destinataire, une ligne, aperçu
/// indicatif des totaux. Le serveur recalcule taux et totaux et ne numérote
/// qu'à l'émission.
Future<CreatedDraft?> showNewDraftSheet(BuildContext context) {
  final session = context.read<InvoicingSession>();
  return showAppSheet<CreatedDraft>(
    context,
    builder: (_) => MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => InvoiceFormViewModel(
            session.service,
            session.lookup,
            session.organization,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              PartySearchViewModel(session.lookup, session.organization)
                ..load(),
        ),
      ],
      child: const _NewDraftSheet(),
    ),
  );
}

class const _NewDraftSheet() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final model = context.watch<InvoiceFormViewModel>();
    return AsyncBody<InvoiceFormContext>(
      state: model.state,
      onRetry: model.load,
      builder: (context, data) => _DraftFields(form: data),
    );
  }
}

class const _DraftFields({required final InvoiceFormContext form})
    extends StatefulWidget {
  @override
  State<_DraftFields> createState() => _DraftFieldsState();
}

class _DraftFieldsState() extends State<_DraftFields> {
  final _description = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final _price = TextEditingController();
  PartySummary? _recipient;
  CatalogTerm? _term;
  late TaxRateOption? _rate = _defaultRate();
  String? _error;

  TaxRateOption? _defaultRate() {
    final rates = widget.form.taxRates;
    final standard = rates.where((rate) => rate.category.key == 'S').toList()
      ..sort((a, b) => b.ratePcm.compareTo(a.ratePcm));
    return standard.firstOrNull ?? rates.firstOrNull;
  }

  @override
  void initState() {
    super.initState();
    _term = widget.form.itemTerms.firstOrNull;
  }

  @override
  void dispose() {
    _description.dispose();
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  Money? get _net {
    final quantity = Milli.parseQuantity(_quantity.text);
    final price = AmountField.read(_price, widget.form.currency);
    if (quantity == null || price == null) return null;
    return Money(Milli.lineNet(price, quantity), widget.form.currency);
  }

  Future<void> _pickRecipient() async {
    final party = await pickParty(context);
    if (party != null && mounted) {
      setState(() {
        _recipient = party;
        _error = null;
      });
    }
  }

  Future<void> _submit() async {
    final recipient = _recipient;
    final term = _term;
    final rate = _rate;
    final description = _description.text.trim();
    final quantity = Milli.parseQuantity(_quantity.text);
    final price = AmountField.read(_price, widget.form.currency);
    final problem = recipient == null
        ? 'Choisissez le destinataire.'
        : term == null
        ? 'Choisissez la nature de la ligne.'
        : description.isEmpty
        ? 'La désignation est obligatoire.'
        : quantity == null || price == null || price <= 0
        ? 'Quantité et prix unitaire HT doivent être supérieurs à 0.'
        : rate == null
        ? 'Choisissez le taux de TVA.'
        : null;
    if (problem != null ||
        recipient == null ||
        term == null ||
        rate == null ||
        quantity == null ||
        price == null) {
      return setState(() => _error = problem);
    }
    setState(() => _error = null);
    final model = context.read<InvoiceFormViewModel>();
    final result = await model.save(
      DraftInput(
        recipientPartyId: recipient.id,
        lines: [
          DraftLineInput(
            itemTermId: term.id,
            description: description,
            quantityMilli: quantity,
            unitPrice: price,
            taxCategory: rate.category,
            taxRateKey: rate.key,
          ),
        ],
      ),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        final draft = model.saved;
        if (draft != null) {
          Navigator.of(context).pop((draft: draft, recipient: recipient.name));
        }
      case WriteRefused(:final message, :final fieldErrors):
        setState(
          () => _error = fieldErrors.values.firstOrNull?.firstOrNull ?? message,
        );
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = widget.form;
    final busy = context.watch<InvoiceFormViewModel>().busy;
    final parties = context.watch<PartySearchViewModel>().state.dataOrNull;
    final net = _net;
    final rate = _rate;
    final tax = net == null || rate == null
        ? null
        : Money((net.minor * rate.ratePcm + 50000) ~/ 100000, data.currency);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: theme.textTheme.labelLarge),
    );
    return FormSheet(
      title: 'Nouveau brouillon de facture',
      submitLabel: busy ? 'Création…' : 'Créer le brouillon',
      error: _error,
      onSubmit: () {
        if (!busy) _submit();
      },
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('Destinataire *'),
            ChoiceWrap(
              children: [
                if (_recipient case final chosen?)
                  AppChoiceChip(
                    label: chosen.name,
                    selected: true,
                    onSelected: _pickRecipient,
                  ),
                for (final party in parties ?? const <PartySummary>[])
                  if (party.id != _recipient?.id)
                    AppChoiceChip(
                      label: party.name,
                      selected: false,
                      onSelected: () => setState(() {
                        _recipient = party;
                        _error = null;
                      }),
                    ),
                AppChoiceChip(
                  label: 'Rechercher…',
                  selected: false,
                  onSelected: _pickRecipient,
                ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('Nature de la ligne *'),
            SegmentedChoice<CatalogTerm>(
              options: [for (final term in data.itemTerms) (term.label, term)],
              selected: _term ?? data.itemTerms.first,
              onChanged: (term) => setState(() => _term = term),
            ),
          ],
        ),
        AppTextField(
          label: 'Désignation *',
          placeholder: 'Ex. Honoraires de gestion — décembre 2026',
          controller: _description,
          maxLength: 255,
          onChanged: (_) => setState(() => _error = null),
        ),
        AppTextField(
          label: 'Quantité *',
          placeholder: 'Ex. 1',
          controller: _quantity,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() => _error = null),
        ),
        AmountField(
          controller: _price,
          currency: data.currency,
          label: 'Prix unitaire HT',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('Taux de TVA *'),
            SegmentedChoice<TaxRateOption>(
              options: [for (final rate in data.taxRates) (rate.label, rate)],
              selected: rate ?? data.taxRates.first,
              onChanged: (value) => setState(() => _rate = value),
            ),
          ],
        ),
        Column(
          children: [
            KeyValueRow(label: 'Total HT', value: net?.text ?? '—'),
            KeyValueRow(label: 'TVA', value: tax?.text ?? '—'),
            KeyValueRow(
              label: 'Total TTC',
              value: net == null || tax == null
                  ? '—'
                  : Money(net.minor + tax.minor, data.currency).text,
              emphasized: true,
            ),
          ],
        ),
        const InfoNote(
          text: 'Le serveur recalcule taux et totaux ; le numéro n’est attribué qu’à l’émission.',
        ),
      ],
    );
  }
}
