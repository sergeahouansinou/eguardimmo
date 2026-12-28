import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_palette.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// Feuille modale unique du projet. `useRootNavigator: true` : la feuille se
/// pose au-dessus de toute barre d'onglets et assombrit tout l'écran.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  bool pinnedHeader = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: Colors.transparent,
    barrierColor: context.palette.overlay,
    elevation: 0,
    sheetAnimationStyle: const AnimationStyle(
      duration: AppMotion.slow,
      reverseDuration: AppMotion.slow,
      curve: AppMotion.standard,
      reverseCurve: AppMotion.standard,
    ),
    builder: (sheetContext) =>
        AppSheet(pinnedHeader: pinnedHeader, child: builder(sheetContext)),
  );
}

class const AppSheet({
  super.key,
  required final Widget child,
  final bool pinnedHeader = false,
}) extends StatelessWidget {
  static const _handleHeight = AppSpacing.xs + 1;

  Widget _frame(EdgeInsets padding, Widget content) => pinnedHeader
      ? Padding(padding: padding, child: content)
      : LayoutBuilder(
          builder: (context, constraints) => SheetViewport(
            height:
                constraints.maxHeight -
                padding.vertical -
                _handleHeight -
                AppSpacing.lg,
            child: SingleChildScrollView(padding: padding, child: content),
          ),
        );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * .88),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: AppRadius.sheet,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: _frame(
            EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.md,
              AppSpacing.screenGutter,
              (pinnedHeader
                      ? math.max(AppSpacing.lg, media.padding.bottom)
                      : AppSpacing.huge) +
                  media.viewInsets.bottom,
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: SizedBox(
                    width: AppSpacing.huge - AppSpacing.sm,
                    height: _handleHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.borderStrong,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (pinnedHeader) Flexible(child: child) else child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hauteur disponible pour le contenu d'une feuille qui défile en entier, afin
/// qu'un contenu puisse s'y borner et garder ses propres parties fixes.
class const SheetViewport({
  super.key,
  required final double height,
  required super.child,
}) extends InheritedWidget {
  static double? maybeHeightOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SheetViewport>()?.height;

  @override
  bool updateShouldNotify(SheetViewport oldWidget) =>
      height != oldWidget.height;
}

/// Contenu d'une feuille ouverte avec `pinnedHeader` : [header] et [footer]
/// restent en place, seul le corps défile.
class const PinnedSheetBody({
  super.key,
  required final List<Widget> header,
  final List<Widget> children = const [],
  final Widget? body,
  final List<Widget> footer = const [],
  final double spacing = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: spacing,
    children: [
      ...header,
      Flexible(
        child:
            body ??
            SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing,
                children: children,
              ),
            ),
      ),
      ...footer,
    ],
  );
}
