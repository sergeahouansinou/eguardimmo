import 'package:flutter/material.dart';

import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';

/// Feuille blanche des planches de biens (le kit pose un fond gris-bleu) :
/// même géométrie que showAgSheet, 10 px de marge latérale et rayon 22.
Future<T?> showLotSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: AgColors.veil,
  elevation: 0,
  builder: (sheetContext) => Padding(
    padding: EdgeInsets.fromLTRB(
      AgLayout.sheetInset,
      0,
      AgLayout.sheetInset,
      18,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E14202A),
            offset: Offset(0, 8),
            blurRadius: 28,
          ),
        ],
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * .86,
        ),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(top: 18, bottom: 16),
              child: builder(sheetContext),
            ),
            const Positioned(
              top: 7,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 36,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AgColors.sheetHandle,
                      borderRadius: BorderRadius.all(Radius.circular(3)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

class const LotSheetTitle(final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Semantics(
      header: true,
      child: Text(title, style: AgText.sheetTitle),
    ),
  );
}

/// Ligne d'une feuille d'actions : icône, libellé, aide facultative ; une
/// ligne verrouillée reste lisible à demi-opacité.
class const LotMenuRow({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final String? hint,
  final bool locked = false,
  final bool muted = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: hint == null ? label : '$label. $hint',
    excludeSemantics: true,
    child: Opacity(
      opacity: locked ? .5 : 1,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              spacing: 12,
              children: [
                Icon(icon, size: 20, color: AgColors.muted),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AgText.of(
                          15,
                          20,
                          color: muted ? AgColors.text2 : AgColors.text,
                        ),
                      ),
                      if (hint != null) Text(hint!, style: AgText.tiny),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Section d'une feuille : intitulé 11/16 muted puis groupe de lignes à filets.
class const LotSheetSection({
  super.key,
  required final String title,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(
          title,
          style: AgText.of(
            11,
            16,
            weight: FontWeight.w600,
            color: AgColors.muted,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                const ColoredBox(
                  color: AgColors.line,
                  child: SizedBox(height: 1),
                ),
              children[i],
            ],
          ],
        ),
      ),
    ],
  );
}

/// Ligne d'un groupe de la feuille de gestion : icône, libellé 14/20, aide
/// 11/14 et, à droite, un contrôle ou un chevron.
class const LotGroupRow({
  super.key,
  required final IconData icon,
  required final String label,
  final String? hint,
  final Widget? trailing,
  final VoidCallback? onTap,
  final bool locked = false,
  final bool chevron = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final row = Opacity(
      opacity: locked ? .5 : 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, size: 20, color: AgColors.muted),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AgText.of(14, 20)),
                    if (hint != null) Text(hint!, style: AgText.tiny),
                  ],
                ),
              ),
              ?trailing,
              if (chevron)
                const Icon(AgIcons.chevron, size: 14, color: AgColors.muted),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: hint == null ? label : '$label. $hint',
      excludeSemantics: true,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}
