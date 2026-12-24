import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/planche/planche.dart';
import '../../../account/widgets/spaces/space_thumb.dart';
import '../../models/pro_application.dart';
import '../../models/pro_enums.dart';
import '../../utils/pro_dates.dart';

/// « Points à corriger » d'une demande rejetée.
class const RequestIssues({super.key, required final List<ProIssue> issues})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const PlancheSectionHeader(title: 'Points à corriger'),
        PlancheList(
          children: [
            for (final issue in issues)
              PlancheRow(
                title: issue.title,
                subtitle: issue.detail,
                icon: PlancheIcons.exclamationmarkCircle,
                iconTone: PlancheTone.danger,
              ),
          ],
        ),
      ],
    );
  }
}

/// Demande approuvée : l'espace créé, puis les premiers pas.
class const RequestApproved({
  super.key,
  required final ProApplication application,
  required final void Function(String route) onStep,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final trial = application.trialEndsAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheCard(
          child: Row(
            spacing: 12,
            children: [
              const SpaceThumb(size: 48),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(application.name, style: PlancheText.t1),
                    Text(
                      trial == null
                          ? 'Essai gratuit de 15 jours'
                          : 'Essai gratuit de 15 jours · jusqu’au ${ProDates.day(trial)}',
                      style: PlancheText.t2,
                    ),
                  ],
                ),
              ),
              const PlancheBadge(label: 'Essai', tone: PlancheTone.ok),
            ],
          ),
        ),
        if (application.kind == ProKind.agency) ...[
          const PlancheSectionHeader(title: 'Prochaines étapes'),
          PlancheList(
            children: [
              for (final step in _steps)
                PlancheRow(
                  title: step.title,
                  subtitle: step.detail,
                  icon: step.icon,
                  onTap: () => onStep(step.route),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static const _steps = [
    _NextStep(
      icon: PlancheIcons.docText,
      title: 'Compléter l’identité légale',
      detail: 'SIREN, adresse, régime de TVA',
      route: RouteName.agencyOrganization,
    ),
    _NextStep(
      icon: PlancheIcons.personBadgePlus,
      title: 'Inviter un collaborateur',
      detail: 'Administrateur, gestionnaire, comptable',
      route: RouteName.agencyTeam,
    ),
    _NextStep(
      icon: PlancheIcons.house,
      title: 'Ajouter un premier bien',
      detail: 'Villa, appartement, studio…',
      route: RouteName.agencyPropertyForm,
    ),
  ];
}

class const _NextStep({
  required final IconData icon,
  required final String title,
  required final String detail,
  required final String route,
}) {}
