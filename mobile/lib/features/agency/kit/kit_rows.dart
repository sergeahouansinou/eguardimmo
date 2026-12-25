import 'package:flutter/material.dart';

import 'kit_buttons.dart';
import 'kit_style.dart';

enum KitTone() {
  ok,
  danger,
  neutral,
  info,
  warning;

  Color get text => switch (this) {
    ok => KitColors.okDark,
    danger => KitColors.error,
    neutral => KitColors.muted,
    info => KitColors.accentDark,
    warning => KitColors.night,
  };

  Color get ring => switch (this) {
    ok => KitColors.ok,
    danger => KitColors.error,
    neutral => KitColors.frame,
    info => KitColors.accent,
    warning => KitColors.night,
  };
}

/// Pastille d'initiales cerclée de la couleur du statut (.av2).
class const KitAvatar({
  super.key,
  required final String initials,
  final KitTone tone = KitTone.neutral,
  final double size = 36,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            left: -3.5,
            right: -3.5,
            top: -3.5,
            bottom: -3.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: KitColors.card,
                border: Border.all(color: tone.ring, width: 1.5),
              ),
            ),
          ),
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: KitColors.surface,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: TextStyle(
                fontSize: size >= 44 ? 15 : 12,
                fontWeight: FontWeight.w600,
                color: KitColors.text2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Initiales d'un nom : deux premières lettres en majuscules.
String kitInitials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((word) => word.isNotEmpty)
    .take(2)
    .map((word) => word.characters.first.toUpperCase())
    .join();

/// Ligne repliable d'un registre (.rw) : avatar, titre et sous-titre,
/// statut et montant à droite ; au toucher, les actions se déploient.
class const KitExpandRow({
  super.key,
  required final String title,
  required final String subtitle,
  required final bool expanded,
  required final VoidCallback onToggle,
  required final List<Widget> actions,
  final String? initials,
  final KitTone tone = KitTone.neutral,
  final String? status,
  final String? trailing,
  final Widget? leading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: expanded,
          label: [title, subtitle, ?status, ?trailing].join(', '),
          excludeSemantics: true,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    leading ??
                        KitAvatar(
                          initials: initials ?? kitInitials(title),
                          tone: tone,
                        ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.title,
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KitText.sub,
                          ),
                        ],
                      ),
                    ),
                    if (status != null || trailing != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (status != null)
                            Text(
                              status!,
                              style: TextStyle(
                                fontSize: 12,
                                height: 16 / 12,
                                fontWeight: FontWeight.w600,
                                color: tone.text,
                              ),
                            ),
                          if (trailing != null)
                            Text(
                              trailing!,
                              style: TextStyle(
                                fontSize: 13,
                                height: 18 / 13,
                                fontWeight: FontWeight.w500,
                                color: KitColors.text2,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: const Cubic(.22, 1, .36, 1),
          alignment: Alignment.topCenter,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(60, 0, 12, 8),
                  child: Wrap(spacing: 16, children: actions),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Action d'une ligne dépliée : bouton texte de 13 px.
class const KitRowAction({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.accentDark;

  @override
  Widget build(BuildContext context) => KitTextButton(
    label: label,
    onPressed: onPressed,
    small: true,
    color: color,
  );
}
