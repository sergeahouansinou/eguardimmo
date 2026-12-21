import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../../profiles/widgets/profile_menu_button.dart';

/// En-tête de l'accueil agence : la personne connectée à gauche, l'agence
/// active (et le changement de profil) à droite.
class const AgencyHeader({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = context.watch<SessionViewModel>().user?.name ?? '';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.navBackground,
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: SizedBox(
        height: AppSpacing.headerBarHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenGutter,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: p.navText, fontWeight: FontWeight.w600),
                ),
              ),
              const NotificationBell(),
              const Flexible(child: ProfileMenuButton()),
            ],
          ),
        ),
      ),
    );
  }
}
