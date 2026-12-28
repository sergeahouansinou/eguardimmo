import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../display/mandate_labels.dart';
import '../models/mandate.dart';
import '../models/mandate_enums.dart';
import '../models/mandate_options.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import '../viewmodels/mandate_form_viewmodel.dart';
import '../viewmodels/mandates_list_viewmodel.dart';
import '../widgets/mandate_icons.dart';
import '../widgets/mandate_list_parts.dart';
import '../widgets/new_mandate_sheet.dart';

typedef _Filter = ({String label, bool Function(Mandate mandate) matches});

final List<_Filter> _filters = [
  (label: 'Tous', matches: (m) => !m.isArchived),
  (
    label: 'Actifs',
    matches: (m) => !m.isArchived && m.status == MandateStatus.active,
  ),
  (
    label: 'Brouillons',
    matches: (m) => !m.isArchived && m.status == MandateStatus.draft,
  ),
  (
    label: 'Suspendus',
    matches: (m) => !m.isArchived && m.status == MandateStatus.suspended,
  ),
  (
    label: 'Terminés',
    matches: (m) =>
        !m.isArchived &&
        (m.status == MandateStatus.terminated ||
            m.status == MandateStatus.expired),
  ),
  (label: 'Archivés', matches: (m) => m.isArchived),
];

String _fold(String text) => text.toLowerCase();

class const MandatesScreen({super.key}) extends StatefulWidget {
  @override
  State<MandatesScreen> createState() => _MandatesScreenState();
}

class _MandatesScreenState() extends State<MandatesScreen> {
  final _search = TextEditingController();
  int _filter = 0;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final form = context.read<MandateFormViewModel>();
    final owners = context.read<SearchOptionsViewModel<PartyOption>>();
    final units = context.read<SearchOptionsViewModel<UnitOption>>();
    final list = context.read<MandatesListViewModel>();
    unawaited(form.load());
    final reference = await showNewMandateSheet(
      context,
      form: form,
      owners: owners,
      units: units,
    );
    if (reference == null || !mounted) return;
    setState(() => _filter = 0);
    await list.load();
    if (mounted) {
      showKitToast(context, 'Mandat $reference créé en brouillon');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MandatesListViewModel>();
    final access = context.watch<MandatesAccessViewModel>();
    final canWrite = access.state.dataOrNull?.write ?? false;
    final all = viewModel.state.dataOrNull;
    final today = mandateToday();
    return KitScreen(
      root: true,
      actions: [
        if (canWrite)
          KitIconButton(
            icon: KitIcons.plus,
            tooltip: 'Nouveau mandat',
            onPressed: _create,
          ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KitLayout.gutter,
              2,
              KitLayout.gutter,
              6,
            ),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Mandats',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 26,
                        height: 32 / 26,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.52,
                        color: KitColors.text,
                      ),
                    ),
                  ),
                ),
                KitStatusSelect(
                  label: 'Filtrer par statut',
                  selected: _filter,
                  onSelected: (index) => setState(() => _filter = index),
                  options: [
                    for (final filter in _filters)
                      KitSelectOption(
                        label: filter.label,
                        count: all?.where(filter.matches).length,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (all != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KitLayout.gutter,
                0,
                KitLayout.gutter,
                6,
              ),
              child: KitSearchField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                hint: 'Propriétaire, référence, logement…',
                semanticLabel: 'Rechercher un mandat',
              ),
            ),
          Expanded(
            child: AsyncBody<List<Mandate>>(
              state: viewModel.state,
              skeleton: SkeletonKind.list,
              onRetry: () =>
                  unawaited(Future.wait([viewModel.load(), access.load()])),
              builder: (context, mandates) {
                final query = _fold(_query.trim());
                final shown = [
                  for (final mandate in mandates)
                    if (_filters[_filter].matches(mandate) &&
                        (query.isEmpty ||
                            _fold(
                              '${mandate.mandant.displayName} ${mandate.reference} ${MandateText.unitsLine(mandate)}',
                            ).contains(query)))
                      mandate,
                ];
                final current = [
                  for (final mandate in mandates)
                    if (!mandate.isArchived) mandate,
                ];
                return KitList(
                  onRefresh: () =>
                      Future.wait([viewModel.load(), access.load()]),
                  children: [
                    MandateStats(
                      stats: [
                        (
                          value:
                              '${current.where((m) => m.status == MandateStatus.active).length}',
                          label: 'Mandats actifs',
                        ),
                        (
                          value:
                              '${current.where((m) => m.hasEndRequest).length}',
                          label: 'Demandes de fin',
                        ),
                        (
                          value:
                              '${current.where((m) => MandateText.endsWithin90Days(m, today)).length}',
                          label: 'Échéances à 90 j',
                        ),
                      ],
                    ),
                    if (shown.isEmpty)
                      mandates.isEmpty && canWrite
                          ? const KitEmpty(
                              icon: MandateIcons.home,
                              title: 'Aucun mandat pour le moment',
                              message: 'Touchez + pour créer le premier mandat de gestion.',
                            )
                          : const KitEmpty(
                              icon: MandateIcons.home,
                              title: 'Aucun mandat trouvé',
                              message: 'Modifiez votre recherche ou le statut sélectionné.',
                            )
                    else
                      KitRegister(
                        children: [
                          for (final mandate in shown)
                            MandateListRow(
                              mandate: mandate,
                              today: today,
                              onTap: () => Navigator.pushNamed<Object?>(
                                context,
                                RouteName.agencyMandate,
                                arguments: ResourceArgs(mandate.id),
                              ),
                            ),
                        ],
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        KitTextButton(
                          label: 'Propriétaires',
                          small: true,
                          onPressed: () => Navigator.pushNamed<Object?>(
                            context,
                            RouteName.agencyMandants,
                          ),
                        ),
                        KitTextButton(
                          label: 'Honoraires par défaut',
                          small: true,
                          onPressed: () => Navigator.pushNamed<Object?>(
                            context,
                            RouteName.agencyMandateTerms,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
