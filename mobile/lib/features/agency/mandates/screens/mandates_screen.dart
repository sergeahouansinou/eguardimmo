import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/compact_row.dart';

import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/mandate.dart';
import '../viewmodels/mandates_list_viewmodel.dart';
import '../widgets/mandate_cards.dart';

class const MandatesScreen({super.key}) extends StatefulWidget {
  @override
  State<MandatesScreen> createState() => _MandatesScreenState();
}

class _MandatesScreenState() extends State<MandatesScreen> {
  bool _archived = false;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MandatesListViewModel>();
    final access = context.watch<MandatesAccessViewModel>();
    final display = context.read<ListDisplayController<Mandate>>();
    final canWrite = access.state.dataOrNull?.write ?? false;
    void open(Mandate item) => Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyMandate,
      arguments: ResourceArgs(item.id),
    );
    return SubPageScaffold(
      title: 'Mandats',
      fallbackRoute: RouteName.agencyHome,
      action: canWrite
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouveau mandat',
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                RouteName.agencyMandateNew,
              ),
            )
          : null,
      bottom: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppChoiceChip(
                label: 'En cours',
                selected: !_archived,
                onSelected: () => setState(() => _archived = false),
              ),
              AppChoiceChip(
                label: 'Archivés',
                selected: _archived,
                onSelected: () => setState(() => _archived = true),
              ),
            ],
          ),
        ),
      ),
      body: DisplayListView<Mandate>(
        controller: display,
        state: viewModel.state.map(
          (all) => [
            for (final mandate in all)
              if (mandate.isArchived == _archived) mandate,
          ],
        ),
        onRefresh: () => Future.wait([viewModel.load(), access.load()]),
        emptyMessage: _archived
            ? 'Aucun mandat archivé.'
            : 'Aucun mandat pour le moment.',
        header: [
          ActionRow(
            children: [
              TextButton.icon(
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyMandants,
                ),
                icon: const Icon(
                  Icons.groups_2_outlined,
                  size: AppSpacing.icon,
                ),
                label: const Text('Mandants'),
              ),
              TextButton.icon(
                onPressed: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyMandateTerms,
                ),
                icon: const Icon(Icons.percent_rounded, size: AppSpacing.icon),
                label: const Text('Honoraires par défaut'),
              ),
            ],
          ),
        ],
        itemBuilder: (context, item, mode) => switch (mode) {
          DisplayMode.compact => CompactRow(
            title: item.mandant.displayName,
            subtitle:
                '${item.reference} · ${item.status.label}${item.hasEndRequest ? ' · fin demandée' : ''}',
            trailing: item.unitsText,
            onTap: () => open(item),
          ),
          _ => MandateCard(mandate: item, onTap: () => open(item)),
        },
      ),
    );
  }
}
