import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/property_entry.dart';
import '../viewmodels/owner_access_viewmodel.dart';
import '../viewmodels/owner_lists_viewmodels.dart';
import '../widgets/agency_picker.dart';
import '../widgets/property_empty.dart';
import '../widgets/property_row.dart';
import '../widgets/property_sheet.dart';

/// Écran 199 : « Mes biens ».
class const OwnerPropertiesScreen({super.key}) extends StatefulWidget {
  @override
  State<OwnerPropertiesScreen> createState() => _OwnerPropertiesScreenState();
}

class _OwnerPropertiesScreenState() extends State<OwnerPropertiesScreen> {
  final _search = TextEditingController();
  PropertyFilter _filter = PropertyFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openSheet(PropertyEntry entry) async {
    final action = await showPropertySheet(context, title: entry.title);
    if (!mounted || action == null) return;
    final navigator = Navigator.of(context);
    switch (action) {
      case PropertyAction.open:
        await navigator.pushNamed<Object?>(
          RouteName.ownerProperty,
          arguments: ResourceArgs(entry.id),
        );
      case PropertyAction.statements:
        RouterManager.go(navigator, RouteName.ownerStatement);
      case PropertyAction.write:
        RouterManager.go(navigator, RouteName.messages);
      case PropertyAction.close:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OwnerPropertiesViewModel>();
    final entries = viewModel.state.dataOrNull ?? const <PropertyEntry>[];
    final selected = context.watch<OwnerAccessViewModel>().selected;
    final shown = [
      for (final entry in entries)
        if (entry.matches(_filter, _search.text)) entry,
    ];
    return SpaceRoot(
      subtitle: 'Espace propriétaire',
      title: 'Mes biens',
      titleAction: entries.isEmpty
          ? null
          : StatusSelect<PropertyFilter>(
              neutral: PropertyFilter.all,
              selected: _filter,
              onSelected: (value) => setState(() => _filter = value),
              options: [
                for (final filter in PropertyFilter.values)
                  StatusOption(
                    value: filter,
                    label: filter.label,
                    count: entries.where((e) => e.matches(filter, '')).length,
                  ),
              ],
            ),
      pinned: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 4, 26, 8),
          child: SpSearch(
            controller: _search,
            hint: 'Rechercher un bien…',
            label: 'Rechercher un bien',
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
      body: AsyncBody<List<PropertyEntry>>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, _) => SpScroll(
          top: 4,
          gap: 12,
          onRefresh: viewModel.load,
          children: [
            _CountLine(
              count: shown.length,
              agencyName:
                  selected?.agencyName ?? entries.firstOrNull?.unit.agencyName,
              onAgencyTap: agencyPickerOf(context),
            ),
            if (shown.isEmpty)
              PropertyEmpty(
                message: entries.isEmpty
                    ? 'Aucun bien n’est sous mandat pour le moment.'
                    : 'Modifiez votre recherche ou le filtre.',
              )
            else
              RegGroup(
                children: [
                  for (final entry in shown)
                    PropertyRow(
                      key: ValueKey(entry.id),
                      entry: entry,
                      onOpen: () => Navigator.pushNamed<Object?>(
                        context,
                        RouteName.ownerProperty,
                        arguments: ResourceArgs(entry.id),
                      ),
                      onMenu: () => _openSheet(entry),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class const _CountLine({
  required final int count,
  final String? agencyName,
  final VoidCallback? onAgencyTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = agencyName;
    final agency = name == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpText.support,
                ),
              ),
              if (onAgencyTap != null)
                const Icon(
                  SpIcons.chevronDown,
                  size: 12,
                  color: HomeColors.muted,
                ),
            ],
          );
    return Row(
      spacing: 12,
      children: [
        Text('$count ${count > 1 ? 'biens' : 'bien'}', style: SpText.support),
        if (agency != null)
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: onAgencyTap == null
                  ? agency
                  : Semantics(
                      button: true,
                      label: 'Changer d’agence',
                      excludeSemantics: true,
                      child: InkWell(onTap: onAgencyTap, child: agency),
                    ),
            ),
          ),
      ],
    );
  }
}
