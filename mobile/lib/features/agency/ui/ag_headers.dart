import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/theme/brightness.dart';
import '../../../core/utils/initials.dart';
import '../../../core/widgets/header_back.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/space_switch_button.dart';
import 'ag_icons.dart';
import 'ag_style.dart';

/// En-tête des écrans racine : l'anneau d'avatar, le nom et l'agence à gauche,
/// les actions puis la cloche à droite.
class const AgRootHeader({
  super.key,
  final List<Widget> actions = const [],
  final double ring = .63,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = context.watch<SessionViewModel>().user?.name ?? '';
    final agency = context.watch<ProfilesViewModel>().active.label;
    final navigator = Navigator.of(context);
    final pushed = isPushedPage(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
      child: Row(
        spacing: 8,
        children: [
          if (pushed)
            const Expanded(child: HeaderBack())
          else
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: 'Compte et menu de $name',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        RouterManager.go(navigator, RouteName.agencyMenu),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: [
                          AgAvatarRing(initials: initialsOf(name), ratio: ring),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.of(
                                    15,
                                    20,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  agency,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.small,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              ...actions,
              if (!pushed) SpaceSwitchButton(color: AgColors.text2),
              NotificationBell(color: AgColors.text2),
            ],
          ),
        ],
      ),
    );
  }
}

class const AgAvatarRing({
  super.key,
  required final String initials,
  final double ratio = .63,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 44,
      child: CustomPaint(
        painter: _RingPainter(ratio),
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AgColors.accentTint,
              shape: BoxShape.circle,
            ),
            child: Text(
              initials,
              style: AgText.of(
                13,
                20,
                weight: FontWeight.w600,
                color: AgColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _RingPainter(final double ratio) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: 20);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = AgColors.surface;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = AgColors.accent;
    canvas
      ..drawArc(rect, 0, math.pi * 2, false, base)
      ..drawArc(rect, -math.pi / 2, math.pi * 2 * ratio, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.ratio != ratio;
}

/// Barre de titre des écrans secondaires : retour à gauche, titre centré dans
/// l'espace restant, actions à droite, filet fin dessous.
class const AgSubHeader({
  super.key,
  required final String title,
  final List<Widget> actions = const [],
  final VoidCallback? onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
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
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Row(
        children: [
          Tooltip(
            message: 'Retour',
            child: Semantics(
              button: true,
              label: 'Retour',
              excludeSemantics: true,
              child: InkResponse(
                radius: 26,
                onTap: onBack ?? () => Navigator.maybePop(context),
                child: SizedBox.square(
                  dimension: 44,
                  child: Center(
                    child: Icon(AgIcons.back, size: 22, color: AgColors.accent),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AgText.title,
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 2,
              children: actions,
            ),
          ),
        ],
      ),
    ),
  );
}
