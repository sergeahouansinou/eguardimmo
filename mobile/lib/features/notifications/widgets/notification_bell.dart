import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../sebook/widgets/home/home_style.dart';
import '../viewmodels/unread_count_viewmodel.dart';

/// Cloche des notifications avec le nombre de non lues, pour l'en-tête des
/// écrans principaux.
class const NotificationBell({super.key, Color? color})
    extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? HomeColors.text2;

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<UnreadCountViewModel>().state.dataOrNull ?? 0;
    final navigator = Navigator.of(context);
    return Tooltip(
      message: 'Notifications',
      child: Semantics(
        button: true,
        label: unread > 0
            ? 'Notifications, $unread non lue${unread > 1 ? 's' : ''}'
            : 'Notifications',
        excludeSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => RouterManager.go(navigator, RouteName.notifications),
          child: SizedBox.square(
            dimension: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(HomeIcons.bell, size: 22, color: color),
                if (unread > 0)
                  Positioned(top: 7, right: 6, child: _Badge(count: unread)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Badge({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: HomeColors.errorFill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: HomeColors.background, width: 2),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w600,
          color: HomeColors.onAccent,
        ),
      ),
    );
  }
}
