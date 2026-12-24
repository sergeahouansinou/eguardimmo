import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/load_state.dart';
import '../../shared/planche/planche.dart';
import '../models/supplier_party.dart';
import '../viewmodels/party_search_viewmodel.dart';

/// Choix du contact de l'annuaire : recherche, liste à choix unique, puis
/// fiche du contact retenu.
class const SupplierContactPicker({
  super.key,
  required final PartyHit? selected,
  required final String? error,
  required final ValueChanged<PartyHit> onSelected,
}) extends StatefulWidget {
  @override
  State<SupplierContactPicker> createState() => _SupplierContactPickerState();
}

class _SupplierContactPickerState() extends State<SupplierContactPicker> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<PartySearchViewModel>();
    final results = search.state.dataOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        PlancheFieldGroup(
          children: [
            PlancheField(
              label: 'Société ou personne',
              required: true,
              stacked: true,
              error: widget.error,
              child: PlancheSearchField(
                controller: _query,
                hint: 'Rechercher dans l’annuaire…',
                semanticLabel: 'Rechercher un contact de l’annuaire',
                onChanged: search.search,
              ),
            ),
          ],
        ),
        if (results == null)
          switch (search.state) {
            Failed(:final message) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PlancheNote(
                  text: message,
                  icon: PlancheIcons.warning,
                  color: PlancheColors.error,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: PlancheTextButton(
                    label: 'Réessayer',
                    onPressed: search.load,
                  ),
                ),
              ],
            ),
            _ => const PlancheNote(text: 'Recherche en cours…'),
          }
        else if (results.hits.isEmpty)
          const PlancheNote(
            text: 'Aucun contact ne correspond à cette recherche.',
          )
        else
          PlancheRegister(
            children: [
              for (var i = 0; i < results.hits.length; i++)
                PlancheRadioRow(
                  title: results.hits[i].name,
                  subtitle: results.hits[i].detail,
                  selected: results.hits[i].id == widget.selected?.id,
                  divider: i < results.hits.length - 1,
                  onTap: () => widget.onSelected(results.hits[i]),
                ),
            ],
          ),
        if (results != null && results.hasMore)
          Align(
            alignment: Alignment.centerLeft,
            child: PlancheTextButton(
              label: search.loadingMore ? 'Chargement…' : 'Afficher plus',
              onPressed: search.loadingMore
                  ? null
                  : () => unawaited(search.showMore()),
            ),
          ),
        if (search.moreError != null)
          PlancheNote(
            text: search.moreError!,
            icon: PlancheIcons.warning,
            color: PlancheColors.error,
          ),
      ],
    );
  }
}

/// Contact retenu (ou figé en modification) : coordonnées de l'annuaire et
/// rappel de leur provenance.
class const SupplierChosenContact({
  super.key,
  required final String name,
  required final List<(String, String)> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      PlancheCard(
        boxed: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(name, style: PlancheText.t1),
            if (rows.isNotEmpty) PlancheKvrList(rows: rows),
          ],
        ),
      ),
      const PlancheNote(
        text: 'Identité et coordonnées proviennent de l’annuaire ; modifiez-les depuis la fiche du contact.',
      ),
    ],
  );
}
