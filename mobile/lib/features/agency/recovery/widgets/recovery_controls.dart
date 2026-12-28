import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_icon_button.dart';
import 'recovery_icons.dart';
import 'recovery_style.dart';

/// Bouton texte de la planche (« Ajouter », « Générer ») : lien teinté, 40 px
/// de zone de toucher.
class const TextAction({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = p.onPrimarySoft;
    if (icon case final icon?) {
      return AppIconButton(
        icon: icon,
        tooltip: label,
        color: color,
        onPressed: onPressed,
      );
    }
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTapTarget,
            minWidth: AppSpacing.minTapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium!
                        .copyWith(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton d'action en pastille filetée (« Escalader », « Télécharger »).
class const PillAction({
  super.key,
  required final String label,
  required final IconData icon,
  required final VoidCallback? onPressed,
  final bool muted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null;
    final color = muted ? p.textMuted : p.onPrimarySoft;
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: muted ? p.surfaceMuted : p.surface,
                border: Border.all(color: p.border),
                borderRadius: BorderRadius.circular(18),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16, color: color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Champ de recherche de la planche : cadre blanc, loupe, saisie sans bordure.
class const SearchBox({
  super.key,
  required final String placeholder,
  required final String semanticLabel,
  required final ValueChanged<String> onChanged,
  final String initial = '',
}) extends StatefulWidget {
  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState() extends State<SearchBox> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  RecoveryIcons.search,
                  size: 18,
                  color: p.textSubtle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  label: widget.semanticLabel,
                  textField: true,
                  child: TextField(
                    controller: _controller,
                    onChanged: widget.onChanged,
                    textInputAction: TextInputAction.search,
                    style: Theme.of(context).textTheme.bodyLarge,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      hintText: widget.placeholder,
                      hintStyle: Theme.of(context).textTheme.bodyLarge!
                          .copyWith(color: p.textSubtle),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Pastille de filtre actif : un toucher la retire.
class const FilterTag({
  super.key,
  required final String label,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: 'Retirer le filtre : $label',
      excludeSemantics: true,
      child: InkWell(
        onTap: onClear,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  p.primary.withValues(alpha: .08),
                  p.surface,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Padding(
                  padding: const EdgeInsets.only(left: 10, right: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(
                                color: p.onPrimarySoft,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm - 2),
                      Icon(
                        RecoveryIcons.close,
                        size: 14,
                        color: p.onPrimarySoft,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pastille de choix de la planche : filet fin, remplie de teinte quand elle
/// est choisie. Hauteur 32 px, zone de toucher 40 px.
class const ChoicePill({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onSelected,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected
                    ? Color.alphaBlend(
                        p.primary.withValues(alpha: .08),
                        p.surface,
                      )
                    : p.surface,
                border: Border.all(color: selected ? p.primary : p.border),
                borderRadius: BorderRadius.circular(999),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelMedium!.copyWith(
                        color: selected ? p.onPrimarySoft : p.textMuted,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une valeur de chiffre tabulaire pour les montants.
Text amountText(BuildContext context, String text, {Color? color}) => Text(
  text,
  style: RecoveryText.figures(
    RecoveryText.strongSmall(context).copyWith(color: color),
  ),
);
