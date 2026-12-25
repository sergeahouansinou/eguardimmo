import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/brightness.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_style.dart';
import '../models/property_kind.dart';
import '../models/property_wizard_args.dart';
import '../widgets/property_type_art.dart';
import '../widgets/wizard_dock_button.dart';

class const PropertyTypeScreen({super.key}) extends StatefulWidget {
  @override
  State<PropertyTypeScreen> createState() => _PropertyTypeScreenState();
}

class _PropertyTypeScreenState() extends State<PropertyTypeScreen> {
  PropertyKind _kind = PropertyKind.apartment;

  Future<void> _continue() async {
    final created = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPropertyWizard,
      arguments: PropertyWizardArgs(kind: _kind),
    );
    if (!mounted || created is! PropertyWizardResult) return;
    final unitId = created.unitId;
    await Navigator.pushReplacementNamed<Object?, Object?>(
      context,
      unitId == null ? RouteName.agencyProperty : RouteName.agencyUnit,
      arguments: ResourceArgs(unitId ?? created.propertyId),
    );
  }

  @override
  Widget build(BuildContext context) => AgSubPage(
    title: 'Nouvelle annonce',
    dock: AgDock(
      children: [
        WizardDockButton(
          label: 'Continuer : ${_kind.label}',
          trailing: AgIcons.chevron,
          onPressed: _continue,
        ),
      ],
    ),
    body: AgSubPage.list(
      withDock: true,
      children: [
        Text(
          'Sélectionnez le type de bien',
          style: AgText.of(13, 16, color: AgColors.muted),
        ),
        _TypeGrid(
          selected: _kind,
          onSelected: (kind) => setState(() => _kind = kind),
        ),
        AgInfoBanner(text: _kind.hint),
      ],
    ),
  );
}

class const _TypeGrid({
  required final PropertyKind selected,
  required final ValueChanged<PropertyKind> onSelected,
}) extends StatelessWidget {
  static const _columns = 3;

  @override
  Widget build(BuildContext context) {
    const kinds = PropertyKind.values;
    final rows = (kinds.length / _columns).ceil();
    return Semantics(
      container: true,
      label: 'Type de bien',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AgColors.hairline,
          borderRadius: BorderRadius.circular(AgLayout.radius),
          border: Border.all(color: AgColors.control),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AgLayout.radius - 1),
          child: Column(
            spacing: 1,
            children: [
              for (var row = 0; row < rows; row++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 1,
                    children: [
                      for (var col = 0; col < _columns; col++)
                        Expanded(
                          child: row * _columns + col < kinds.length
                              ? _TypeTile(
                                  kind: kinds[row * _columns + col],
                                  selected:
                                      kinds[row * _columns + col] == selected,
                                  onTap: () =>
                                      onSelected(kinds[row * _columns + col]),
                                )
                              : ColoredBox(color: AgColors.card),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _TypeTile({
  required final PropertyKind kind,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${kind.label}, ${kind.sub}',
    excludeSemantics: true,
    child: Material(
      color: selected ? AgColors.chipSelected : AgColors.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 114),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          foregroundDecoration: selected
              ? BoxDecoration(
                  border: Border.all(color: AgColors.accent, width: 1.5),
                )
              : null,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              PropertyTypeArt(art: kind.art),
              Column(
                spacing: 0,
                children: [
                  Text(
                    kind.label,
                    textAlign: TextAlign.center,
                    style: AgText.of(
                      12,
                      14,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? AgColors.accentDark : AgColors.text,
                    ),
                  ),
                  Text(
                    kind.sub,
                    textAlign: TextAlign.center,
                    style: selected
                        ? AgText.tiny.copyWith(
                            color: EgBrightness.pick(
                              AgText.tiny.color!,
                              AgColors.text,
                            ),
                          )
                        : AgText.tiny,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
