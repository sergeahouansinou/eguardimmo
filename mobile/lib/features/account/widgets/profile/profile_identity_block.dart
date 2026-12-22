import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../auth/models/app_user.dart';
import '../../utils/account_dates.dart';
import '../user_avatar.dart';

/// Bloc `.pr` de la maquette 31 : avatar, nom, e-mail, statut de l'adresse et
/// pastille de dernière connexion.
class const ProfileIdentityBlock({super.key, required final AppUser user})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lastLogin = user.lastLoginAt;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 12,
            children: [
              if (user.avatarPath == null)
                PlancheAvatar(
                  initials: PlancheAvatar.initialsOf(user.name),
                  size: PlancheAvatarSize.large,
                )
              else
                UserAvatar(name: user.name, avatarPath: user.avatarPath),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t1.copyWith(
                        fontSize: 16,
                        height: 22 / 16,
                      ),
                    ),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PlancheText.t2,
                    ),
                  ],
                ),
              ),
              if (user.emailVerified)
                const PlancheBadge(
                  label: 'Vérifié',
                  tone: PlancheTone.ok,
                  icon: PlancheIcons.checkmarkSealFill,
                )
              else
                const PlancheBadge(
                  label: 'Non vérifié',
                  tone: PlancheTone.warning,
                ),
            ],
          ),
          if (lastLogin != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: PlancheColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                spacing: 8,
                children: [
                  const ExcludeSemantics(
                    child: Icon(
                      PlancheIcons.calendar,
                      size: 16,
                      color: PlancheColors.muted,
                    ),
                  ),
                  const Flexible(
                    child: Text(
                      'Dernière connexion',
                      style: TextStyle(
                        fontSize: 12,
                        color: PlancheColors.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      AccountDates.login(lastLogin),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: PlancheColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
