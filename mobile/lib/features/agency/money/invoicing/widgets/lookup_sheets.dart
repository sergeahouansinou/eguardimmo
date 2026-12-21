import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../models/catalog_models.dart';
import '../models/invoice_row.dart';
import '../services/invoicing_session.dart';
import '../viewmodels/lookup_viewmodels.dart';
import 'lookup_results.dart';

/// Choix du destinataire d'une facture, recherché sur le serveur.
Future<PartySummary?> pickParty(BuildContext context) {
  final session = context.read<InvoicingSession>();
  return showAppSheet<PartySummary>(
    context,
    builder: (_) => ChangeNotifierProvider(
      create: (_) =>
          PartySearchViewModel(session.lookup, session.organization)..load(),
      child: const _PartyPicker(),
    ),
  );
}

/// Choix de la facture à créditer parmi les factures créditables.
Future<InvoiceRow?> pickCreditableInvoice(BuildContext context) {
  final session = context.read<InvoicingSession>();
  return showAppSheet<InvoiceRow>(
    context,
    builder: (_) => ChangeNotifierProvider(
      create: (_) =>
          CreditableInvoicesViewModel(session.service, session.organization)
            ..load(),
      child: const _InvoicePicker(),
    ),
  );
}

class const _PartyPicker() extends StatefulWidget {
  @override
  State<_PartyPicker> createState() => _PartyPickerState();
}

class _PartyPickerState() extends State<_PartyPicker> {
  final _query = TextEditingController();
  Timer? _debounce;
  String _sent = '';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => _changed(_query.text));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String text) {
    if (text == _sent) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _sent = text;
      unawaited(context.read<PartySearchViewModel>().search(text));
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PartySearchViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Destinataire de la facture',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Nom, e-mail ou téléphone',
          controller: _query,
          textInputAction: TextInputAction.search,
        ),
        const SizedBox(height: AppSpacing.md),
        LookupResults<PartySummary>(
          state: model.state,
          onRetry: model.load,
          emptyMessage: 'Aucun destinataire ne correspond à cette recherche.',
          rowBuilder: (party) => CompactRow(
            title: party.name,
            subtitle: [party.kindLabel, ?party.email].join(' · '),
            onTap: () => Navigator.of(context).pop(party),
          ),
        ),
      ],
    );
  }
}

class const _InvoicePicker() extends StatefulWidget {
  @override
  State<_InvoicePicker> createState() => _InvoicePickerState();
}

class _InvoicePickerState() extends State<_InvoicePicker> {
  final _query = TextEditingController();
  Timer? _debounce;
  String _sent = '';

  @override
  void initState() {
    super.initState();
    _query.addListener(() => _changed(_query.text));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String text) {
    if (text == _sent) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _sent = text;
      unawaited(context.read<CreditableInvoicesViewModel>().search(text));
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<CreditableInvoicesViewModel>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Facture à créditer',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Seules les factures émises, partiellement payées ou payées qui '
          'ont un reste dû peuvent recevoir un avoir.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Rechercher',
          placeholder: 'Numéro ou destinataire',
          controller: _query,
          textInputAction: TextInputAction.search,
        ),
        const SizedBox(height: AppSpacing.md),
        LookupResults<InvoiceRow>(
          state: model.state,
          onRetry: model.load,
          emptyMessage: 'Aucune facture créditable pour cette recherche.',
          rowBuilder: (row) => CompactRow(
            title: '${row.title} · ${row.recipientLabel}',
            subtitle: 'Reste dû ${row.outstanding?.text ?? ''}',
            trailing: row.totalGross.text,
            onTap: () => Navigator.of(context).pop(row),
          ),
        ),
      ],
    );
  }
}
