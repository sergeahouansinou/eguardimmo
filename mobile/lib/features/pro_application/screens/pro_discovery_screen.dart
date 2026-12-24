import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/planche/planche.dart';
import '../widgets/discovery/pro_benefit.dart';
import '../widgets/discovery/pro_cta.dart';
import '../widgets/discovery/pro_hero.dart';
import '../widgets/pro_colors.dart';

/// Maquette 55 : « Devenir Pro », ce que l'espace professionnel apporte.
class const ProDiscoveryScreen({super.key}) extends StatelessWidget {
  static const benefits = [
    ProBenefitData(
      icon: PlancheIcons.share,
      title: 'Publiez vos annonces',
      detail: 'Location longue durée et courts séjours, visibles par tous les visiteurs.',
    ),
    ProBenefitData(
      icon: PlancheIcons.squareList,
      title: 'Gestion locative complète',
      detail: 'Baux, loyers, quittances, recouvrement et régularisation des charges.',
    ),
    ProBenefitData(
      icon: PlancheIcons.calendar,
      title: 'Réservations en ligne',
      detail: 'Disponibilités, devis et paiement en ligne pour vos séjours.',
    ),
    ProBenefitData(
      icon: PlancheIcons.docCheckmark,
      title: 'États des lieux',
      detail: 'Check-in et check-out signés sur mobile, avec photos.',
    ),
    ProBenefitData(
      icon: PlancheIcons.chartBarAltFill,
      title: 'Comptabilité et banque',
      detail: 'Grand livre, factures, rapprochement bancaire et rapports.',
    ),
    ProBenefitData(
      icon: PlancheIcons.person3Fill,
      title: 'Collaborez en équipe',
      detail: 'Propriétaire, administrateur, gestionnaire ou comptable : chacun ses accès.',
    ),
    ProBenefitData(
      icon: PlancheIcons.bellFill,
      title: 'Notifications intelligentes',
      detail: 'Alertes sur les impayés, incidents et échéances de baux.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PlancheScaffold(
      title: 'Devenir Pro',
      body: Column(
        children: [
          Expanded(
            child: ColoredBox(
              color: ProColors.deep,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  const Positioned(
                    right: -80,
                    top: -70,
                    child: _Disc(size: 220, color: Color(0x14FFFFFF)),
                  ),
                  const Positioned(
                    left: -110,
                    top: 340,
                    child: _Disc(size: 260, color: Color(0x0FFFFFFF)),
                  ),
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      PlancheLayout.edge,
                      12,
                      PlancheLayout.edge,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: PlancheLayout.gap,
                      children: [
                        const ProHero(),
                        for (final benefit in benefits)
                          ProBenefit(data: benefit),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ProCta(
            onPressed: () =>
                Navigator.of(context)
                    .pushNamed<Object?>(RouteName.proAssistant),
          ),
        ],
      ),
    );
  }
}

class const _Disc({required final double size, required final Color color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
