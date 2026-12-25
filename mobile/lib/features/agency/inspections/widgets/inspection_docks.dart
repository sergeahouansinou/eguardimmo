import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../shared/planche/planche.dart';

/// Pied `.dock.sep` : un bouton rond blanc de 40 px (aperçu) et le bouton
/// plein, sans capsule autour.
class const InspectionSepDock({
  super.key,
  required final String previewLabel,
  required final VoidCallback onPreview,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool loading = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Tooltip(
        message: previewLabel,
        child: Semantics(
          button: true,
          label: previewLabel,
          excludeSemantics: true,
          child: Material(
            color: PlancheColors.card,
            shape: CircleBorder(side: BorderSide(color: PlancheColors.border)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPreview,
              child: SizedBox.square(
                dimension: PlancheLayout.control,
                child: Icon(
                  PlancheIcons.eye,
                  size: 20,
                  color: PlancheColors.accentDark,
                ),
              ),
            ),
          ),
        ),
      ),
      Expanded(
        child: PlancheButton(
          label: label,
          icon: icon,
          loading: loading,
          onPressed: onPressed,
          height: PlancheLayout.dockHeight,
        ),
      ),
    ],
  );
}

/// Pied `.dock.sgd` : capsule en colonne, bouton plein pleine largeur puis
/// une rangée d'actions texte (précédent à gauche, refus à droite).
class const InspectionStackedDock({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final bool loading = false,
  final List<Widget> actions = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: EgBrightness.pick(
              const Color(0x1F14202A),
              const Color(0x1FFFFFFF),
            ),
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              EgBrightness.pick(
                const Color(0xB8FFFFFF),
                const Color(0xB81F1F1F),
              ),
              EgBrightness.pick(
                const Color(0x80FFFFFF),
                const Color(0x801F1F1F),
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              PlancheButton(
                label: label,
                loading: loading,
                onPressed: onPressed,
                fontSize: 14,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final action in actions) Flexible(child: action),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
