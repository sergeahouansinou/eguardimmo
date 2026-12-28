import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/widgets/header_back.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/space_switch_button.dart';
import 'kit_buttons.dart';
import 'kit_style.dart';

/// Écran de la maquette : en-tête (de détail ou racine), corps défilant et
/// pied flottant optionnel au-dessus d'un fondu.
class const KitScreen({
  super.key,
  required final Widget body,
  final String? title,
  final List<Widget> actions = const [],
  final Widget? dock,
  final VoidCallback? onBack,
  final bool root = false,
  final bool hideBack = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final reserve = dock == null ? 16.0 : KitLayout.dockReserve;
    return Scaffold(
      backgroundColor: KitColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (root)
              KitRootHeader(actions: actions)
            else
              KitDetailHeader(
                title: title ?? '',
                actions: actions,
                onBack: onBack,
                hideBack: hideBack,
              ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: KitScreenScope(
                      bottomReserve: reserve + (keyboard ? 0 : bottom),
                      child: body,
                    ),
                  ),
                  if (dock != null) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 94,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                KitColors.background.withValues(alpha: 0),
                                KitColors.background,
                              ],
                              stops: const [0, .72],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: KitLayout.gutter,
                      right: KitLayout.gutter,
                      bottom: keyboard ? 8 : KitLayout.dockBottom,
                      child: dock!,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const KitScreenScope({
  super.key,
  required final double bottomReserve,
  required super.child,
}) extends InheritedWidget {
  static double bottomReserveOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<KitScreenScope>()
          ?.bottomReserve ??
      16;

  @override
  bool updateShouldNotify(KitScreenScope oldWidget) =>
      oldWidget.bottomReserve != bottomReserve;
}

/// Colonne défilante du corps (.sh-main) : gouttière de 26 px, 12 px entre
/// blocs, place réservée au pied flottant.
class const KitList({
  super.key,
  required final List<Widget> children,
  final Future<void> Function()? onRefresh,
  final ScrollController? controller,
  final double gap = KitLayout.bodyGap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      controller: controller,
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        KitLayout.gutter,
        4,
        KitLayout.gutter,
        KitScreenScope.bottomReserveOf(context),
      ),
      itemCount: children.length,
      separatorBuilder: (_, _) => SizedBox(height: gap),
      itemBuilder: (_, index) => children[index],
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// En-tête de détail : retour à gauche, titre centré, actions à droite.
class const KitDetailHeader({
  super.key,
  required final String title,
  final List<Widget> actions = const [],
  final VoidCallback? onBack,
  final bool hideBack = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: EgBrightness.pick(
              const Color(0x2414202A),
              const Color(0x24FFFFFF),
            ),
            width: .5,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 18, 4),
        child: SizedBox(
          height: 44,
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: hideBack
                    ? null
                    : KitIconButton(
                        icon: KitIcons.back,
                        tooltip: 'Retour',
                        onPressed:
                            onBack ?? () => Navigator.of(context).maybePop(),
                      ),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      height: 24 / 16,
                      fontWeight: FontWeight.w600,
                      color: KitColors.text,
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: actions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// En-tête racine : personne connectée et agence active, actions et cloche.
/// Au-delà d'une action, la double flèche s'efface pour laisser lire le nom.
class const KitRootHeader({super.key, final List<Widget> actions = const []})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = context.watch<SessionViewModel>().user?.name.trim() ?? '';
    final agency = context.watch<ProfilesViewModel>().active.label;
    final initials = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();
    final pushed = isPushedPage(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        KitLayout.gutter,
        0,
        KitLayout.gutter,
        4,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          spacing: 10,
          children: [
            if (pushed)
              const Expanded(child: HeaderBack())
            else ...[
              Semantics(
                container: true,
                label: 'Compte de $name',
                excludeSemantics: true,
                child: _Ring(initials: initials),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        height: 20 / 15,
                        fontWeight: FontWeight.w600,
                        color: KitColors.text,
                      ),
                    ),
                    Text(
                      agency,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KitText.sub,
                    ),
                  ],
                ),
              ),
            ],
            ...actions,
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!pushed && actions.length < 2) const SpaceSwitchButton(),
                const NotificationBell(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Ring({required final String initials}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: CustomPaint(
        painter: const _RingPainter(),
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: KitColors.accentTint,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: KitColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _RingPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = KitColors.accentTint;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = KitColors.accent;
    final inset = rect.deflate(2);
    canvas
      ..drawArc(inset, 0, 6.2832, false, base)
      ..drawArc(inset, -1.5708, 6.2832 * .63, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
}
