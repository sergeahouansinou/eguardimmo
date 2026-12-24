import 'package:flutter/material.dart';

import '../../../auth/models/app_user.dart';
import '../../../sebook/widgets/home/home_style.dart';
import '../../../sebook/widgets/public/public_style.dart';
import '../user_avatar.dart';
import 'account_style.dart';

/// Carte du profil (`.pf`) : photo ou initiales, nom, e-mail ; ouvre le profil.
class const AccountProfileCard({
  super.key,
  required final AppUser user,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Mon profil, ${user.name}, ${user.email}',
      excludeSemantics: true,
      child: Material(
        color: HomeColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PublicLayout.radius),
          side: const BorderSide(color: PublicColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              spacing: 14,
              children: [
                UserAvatar(name: user.name, avatarPath: user.avatarPath),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 20 / 16,
                          fontWeight: FontWeight.w600,
                          color: HomeColors.text,
                        ),
                      ),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PublicText.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  AccountIcons.chevron,
                  size: 16,
                  color: HomeColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
