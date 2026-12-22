import 'package:flutter/material.dart';

import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_style.dart';
import 'end_icons.dart';

/// Contenu d'une feuille de fin de bail (.dt2 + .sp) : titre à icône et
/// croix, corps défilant, erreur, puis Annuler / action principale.
class const EndSheetFrame({
  super.key,
  required final String title,
  required final IconData icon,
  required final Color iconColor,
  required final List<Widget> children,
  required final String backLabel,
  required final VoidCallback onBack,
  required final String mainLabel,
  required final VoidCallback? onMain,
  required final VoidCallback onClose,
  final String? error,
  final bool busy = false,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, size: 22, color: iconColor),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w600,
                      color: KitColors.text,
                    ),
                  ),
                ),
              ),
              KitIconButton(
                icon: KitIcons.close,
                tooltip: 'Fermer',
                color: KitColors.text,
                onPressed: onClose,
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                ...children,
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(error!, style: KitText.error),
                  ),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: KitTextButton(
                        label: backLabel,
                        onPressed: busy ? null : onBack,
                      ),
                    ),
                    Expanded(
                      child: KitButton(
                        label: mainLabel,
                        onPressed: onMain,
                        busy: busy,
                        danger: danger,
                        expanded: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Choix d'une liste (.opt) : pastille ronde ou carrée de 22 px et libellé.
class const EndOptionRow({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
  final bool checkbox = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checkbox ? selected : null,
      inMutuallyExclusiveGroup: checkbox ? null : true,
      selected: checkbox ? null : selected,
      button: !checkbox,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: 10,
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? KitColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(checkbox ? 3 : 11),
                  border: Border.all(
                    color: selected ? KitColors.accent : KitColors.control,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const Icon(
                        EndIcons.tick,
                        size: 12,
                        color: KitColors.white,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    color: KitColors.text,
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

/// Liste d'options (.fld) : 6 px entre deux choix.
class const EndOptionList({
  super.key,
  required final List<String> options,
  required final int selected,
  required final ValueChanged<int> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    spacing: 6,
    children: [
      for (var i = 0; i < options.length; i++)
        EndOptionRow(
          label: options[i],
          selected: i == selected,
          onTap: () => onSelected(i),
        ),
    ],
  );
}
