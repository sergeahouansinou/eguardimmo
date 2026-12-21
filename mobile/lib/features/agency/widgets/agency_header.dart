import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../profiles/widgets/profile_menu_button.dart';

/// En-tête de l'accueil agence : la personne connectée à gauche, l'agence
/// active (et le changement de profil) à droite.
class const AgencyHeader({super.key}) extends StatelessWidget {
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w.substring(0, 1).toUpperCase()).join();
  }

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
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: AppSpacing.md + AppSpacing.xs,
                  backgroundColor: p.primarySoft,
                  child: Text(
                    initials(name),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: p.onPrimarySoft,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: p.navText, fontWeight: FontWeight.w600),
                ),
              ),
              const Flexible(child: ProfileMenuButton()),
            ],
          ),
        ),
      ),
    );
  }
}
