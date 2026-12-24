import 'package:flutter/material.dart';

import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_reg.dart';
import '../../org_ui/ag_style.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';
import 'member_avatar.dart';
import 'member_presentation.dart';
import 'role_presentation.dart';

AgTone _statusTone(MemberStatus status) => switch (status) {
  MemberStatus.active => AgTone.ok,
  MemberStatus.disabled => AgTone.neutral,
  MemberStatus.invited => AgTone.warn,
};

/// Identité centrée de la fiche : initiales, nom, e-mail, rôle et statut.
class const MemberIdentity({super.key, required final TeamMember member})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 4,
        children: [
          MemberAvatar(initials: member.initials, size: 64, fontSize: 20),
          const SizedBox(height: 2),
          Text(
            member.isSelf ? '${member.fullName} (vous)' : member.fullName,
            textAlign: TextAlign.center,
            style: AgText.title.copyWith(fontSize: 16, height: 20 / 16),
          ),
          Text(
            member.email,
            textAlign: TextAlign.center,
            style: AgText.caption,
          ),
          const SizedBox(height: 2),
          AgBadges(
            badges: [
              AgBadge(label: member.role.label, tone: member.role.tone),
              AgBadge(
                label: member.status.label,
                tone: _statusTone(member.status),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Avertissement « Double authentification non activée » (`.al`).
class const TwoFactorAlert({super.key, required final TeamMember member})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final subject = member.isSelf
        ? 'Vos actions sensibles'
        : 'Les actions sensibles';
    final object = member.isSelf ? 'vous sont refusées' : 'lui sont refusées';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: agFrame().copyWith(borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Icon(AgIcons.warning, size: 18, color: AgC.warn),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Double authentification non activée. ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: '$subject (marquées 2FA) $object.'),
                ],
              ),
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: AgC.text2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lignes clé-valeur de la fiche : connexion, ancienneté, périmètre.
class const MemberFacts({super.key, required final TeamMember member})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (member.isInvited)
        (
          'Invitation envoyée',
          member.invitedAt == null ? '—' : dayOf(member.invitedAt!),
        )
      else ...[
        (
          'Dernière connexion',
          member.lastLoginAt == null
              ? 'Jamais connecté'
              : dayAndHour(member.lastLoginAt!),
        ),
        (
          'Membre depuis',
          member.joinedAt == null ? '—' : dayOf(member.joinedAt!),
        ),
      ],
      ('Périmètre', member.scopeLabel),
    ];
    return AgCard(
      gap: 0,
      children: [
        for (var i = 0; i < rows.length; i++)
          AgKv(
            label: rows[i].$1,
            value: rows[i].$2,
            ruled: i < rows.length - 1,
          ),
      ],
    );
  }
}
