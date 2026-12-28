import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/header_back.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../profiles/widgets/space_switch_button.dart';
import 'ag_style.dart';

/// En-tête d'un écran racine : anneau d'initiales, nom du compte et de
/// l'agence, actions (ajout, cloche) à droite.
class const AgRootHeader({
  super.key,
  final List<Widget> actions = const [],
  final bool bell = true,
}) extends StatelessWidget {
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<SessionViewModel>().user?.name ?? '';
    final agency = context.watch<ProfilesViewModel>().active.label;
    final pushed = isPushedPage(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AgLayout.gutter, 6, 8, 4),
      child: Row(
        children: [
          if (pushed)
            const Expanded(child: HeaderBack())
          else
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  spacing: 10,
                  children: [
                    _Ring(initials: initials(name)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              height: 20 / 15,
                              fontWeight: FontWeight.w600,
                              color: AgC.text,
                            ),
                          ),
                          Text(
                            agency,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AgText.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ...actions,
          if (!pushed) const SpaceSwitchButton(),
          if (bell) const NotificationBell(),
        ],
      ),
    );
  }
}

class const _Ring({required final String initials}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 44,
        child: CustomPaint(
          painter: const _RingPainter(),
          child: Center(
            child: Text(
              initials,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AgC.accentDark,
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
    final arc = rect.deflate(2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AgC.accentTint;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AgC.accent;
    canvas.drawCircle(rect.center, arc.width / 2, base);
    canvas.drawArc(arc, -1.5708, 6.2832 * .63, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
}
