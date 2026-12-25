import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_sections.dart';
import '../../kit/kit_style.dart';

/// Pastille d'initiales de la fiche (.av) : fond blanc, filet d'accent clair.
class const TenantAvatar({
  super.key,
  required final String initials,
  final double size = 56,
  final double fontSize = 19,
  final bool tinted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tinted ? KitColors.accentTint : KitColors.card,
          shape: BoxShape.circle,
          border: tinted
              ? null
              : Border.all(
                  color: EgBrightness.pick(
                    const Color(0xFFBFD8DF),
                    EgTokens.darkBorderToggle,
                  ),
                  width: 1.5,
                ),
        ),
        child: initials.isEmpty
            ? Icon(
                KitIcons.person,
                size: size * .46,
                color: KitColors.accentDark,
              )
            : Text(
                initials,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                  color: KitColors.accentDark,
                ),
              ),
      ),
    );
  }
}

/// Carte aperçu (.pv) : avatar, nom, sous-ligne, pastille facultative.
class const TenantPreviewCard({
  super.key,
  required final String initials,
  required final String name,
  required final String subtitle,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        spacing: 12,
        children: [
          TenantAvatar(initials: initials),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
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
          if (trailing != null) Flexible(child: trailing!),
        ],
      ),
    );
  }
}

/// Pastille de statut texte seul (.bd ok, wa, gr).
class const TenantBadge({super.key, required final String label, Color? color})
    extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.okDark;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      color: color,
    ),
  );
}

/// Bouton de pièce (.idr) : cadre pointillé tant qu'aucun fichier n'est joint.
class const TenantFileButton({
  super.key,
  required final String title,
  required final String subtitle,
  required final IconData icon,
  required final VoidCallback onTap,
  final bool filled = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: CustomPaint(
          painter: _FramePainter(dashed: !filled),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                spacing: 10,
                children: [
                  Icon(icon, size: 22, color: KitColors.accentDark),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: FontWeight.w600,
                            color: KitColors.accentDark,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: KitText.tiny,
                        ),
                      ],
                    ),
                  ),
                  Icon(KitIcons.chevronRight, size: 16, color: KitColors.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _FramePainter({required final bool dashed}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = KitColors.card);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = KitColors.accent;
    final path = Path()..addRRect(rect.deflate(.5));
    if (!dashed) {
      canvas.drawPath(path, line);
      return;
    }
    for (final metric in path.computeMetrics()) {
      var at = 0.0;
      while (at < metric.length) {
        canvas.drawPath(metric.extractPath(at, at + 4), line);
        at += 7;
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => oldDelegate.dashed != dashed;
}

/// Pastille d'état du locataire (.st) : point, texte, fond teinté.
class const TenantStatePill({
  super.key,
  required final String label,
  final bool active = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = active ? KitColors.accentDark : KitColors.text2;
    final base = active ? KitColors.accent : KitColors.muted;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: base.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: base.withValues(alpha: .4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: base, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 6),
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 14 / 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum TenantPillTone() {
  ok,
  danger,
  neutral;

  Color get color => switch (this) {
    ok => KitColors.okDark,
    danger => KitColors.error,
    neutral => KitColors.text2,
  };

  Color get fill => switch (this) {
    ok => KitColors.okTint,
    danger => KitColors.errorTint,
    neutral => KitColors.surface,
  };
}

/// Pastille de statut d'une ligne (.bd) : texte teinté sur fond clair.
class const TenantPill({
  super.key,
  required final String label,
  final TenantPillTone tone = TenantPillTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 22),
    padding: const EdgeInsets.symmetric(horizontal: 9),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: tone.fill,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: TextStyle(
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w600,
        color: tone.color,
      ),
    ),
  );
}

/// Titre de section avec action à droite ; sous le texte agrandi, l'action
/// passe sous le titre pour ne jamais déborder.
class const TenantSectionHeader({
  super.key,
  required final String title,
  required final Widget trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
      return KitSection(title: title, trailing: trailing);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSection(title: title),
        Align(alignment: Alignment.centerLeft, child: trailing),
      ],
    );
  }
}
