import 'package:flutter/material.dart';

import 'planche_icon_button.dart';
import 'planche_icons.dart';
import 'planche_style.dart';

/// Recherche `.srch` : 40 px, blanc cerclé, loupe de 18 px, bouton d'effacement
/// dès qu'il y a du texte.
class const PlancheSearchField({
  super.key,
  required final TextEditingController controller,
  required final String placeholder,
  final String label = 'Rechercher',
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final bool autofocus = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: PlancheColors.white,
        borderRadius: BorderRadius.circular(PlancheLayout.fieldRadius),
        border: Border.all(color: PlancheColors.box),
      ),
      child: Row(
        spacing: 8,
        children: [
          const ExcludeSemantics(
            child: Icon(
              PlancheIcons.search,
              size: 18,
              color: PlancheColors.muted,
            ),
          ),
          Expanded(
            child: Semantics(
              label: label,
              textField: true,
              child: TextField(
                controller: controller,
                autofocus: autofocus,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                style: PlancheText.input,
                cursorColor: PlancheColors.accent,
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintText: placeholder,
                  hintStyle: PlancheText.input.copyWith(
                    color: PlancheColors.muted,
                  ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox(width: 12)
                : PlancheIconButton(
                    icon: PlancheIcons.xmarkCircleFill,
                    label: 'Effacer la recherche',
                    iconSize: 18,
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
