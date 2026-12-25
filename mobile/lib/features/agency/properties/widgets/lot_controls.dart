import 'package:flutter/material.dart';

import '../../../../core/media/auth_image.dart';
import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../../ui/ag_svg_path.dart';
import 'lot_icons.dart';

const lotPillVeil = Color(0x9914202A);
Color get lotChipWhite =>
    EgBrightness.pick(const Color(0xF2FFFFFF), const Color(0xF21F1F1F));

/// Pastille blanche posée sur une photo (état du bien, photo principale).
class const LotPhotoBadge(final String label, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: lotChipWhite,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(label, style: AgText.of(12, 16, weight: FontWeight.w600)),
  );
}

/// Pastille sombre posée sur une photo (position dans la série).
class const LotPhotoPill({
  super.key,
  required final String text,
  final IconData? icon,
  final double height = 26,
  final double fontSize = 12,
  final double lineHeight = 20,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: EdgeInsets.symmetric(horizontal: icon == null ? 7 : 8),
    decoration: BoxDecoration(
      color: lotPillVeil,
      borderRadius: BorderRadius.circular(height / 2),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        if (icon != null) Icon(icon, size: 14, color: AgColors.onAccent),
        Text(
          text,
          style: AgText.of(fontSize, lineHeight, color: AgColors.onAccent),
        ),
      ],
    ),
  );
}

/// Fond d'une photo absente : dégradé de la maquette et maison à feuille.
class const LotPlaceholder({super.key, final double icon = 44})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-.34, -.94),
          end: const Alignment(.34, .94),
          colors: [
            EgBrightness.pick(
              const Color(0xFFEDF5F7),
              EgTokens.darkActionSubtle,
            ),
            AgColors.thumbEnd,
          ],
        ),
      ),
      child: Center(
        child: SizedBox.square(
          dimension: icon,
          child: const CustomPaint(painter: _HousePainter()),
        ),
      ),
    ),
  );
}

class const _HousePainter() extends CustomPainter {
  static const _strokes = [
    'M3 10.5 12 3l9 7.5',
    'M5 9.2V20h5.4',
    'M19 9.2v2.6',
    'M12.4 20.6c0-4 2.5-6.4 7.2-6.4 0 4.5-2.5 6.4-7.2 6.4z',
    'M12.4 20.6c1.2-1.9 2.5-3 4.2-3.9',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final stroke in _strokes) {
      path.addPath(parseSvgPath(stroke), Offset.zero);
    }
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AgColors.accent.withValues(alpha: .75),
      );
  }

  @override
  bool shouldRepaint(_HousePainter old) => false;
}

/// Photo de l'API remplissant son cadre, ou le fond de la maquette.
class const LotPhotoImage({
  super.key,
  required final String? path,
  required final String label,
  final double icon = 44,
  final int cacheWidth = 720,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final placeholder = LotPlaceholder(icon: icon);
    final source = path;
    if (source == null) return placeholder;
    return SizedBox.expand(
      child: AuthImage(
        path: source,
        semanticLabel: label,
        cacheWidth: cacheWidth,
        fallback: placeholder,
      ),
    );
  }
}

/// Commutateur de 48 × 28 de la maquette, zone de toucher de 44 px.
class const LotSwitch({
  super.key,
  required final bool value,
  required final String label,
  required final ValueChanged<bool>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    enabled: onChanged != null,
    label: label,
    excludeSemantics: true,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: SizedBox(
        width: 48,
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 48,
            height: 28,
            decoration: BoxDecoration(
              color: value ? AgColors.accentFill : AgColors.sheetHandle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 120),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: SizedBox.square(
                  dimension: 24,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AgColors.onAccent,
                      shape: BoxShape.circle,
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

/// Compteur « − valeur + » : deux boutons carrés de 40 px autour du nombre.
class const LotCounter({
  super.key,
  required final int value,
  required final String minusLabel,
  required final String plusLabel,
  required final VoidCallback? onMinus,
  required final VoidCallback? onPlus,
  final double valueWidth = 26,
  final double gap = 8,
  final double fontSize = 16,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: gap,
    children: [
      _StepButton(icon: LotIcons.minus, label: minusLabel, onTap: onMinus),
      SizedBox(
        width: valueWidth,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: AgText.of(fontSize, 20, weight: FontWeight.w700),
        ),
      ),
      _StepButton(icon: AgIcons.add, label: plusLabel, onTap: onPlus),
    ],
  );
}

class const _StepButton({
  required final IconData icon,
  required final String label,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: AgColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: AgColors.control),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox.square(
          dimension: 40,
          child: Icon(icon, size: 20, color: AgColors.accentDark),
        ),
      ),
    ),
  );
}

/// Compteur du coin de la barre de titre (« 5 photos »), borné pour ne pas
/// pousser le titre hors de l'écran aux grandes tailles de texte.
class const LotCountText(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 76),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgText.of(
          12,
          16,
          weight: FontWeight.w600,
          color: AgColors.muted,
        ),
      ),
    ),
  );
}

enum LotBadgeTone() {
  ok,
  warning,
  error,
  info,
  neutral;

  Color get ink => switch (this) {
    ok => AgColors.successDark,
    warning => AgColors.warningDark,
    error => AgColors.error,
    info => AgColors.accentDark,
    neutral => AgColors.muted,
  };
}

/// État en texte coloré, sans fond : le style des pastilles hors photo.
class const LotBadge(
  final String label, {
  super.key,
  final LotBadgeTone tone = LotBadgeTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AgText.of(12, 16, weight: FontWeight.w600, color: tone.ink),
  );
}
