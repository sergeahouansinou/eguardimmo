import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/header_back.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../profiles/widgets/space_switch_button.dart';
import 'more_drawer.dart';
import 'space_style.dart';

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p.substring(0, 1).toUpperCase());
  return letters.isEmpty ? '?' : letters.join();
}

/// En-tête des écrans racines : avatar à anneau, nom, espace actif et cloche.
/// Toucher l'avatar ouvre le menu « Plus ».
class const SpaceTopBar({
  super.key,
  required final String subtitle,
  final double progress = 1,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = context.select<SessionViewModel, String>(
      (session) => session.user?.name ?? '',
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HomeLayout.headerGutter,
        0,
        HomeLayout.headerGutter - 10,
        4,
      ),
      child: Row(
        children: [
          if (isPushedPage(context)) const HeaderBack(),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Compte et menu de $name',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => showMoreDrawer(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    spacing: 10,
                    children: [
                      _Avatar(initials: initialsOf(name), progress: progress),
                      Expanded(
                        child: Column(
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
                                color: HomeColors.text,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SpText.support,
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
          const SpaceSwitchButton(),
          const NotificationBell(),
        ],
      ),
    );
  }
}

class const _Avatar({
  required final String initials,
  required final double progress,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: CustomPaint(
        painter: _RingPainter(progress),
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HomeColors.accentTint,
            ),
            child: Text(
              initials,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: HomeColors.accentDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter(final double progress) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arc = rect.deflate(2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = HomeColors.surface;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = HomeColors.accent;
    canvas.drawCircle(arc.center, arc.width / 2, track);
    canvas.drawArc(
      arc,
      -1.5707963267948966,
      6.283185307179586 * progress.clamp(0, 1),
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
