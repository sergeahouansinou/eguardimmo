import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/widgets/planche/planche.dart';

/// Pied `.dock.sgd` : « Signer le document » pleine largeur, puis deux
/// actions texte sur une ligne. Le kit ne connaît que le pied en rangée : le
/// verre est redessiné ici, avec les mêmes teintes.
PlancheDock signatureDock({
  required bool busy,
  required VoidCallback? onSign,
  required VoidCallback onLater,
  required VoidCallback onRefuse,
}) => PlancheDock(
  primary: _GlassDock(
    busy: busy,
    onSign: onSign,
    onLater: onLater,
    onRefuse: onRefuse,
  ),
);

class const _GlassDock({
  required final bool busy,
  required final VoidCallback? onSign,
  required final VoidCallback onLater,
  required final VoidCallback onRefuse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(20);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            color: PlancheColors.dockBase,
            border: Border.all(color: PlancheColors.dockBorder),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [PlancheColors.dockTop, PlancheColors.dockBottom],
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
                  label: 'Signer le document',
                  icon: PlancheIcons.signature,
                  loading: busy,
                  onPressed: busy ? null : onSign,
                ),
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _DockLink(
                          label: 'Signer plus tard',
                          icon: PlancheIcons.clock,
                          color: PlancheColors.accentDark,
                          onPressed: busy ? null : onLater,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _DockLink(
                          label: 'Refuser de signer',
                          icon: PlancheIcons.xmark,
                          color: PlancheColors.error,
                          onPressed: busy ? null : onRefuse,
                        ),
                      ),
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
}

class const _DockLink({
  required final String label,
  required final IconData icon,
  required final Color color,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onPressed,
      semanticLabel: label,
      minWidth: 72,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .45 : (pressed ? .6 : 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 16, color: color)),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: color,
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
