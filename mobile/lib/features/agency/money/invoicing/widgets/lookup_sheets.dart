import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../models/catalog_models.dart';
import '../services/invoicing_session.dart';
import '../viewmodels/lookup_viewmodels.dart';
import 'lookup_results.dart';

/// Choix du destinataire d'une facture, recherché sur le serveur.
Future<PartySummary?> pickParty(BuildContext context) {
  final session = context.read<InvoicingSession>();
  return showAppSheet<PartySummary>(
    context,
    pinnedHeader: true,
    builder: (_) => ChangeNotifierProvider(
      create: (_) =>
          PartySearchViewModel(session.lookup, session.organization)..load(),
      child: const _PartyPicker(),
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
    return PinnedSheetBody(
      header: [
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
      ],
      children: [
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
