import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_controls.dart';
import '../../../kit/kit_sections.dart';
import '../../../kit/kit_style.dart';
import '../../models/tenant_rent.dart';
import '../tenant_atoms.dart';
import '../tenant_icons.dart';

class const TenantDuplicateCard({
  super.key,
  required final String message,
  required final bool accepted,
  required final ValueChanged<bool> onChanged,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: KitCard(
        framed: true,
        gap: 6,
        children: [
          const Row(
            spacing: 8,
            children: [
              Icon(KitIcons.warning, size: 18, color: KitColors.night),
              Text('Doublon possible', style: KitText.title),
            ],
          ),
          Text(message, style: KitText.sub.copyWith(color: KitColors.text2)),
          KitCheckRow(
            label: 'Créer quand même',
            value: accepted,
            onChanged: onChanged,
          ),
          if (error != null) Text(error!, style: KitText.error),
        ],
      ),
    );
  }
}

class const TenantInviteCard({
  super.key,
  required final bool value,
  required final ValueChanged<bool> onChanged,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return KitCard(
      children: [
        KitSwitchRow(
          icon: TenantIcons.tenantAccess,
          title: 'Inviter à l’espace locataire',
          subtitle: 'Quittances, paiements et documents en ligne',
          value: value,
          onChanged: onChanged,
        ),
        if (error != null) Text(error!, style: KitText.error),
      ],
    );
  }
}

/// État de l'accès à l'espace locataire d'une fiche existante : invitation,
/// renvoi et révocation.
class const TenantAccessCard({
  super.key,
  required final TenantAccess access,
  required final VoidCallback? onInvite,
  required final VoidCallback? onRevoke,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (badge, color, subtitle) = switch (access.status) {
      TenantAccessStatus.none => (
        'Aucun accès',
        KitColors.muted,
        'Aucun compte lié à cette fiche',
      ),
      TenantAccessStatus.invited => (
        'Invité',
        KitColors.night,
        [
          'Invitation envoyée',
          if (access.expiresAt case final until?)
            'expire le ${Formatters.dateLong(until)}',
        ].join(' · '),
      ),
      TenantAccessStatus.linked => (
        'Lié',
        KitColors.okDark,
        access.linkedAt == null
            ? 'Compte lié à cette fiche'
            : 'Compte lié depuis le ${Formatters.dateLong(access.linkedAt!)}',
      ),
    };
    return KitCard(
      framed: true,
      children: [
        Row(
          spacing: 10,
          children: [
            const Icon(
              TenantIcons.tenantAccess,
              size: 24,
              color: KitColors.accentDark,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Espace locataire',
                    style: KitText.title.copyWith(
                      fontSize: 13,
                      height: 18 / 13,
                    ),
                  ),
                  Text(subtitle, style: KitText.tiny),
                ],
              ),
            ),
            Flexible(
              child: TenantBadge(label: badge, color: color),
            ),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 4,
          children: [
            KitTextButton(
              label: access.status == TenantAccessStatus.none
                  ? 'Inviter'
                  : 'Renvoyer l’invitation',
              icon: TenantIcons.resend,
              small: true,
              onPressed: onInvite,
            ),
            if (access.status != TenantAccessStatus.none)
              KitTextButton(
                label: 'Révoquer l’accès',
                small: true,
                color: KitColors.error,
                onPressed: onRevoke,
              ),
          ],
        ),
      ],
    );
  }
}
