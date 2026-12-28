import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/skeleton.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_dock.dart';
import '../../../kit/kit_frame.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../models/choice_property.dart';
import '../viewmodels/property_choice_viewmodel.dart';
import '../widgets/choice_icons.dart';
import '../widgets/choice_property_row.dart';

class const PropertyChoiceScreen({super.key}) extends StatefulWidget {
  @override
  State<PropertyChoiceScreen> createState() => _PropertyChoiceScreenState();
}

class _PropertyChoiceScreenState() extends State<PropertyChoiceScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PropertyChoiceViewModel>();
    final data = model.state.dataOrNull;
    final chosen = data == null ? null : model.selected(data);
    return KitScreen(
      title: 'Choisir un bien',
      dock: KitDock(
        primaryLabel: 'Choisir les unités',
        onPrimary: chosen == null
            ? null
            : () => Navigator.of(context).pushNamed(
                RouteName.agencyLeaseUnitChoice,
                arguments: ResourceArgs(chosen.id),
              ),
        note: Text(
          chosen?.hint ?? 'Sélectionnez le bien à rattacher au bail',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: KitText.sub,
        ),
      ),
      body: AsyncBody<ChoiceData>(
        state: model.state,
        onRetry: model.load,
        skeleton: SkeletonKind.list,
        builder: (context, data) => _list(model, data),
      ),
    );
  }

  Widget _list(PropertyChoiceViewModel model, ChoiceData data) {
    final items = model.visible(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            KitLayout.gutter,
            4,
            KitLayout.gutter,
            10,
          ),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: KitSearchField(
                  controller: _query,
                  hint: 'Rechercher un bien ou une ville…',
                  semanticLabel: 'Rechercher un bien',
                  onChanged: model.search,
                ),
              ),
              KitStatusSelect(
                label: 'Filtrer par statut',
                selected: model.filter.index,
                onSelected: (index) =>
                    model.setFilter(ChoiceFilter.values[index]),
                options: [
                  for (final filter in ChoiceFilter.values)
                    KitSelectOption(
                      label: filter.label,
                      count: model.count(data, filter),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: KitList(
            children: [
              if (items.isEmpty)
                const KitEmpty(
                  icon: ChoiceIcons.house,
                  title: 'Aucun bien trouvé',
                  message:
                      'Modifiez votre recherche ou le filtre de disponibilité.',
                )
              else
                KitRegister(
                  children: [
                    for (final property in items)
                      ChoicePropertyRow(
                        key: ValueKey(property.id),
                        property: property,
                        selected: model.isSelected(property),
                        onTap: () => model.toggle(property),
                      ),
                  ],
                ),
              if (data.truncated)
                const KitNote(
                  text: 'Liste partielle : seuls les premiers biens de l’agence sont affichés. Affinez la recherche.',
                ),
            ],
          ),
        ),
      ],
    );
  }
}
