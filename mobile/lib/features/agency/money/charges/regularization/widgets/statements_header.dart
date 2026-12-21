import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../../core/widgets/stat_tile.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../models/statement_overview.dart';
import '../viewmodels/statements_overview_viewmodel.dart';
import 'select_field.dart';

const _sorts = [
  ('unit', 'Lot'),
  ('tenant', 'Locataire'),
  ('balance', 'Solde'),
  ('provisions', 'Provisions'),
  ('actual', 'Charges réelles'),
];

class const StatementKpisView(final StatementKpis kpis, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      StatTilePair(
        left: StatTile(
          label: 'À réclamer',
          value: kpis.toClaim.amount.text,
          detail: _count(kpis.toClaim.count),
          detailTone: kpis.toClaim.count > 0
              ? PillTone.warning
              : PillTone.neutral,
        ),
        right: StatTile(
          label: 'À rendre',
          value: kpis.toRefund.amount.text,
          detail: _count(kpis.toRefund.count),
        ),
      ),
      StatTilePair(
        left: StatTile(
          label: 'Brouillons',
          value: '${kpis.drafts}',
          detail: kpis.draftUnits.isEmpty
              ? null
              : 'Lots : ${kpis.draftUnits.join(', ')}',
        ),
        right: StatTile(
          label: 'Émis / soldés',
          value: '${kpis.sent} / ${kpis.settled}',
          detail: '${kpis.count} au total',
        ),
      ),
    ],
  );

  static String _count(int count) => '$count décompte${count > 1 ? 's' : ''}';
}

class const StatementFilters(
  final StatementsOverviewViewModel viewModel, {
  super.key,
}) extends StatefulWidget {
  @override
  State<StatementFilters> createState() => _StatementFiltersState();
}

class _StatementFiltersState() extends State<StatementFilters> {
  late final _search = TextEditingController(
    text: widget.viewModel.query.query,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final data = viewModel.state.dataOrNull;
    final query = viewModel.query;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Locataire, bail, bien',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onSubmitted: viewModel.search,
        ),
        if (data != null && data.years.length > 1)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final year in data.years)
                AppChoiceChip(
                  label: '$year',
                  selected: data.year == year,
                  onSelected: () => viewModel.selectYear(year),
                ),
            ],
          ),
        if (data != null && data.properties.length > 1)
          SelectField<String>(
            label: 'Bien',
            value: query.propertyId,
            emptyLabel: 'Tous les biens',
            options: [for (final p in data.properties) (p.id, p.label)],
            onChanged: viewModel.selectProperty,
          ),
        SelectField<String>(
          label: 'Trier par',
          value: query.sort,
          options: _sorts,
          onChanged: (value) => viewModel.selectSort(
            value ?? query.sort,
            descending: query.descending,
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: AppChoiceChip(
            label: query.descending ? 'Ordre décroissant' : 'Ordre croissant',
            selected: query.descending,
            onSelected: () =>
                viewModel.selectSort(query.sort, descending: !query.descending),
          ),
        ),
      ],
    );
  }
}

const statementsTabs = [
  ('all', 'Tous'),
  ('draft', 'Brouillons'),
  ('sent', 'Émis'),
  ('settled', 'Soldés'),
];

String tabLabel(StatementsOverview? data, (String, String) tab) {
  final count = data?.tabs[tab.$1];
  return count == null ? tab.$2 : '${tab.$2} ($count)';
}
