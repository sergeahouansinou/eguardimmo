import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/initials.dart';
import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import '../../shared/planche/planche.dart';
import '../../shared/planche/planche_bell.dart';

/// En-tête des listes de ménage : la personne connectée, l'agence active, puis
/// assignation automatique et cloche.
class const HousekeepingListHeader({
  super.key,
  final VoidCallback? onAutoAssign,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final name = context.watch<SessionViewModel>().user?.name ?? '';
    final agency = context.watch<ProfilesViewModel>().active.label;
    return PlancheListHeader(
      name: name,
      subtitle: agency,
      initials: initialsOf(name),
      onOpenMenu: () => openProfileMenu(context),
      bell: const PlancheBell(),
      actions: [
        if (onAutoAssign != null)
          PlancheHeaderAction(
            icon: PlancheIcons.wand,
            tooltip: 'Auto-assigner les tâches',
            highlighted: true,
            onPressed: onAutoAssign,
          ),
      ],
    );
  }
}
