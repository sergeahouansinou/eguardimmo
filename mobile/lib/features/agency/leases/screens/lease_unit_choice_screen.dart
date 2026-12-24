import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_controls.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';
import '../models/unit_choice.dart';
import '../viewmodels/unit_choice_viewmodel.dart';
import '../widgets/list/lease_icons.dart';
import '../widgets/unit_choice/unit_choice_card.dart';

/// Choix du logement d'un bail (97) : se referme avec le `UnitOption` choisi.
class const LeaseUnitChoiceScreen({super.key}) extends StatefulWidget {
  @override
  State<LeaseUnitChoiceScreen> createState() => _LeaseUnitChoiceScreenState();
}

class _LeaseUnitChoiceScreenState() extends State<LeaseUnitChoiceScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _openUnits(String propertyId) {
    Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyProperty,
      arguments: ResourceArgs(propertyId, tab: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitChoiceViewModel>();
    final selected = viewModel.selected;
    return KitScreen(
      title: 'Choisir le logement',
      dock: KitDock(
        note: _Chosen(selected: selected),
        primaryLabel: 'Choisir ce logement',
        onPrimary: selected == null
            ? null
            : () => Navigator.pop(context, selected.toOption()),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              KitLayout.gutter,
              4,
              KitLayout.gutter,
              10,
            ),
            child: KitSearchField(
              controller: _query,
              hint: 'Bien, ville, référence du lot…',
              semanticLabel: 'Rechercher un logement',
              onChanged: viewModel.search,
            ),
          ),
          Expanded(
            child: AsyncBody<UnitChoiceData>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.list,
              builder: (context, data) => _Content(
                viewModel: viewModel,
                data: data,
                onOpenUnits: _openUnits,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Chosen({required final UnitChoiceUnit? selected})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Logement choisi',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            height: 13 / 11,
            color: KitColors.muted,
          ),
        ),
        Text(
          selected == null
              ? 'Aucun'
              : '${selected!.unit.propertyName} · ${selected!.unit.reference}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            height: 14 / 12,
            fontWeight: FontWeight.w700,
            color: KitColors.text,
          ),
        ),
      ],
    );
  }
}

class const _Content({
  required final UnitChoiceViewModel viewModel,
  required final UnitChoiceData data,
  required final ValueChanged<String> onOpenUnits,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final properties = viewModel.visible;
    return KitList(
      onRefresh: viewModel.load,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _counter(viewModel.matchingFree, viewModel.matchingTotal),
                style: KitText.sub,
              ),
            ),
            Flexible(
              child: Text(
                'Libres seulement',
                maxLines: 2,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: KitText.sub,
              ),
            ),
            const SizedBox(width: 8),
            KitSwitch(
              label: 'Libres seulement',
              value: viewModel.freeOnly,
              onChanged: viewModel.setFreeOnly,
            ),
          ],
        ),
        if (data.truncated)
          const Text(
            'Liste partielle : trop de biens pour tout afficher. '
            'Affinez la recherche.',
            style: KitText.sub,
          ),
        if (properties.isEmpty)
          const KitEmpty(
            title: 'Aucun logement trouvé',
            message: 'Modifiez votre recherche.',
            icon: LeaseIcons.house,
          )
        else
          for (final property in properties)
            UnitChoiceCard(
              key: ValueKey(property.id),
              property: property,
              selectedId: viewModel.selectedId,
              onSelect: viewModel.select,
              onOpenUnits: () => onOpenUnits(property.id),
            ),
      ],
    );
  }

  static String _counter(int free, int total) =>
      '$free logement${free > 1 ? 's' : ''} '
      '${free > 1 ? 'libres' : 'libre'} sur $total';
}
