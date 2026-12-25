import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import 'planche_buttons.dart';
import 'planche_style.dart';

enum PlancheDockKind() {
  primary,
  text,
  outlineDanger,
}

/// Action du pied : bouton plein ([PlancheDockButton.primary]), action texte
/// avec icône au-dessus du libellé ([PlancheDockButton.text]) ou bouton blanc
/// cerclé de rouge ([PlancheDockButton.outlineDanger]).
class const PlancheDockButton._({
  required final PlancheDockKind kind,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final bool loading = false,
  Color? color,
}) {
  final Color? _color = color;
  Color get color => _color ?? PlancheColors.accent;

  const PlancheDockButton.primary({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool loading = false,
    Color? color,
  }) : this._(
         kind: PlancheDockKind.primary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         loading: loading,
         color: color,
       );

  const PlancheDockButton.text({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    bool danger = false,
  }) : this._(
         kind: PlancheDockKind.text,
         label: label,
         onPressed: onPressed,
         icon: icon,
         danger: danger,
       );

  const PlancheDockButton.outlineDanger({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
  }) : this._(
         kind: PlancheDockKind.outlineDanger,
         label: label,
         onPressed: onPressed,
         icon: icon,
         danger: true,
       );
}

/// Compteur de gauche (`.xleft`) : « 2 champs requis ».
class const PlancheDockCounter({
  super.key,
  required final String value,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$value $label',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 2, 0),
        child: SizedBox(
          width: 74,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    height: 18 / 15,
                    fontWeight: FontWeight.w600,
                    color: PlancheColors.text,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    height: 13 / 11,
                    color: PlancheColors.muted,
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

/// Message de gauche du pied (`.dock>.t2`, `.dock>.err`).
class const PlancheDockMessage({
  super.key,
  required final String text,
  final bool error = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 10, 0),
      child: Text(
        text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          height: 14 / 11,
          color: error ? PlancheColors.error : PlancheColors.muted,
        ),
      ),
    );
  }
}

/// Pied flottant de la maquette (`.dock`) à une, deux ou trois actions :
/// actions texte à gauche ([start]), bouton plein au centre ([primary]),
/// actions de fin à droite ([end], souvent destructives). Un [primary] seul
/// devient une pilule de 50 px sans capsule ; [lead] porte le compteur ou le
/// message de gauche.
class const PlancheDock({
  super.key,
  final PlancheDockButton? primary,
  final List<PlancheDockButton> start = const [],
  final List<PlancheDockButton> end = const [],
  final Widget? lead,
}) extends StatelessWidget {
  bool get _alone =>
      lead == null && start.isEmpty && end.isEmpty && primary != null;

  bool get _aloneText {
    final all = [...start, ...end];
    return lead == null && primary == null && all.length == 1;
  }

  @override
  Widget build(BuildContext context) {
    if (_alone) return _Pill(button: primary!);
    if (_aloneText) {
      return _Pill(button: [...start, ...end].single);
    }
    final crowded = start.length + end.length > 1;
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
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
            color: EgBrightness.pick(
              const Color(0x66F6F8F8),
              const Color(0x66181818),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                spacing: 2,
                children: [
                  ?lead,
                  for (final button in start) _TextAction(button: button),
                  if (primary != null)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _buildPrimary(primary!, crowded),
                      ),
                    )
                  else
                    const Spacer(),
                  for (final button in end) _TextAction(button: button),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimary(PlancheDockButton button, bool crowded) {
    return PlancheButton(
      label: button.label,
      onPressed: button.onPressed,
      icon: crowded ? null : button.icon,
      loading: button.loading,
      color: button.color,
      fontSize: crowded ? 13 : 14,
    );
  }
}

class const _Pill({required final PlancheDockButton button})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (button.kind == PlancheDockKind.primary) {
      return PlancheButton(
        label: button.label,
        onPressed: button.onPressed,
        icon: button.icon,
        loading: button.loading,
        color: button.color,
        height: PlancheLayout.dockHeight,
      );
    }
    final danger = button.danger;
    return SizedBox(
      width: double.infinity,
      child: Semantics(
        button: true,
        enabled: button.onPressed != null,
        label: button.label,
        excludeSemantics: true,
        child: Material(
          color: EgBrightness.pick(
            const Color(0xDBFFFFFF),
            const Color(0xDB1F1F1F),
          ),
          shape: StadiumBorder(
            side: BorderSide(
              color: danger
                  ? PlancheColors.errorBorder
                  : PlancheColors.ringBorder,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: button.onPressed,
            child: Container(
              height: PlancheLayout.dockHeight,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    if (button.icon != null)
                      Icon(
                        button.icon,
                        size: 18,
                        color: danger
                            ? PlancheColors.error
                            : PlancheColors.accentDark,
                      ),
                    Text(
                      button.label,
                      maxLines: 1,
                      style: PlancheText.button.copyWith(
                        color: danger
                            ? PlancheColors.error
                            : PlancheColors.accentDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _TextAction({required final PlancheDockButton button})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = button.danger
        ? PlancheColors.error
        : PlancheColors.accentDark;
    final outlined = button.kind == PlancheDockKind.outlineDanger;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 64, maxWidth: 92),
      child: Semantics(
        button: true,
        enabled: button.onPressed != null,
        label: button.label,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: button.onPressed,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: outlined
                ? BoxDecoration(
                    color: PlancheColors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: PlancheColors.errorBorder),
                  )
                : null,
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (button.icon != null)
                    Icon(button.icon, size: 16, color: color),
                  Text(
                    button.label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      height: 12 / 11,
                      fontWeight: FontWeight.w600,
                      color: button.onPressed == null
                          ? color.withValues(alpha: .45)
                          : color,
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
}
