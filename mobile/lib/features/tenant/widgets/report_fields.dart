import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/ruled.dart';
import '../models/report_option.dart';
import '../models/tenant_intervention.dart';

IconData natureIcon(String label) {
  final key = label.toLowerCase();
  for (final (word, icon) in const [
    ('plomb', Icons.water_drop_outlined),
    ('fuite', Icons.water_drop_outlined),
    ('électr', Icons.bolt_outlined),
    ('electr', Icons.bolt_outlined),
    ('chauff', Icons.thermostat_outlined),
    ('serrur', Icons.key_outlined),
    ('humid', Icons.water_damage_outlined),
    ('nuisib', Icons.pest_control_outlined),
    ('vitr', Icons.window_outlined),
    ('menuis', Icons.door_front_door_outlined),
  ]) {
    if (key.contains(word)) return icon;
  }
  return Icons.handyman_outlined;
}

/// Grille de tuiles : une nature se reconnaît à son icône avant son libellé.
class const NatureGrid({
  super.key,
  required final List<Choice> natures,
  required final Choice? selected,
  required final ValueChanged<Choice> onSelected,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 340 ? 4 : 3;
            final width =
                (constraints.maxWidth - AppSpacing.sm * (columns - 1)) /
                columns;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final nature in natures)
                  SizedBox(
                    width: width,
                    child: _NatureTile(
                      nature: nature,
                      selected: selected?.id == nature.id,
                      onTap: () => onSelected(nature),
                    ),
                  ),
              ],
            );
          },
        ),
        if (error case final message?)
          Text(
            message,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: p.danger),
          ),
      ],
    );
  }
}

class const _NatureTile({
  required final Choice nature,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.onPrimarySoft : p.text;
    return Semantics(
      button: true,
      selected: selected,
      label: nature.label,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.primarySoft : p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(
            color: selected ? p.link : p.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.md,
              horizontal: AppSpacing.xs,
            ),
            child: Column(
              spacing: AppSpacing.xs,
              children: [
                Icon(natureIcon(nature.label), size: 22, color: color),
                Text(
                  nature.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Urgence en lignes expliquées : le locataire choisit d'après la
/// conséquence, pas d'après un mot.
class const UrgencyPicker({
  super.key,
  required final Urgency? selected,
  required final ValueChanged<Urgency?> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return RuledGroup(
      children: [
        for (final urgency in Urgency.values)
          _OptionRow(
            title: urgency.label,
            hint: urgency.hint,
            selected: selected == urgency,
            onTap: () => onChanged(selected == urgency ? null : urgency),
            leading: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: switch (urgency) {
                  Urgency.urgent => p.danger,
                  Urgency.soon => p.onWarningSoft,
                  Urgency.normal => p.textSubtle,
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// Logement ou parties communes : deux lignes lisibles plutôt que des puces
/// dont le libellé de lot déborde.
class const PlacePicker({
  super.key,
  required final List<Choice> units,
  required final Choice? selectedUnit,
  required final bool commonAreaAllowed,
  required final bool commonArea,
  required final ValueChanged<Choice> onUnit,
  required final VoidCallback onCommonArea,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return RuledGroup(
      children: [
        for (final unit in units)
          _OptionRow(
            title: units.length == 1 ? 'Dans mon logement' : unit.label,
            hint: units.length == 1 ? unit.label : null,
            selected: !commonArea && selectedUnit == unit,
            onTap: () => onUnit(unit),
            leading: Icon(Icons.home_outlined, size: 20, color: p.textMuted),
          ),
        if (commonAreaAllowed)
          _OptionRow(
            title: 'Parties communes',
            hint: 'Hall, escalier, ascenseur, parking…',
            selected: commonArea,
            onTap: onCommonArea,
            leading: Icon(
              Icons.apartment_outlined,
              size: 20,
              color: p.textMuted,
            ),
          ),
      ],
    );
  }
}

class const _OptionRow({
  required final String title,
  required final String? hint,
  required final bool selected,
  required final VoidCallback onTap,
  required final Widget leading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              SizedBox(width: 20, child: Center(child: leading)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xxs,
                  children: [
                    Text(title, style: theme.textTheme.labelLarge),
                    if (hint case final text?)
                      Text(
                        text,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
                color: selected ? p.link : p.borderStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Raccourcis qui remplissent le champ « Pièce » d'un appui.
class const RoomSuggestions({
  super.key,
  required final TextEditingController controller,
}) extends StatelessWidget {
  static const rooms = [
    'Cuisine',
    'Salle de bain',
    'WC',
    'Chambre',
    'Séjour',
    'Entrée',
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xxs,
        children: [
          for (final room in rooms)
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: controller.text.trim() == room
                    ? p.text
                    : p.link,
              ),
              onPressed: () => controller.text = room,
              child: Text(room),
            ),
        ],
      ),
    );
  }
}
