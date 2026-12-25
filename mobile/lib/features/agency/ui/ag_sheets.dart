import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import 'ag_icons.dart';
import 'ag_style.dart';

/// Feuille modale détachée : 10 px sur les côtés, 18 px en bas, rayon 22.
Future<T?> showAgSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: dismissible,
  enableDrag: dismissible,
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
    child: AgSheetSurface(child: builder(sheetContext)),
  ),
);

class const AgSheetSurface({super.key, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.86;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.background,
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
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 16),
              child: child,
            ),
            Positioned(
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
                      borderRadius: const BorderRadius.all(Radius.circular(3)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// En-tête de feuille : titre 16/20 w600, pastille facultative, sous-titre 12/16.
class const AgSheetHeader({
  super.key,
  required final String title,
  final String? subtitle,
  final Widget? badge,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                title,
                style: AgText.of(16, 20, weight: FontWeight.w600),
              ),
            ),
            ?badge,
          ],
        ),
        if (subtitle != null) Text(subtitle!, style: AgText.small),
      ],
    ),
  );
}

class const AgSheetSection({super.key, required final String title})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Text(
      title,
      style: AgText.of(11, 16, weight: FontWeight.w600, color: AgColors.muted),
    ),
  );
}

/// Ligne d'option d'une feuille : icône, libellé, aide, valeur ou chevron.
class const AgSheetRow({
  super.key,
  required final String label,
  final String? hint,
  final IconData? icon,
  final Widget? trailing,
  final VoidCallback? onTap,
  final bool selected = false,
  final bool destructive = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ink = destructive ? AgColors.error : AgColors.text;
    final iconInk = destructive ? AgColors.error : AgColors.muted;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                if (icon != null) Icon(icon, size: 20, color: iconInk),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AgText.of(14, 20, color: ink)),
                      if (hint != null)
                        Text(
                          hint!,
                          style: AgText.of(11, 14, color: AgColors.muted),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(AgIcons.check, size: 18, color: AgColors.accent)
                else
                  ?trailing,
                if (!selected && trailing == null && onTap != null)
                  Icon(AgIcons.chevron, size: 14, color: AgColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Groupe d'options d'une feuille : cadre blanc, filets entre lignes.
class const AgSheetGroup({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.card,
        borderRadius: BorderRadius.circular(AgLayout.radius),
        border: Border.all(color: AgColors.control),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                SizedBox(
                  height: 1,
                  child: ColoredBox(color: AgColors.hairline),
                ),
              children[i],
            ],
          ],
        ),
      ),
    ),
  );
}

/// Dialogue de confirmation : rayon 16, titre 18/24, deux boutons texte.
Future<bool> showAgConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Annuler',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: AgColors.veil,
    builder: (dialogContext) => Dialog(
      backgroundColor: AgColors.card,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(title, style: AgText.of(18, 24, weight: FontWeight.w600)),
            Text(message, style: AgText.of(14, 20, color: AgColors.text2)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(cancelLabel, style: AgText.link),
                ),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(
                    confirmLabel,
                    style: AgText.link.copyWith(
                      color: destructive ? AgColors.error : AgColors.accentDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

void showAgToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        closeIconColor: EgBrightness.pick(null, Colors.white),
        backgroundColor: AgColors.inkFill,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          message,
          style: AgText.of(
            13,
            18,
            weight: FontWeight.w500,
            color: AgColors.onAccent,
          ),
        ),
      ),
    );
}
