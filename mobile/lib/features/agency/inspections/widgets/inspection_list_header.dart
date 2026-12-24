import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/initials.dart';
import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import '../../shared/planche/planche.dart';
import '../../shared/planche/planche_bell.dart';

/// En-tête des listes d'états des lieux : la personne connectée, l'agence
/// active, puis ajout (écriture seulement), configuration et cloche.
class const InspectionListHeader({
  super.key,
  required final String addTooltip,
  final VoidCallback? onAdd,
  final VoidCallback? onConfig,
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
        if (onAdd != null)
          PlancheHeaderAction(
            icon: PlancheIcons.plus,
            tooltip: addTooltip,
            accent: true,
            onPressed: onAdd,
          ),
        if (onConfig != null)
          PlancheHeaderAction(
            icon: PlancheIcons.gear,
            tooltip: 'Configuration des états des lieux',
            onPressed: onConfig,
          ),
      ],
    );
  }
}
