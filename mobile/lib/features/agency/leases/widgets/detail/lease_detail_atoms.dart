import 'package:flutter/material.dart';

import '../../../kit/kit_rows.dart';
import '../../../kit/kit_style.dart';

abstract final class LeaseIcons() {
  static const pencil = IconData(0xf37e, fontFamily: 'AuthIcons');
  static const shield = IconData(0xf5ce, fontFamily: 'AuthIcons');
  static const signed = IconData(0xf8d2, fontFamily: 'AuthIcons');
  static const tenantCard = IconData(0xf8d4, fontFamily: 'AuthIcons');
  static const renew = IconData(0xf49a, fontFamily: 'AuthIcons');
  static const notice = IconData(0xf422, fontFamily: 'AuthIcons');
  static const end = IconData(0xf404, fontFamily: 'AuthIcons');
  static const receipts = IconData(0xf639, fontFamily: 'AuthIcons');
  static const add = IconData(0xf48a, fontFamily: 'AuthIcons');
  static const payments = IconData(0xf8ed, fontFamily: 'AuthIcons');
  static const expenses = IconData(0xf616, fontFamily: 'AuthIcons');
  static const inspections = IconData(0xf6e8, fontFamily: 'AuthIcons');
  static const documents = IconData(0xf434, fontFamily: 'AuthIcons');
  static const contract = IconData(0xf631, fontFamily: 'AuthIcons');
  static const download = IconData(0xf4ed, fontFamily: 'AuthIcons');
  static const insurance = IconData(0xf7cf, fontFamily: 'AuthIcons');
  static const note = IconData(0xf44c, fontFamily: 'AuthIcons');
  static const chevron = IconData(0xf3d3, fontFamily: 'AuthIcons');
  static const check = IconData(0xf3fd, fontFamily: 'AuthIcons');
}

/// Statut en texte coloré (.bd) : 12 px gras, sans pastille.
class const LeaseBadge(
  final String text, {
  super.key,
  final KitTone tone = KitTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      color: tone.text,
    ),
  );
}

/// Titre de section suivi d'un registre (.sech sans filet).
class const LeaseSectionTitle(final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: SizedBox(
      height: 26,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          header: true,
          child: Text(title, style: KitText.section),
        ),
      ),
    ),
  );
}

class const _Glyph(final IconData icon, {Color? color})
    extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.accentDark;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 24,
    child: Center(child: Icon(icon, size: 18, color: color)),
  );
}

/// Ligne de navigation d'un registre (.li) : icône, libellé, chevron ou
/// glyphe de téléchargement.
class const LeaseLinkRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback? onTap,
  final IconData trailing = LeaseIcons.chevron,
  final String? detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                _Glyph(icon),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w500,
                          color: KitColors.text,
                        ),
                      ),
                      if (detail != null) Text(detail!, style: KitText.tiny),
                    ],
                  ),
                ),
                Icon(trailing, size: 14, color: KitColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ligne grisée d'un registre (.rd) : fonction pas encore ouverte.
class const LeaseDisabledRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final String reason,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, $reason',
      excludeSemantics: true,
      child: Opacity(
        opacity: .55,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                _Glyph(icon, color: KitColors.muted),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: FontWeight.w600,
                          color: KitColors.text,
                        ),
                      ),
                      Text(reason, style: KitText.tiny),
                    ],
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

/// Ligne libellé / valeur d'un registre (.kvl) : valeur grasse et statut
/// coloré à droite.
class const LeaseKeyRow({
  super.key,
  required final String label,
  required final String value,
  Color? valueColor,
  final String? badge,
  final KitTone badgeTone = KitTone.ok,
}) extends StatelessWidget {
  final Color? _valueColor = valueColor;
  Color get valueColor => _valueColor ?? KitColors.text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: [label, value, ?badge].join(', '),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              Flexible(
                flex: 2,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    color: KitColors.muted,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    Text(
                      value,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        fontWeight: FontWeight.w600,
                        color: valueColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (badge != null) LeaseBadge(badge!, tone: badgeTone),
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

/// Bouton à contour (.btn2 des feuilles) : capsule de 44 px.
class const LeaseOutlineButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  Color? color,
  Color? borderColor,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.accentDark;

  final Color? _borderColor = borderColor;
  Color get borderColor => _borderColor ?? KitColors.border;
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: Material(
          color: Colors.transparent,
          shape: StadiumBorder(side: BorderSide(color: borderColor)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w600,
                    color: color,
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
