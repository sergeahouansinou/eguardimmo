import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/initials.dart';
import '../../../auth/viewmodels/session_viewmodel.dart';
import '../../../profiles/viewmodels/profiles_viewmodel.dart';
import '../../../profiles/widgets/profile_menu_button.dart';
import '../../shared/planche/planche.dart';
import '../../shared/planche/planche_bell.dart';

/// En-tête de la maintenance : la personne connectée, l'agence active, puis
/// ajout, génération des interventions planifiées (écriture seulement) et cloche.
class const MaintenanceListHeader({
  super.key,
  final VoidCallback? onAdd,
  final VoidCallback? onGenerate,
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
            tooltip: 'Ajouter à la maintenance',
            accent: true,
            onPressed: onAdd,
          ),
        if (onGenerate != null)
          PlancheHeaderAction(
            icon: PlancheIcons.wand,
            tooltip: 'Générer les interventions planifiées',
            highlighted: true,
            onPressed: onGenerate,
          ),
      ],
    );
  }
}
