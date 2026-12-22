import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../user_avatar.dart';

/// Avatar de la maquette 32 (`.avb`) : 88 px, initiales de 28 px ; la photo
/// prend la place des initiales quand la personne en a une.
class const ProfileAvatar({
  super.key,
  required final String name,
  required final String? avatarPath,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static const size = 88.0;

  @override
  Widget build(BuildContext context) {
    final path = avatarPath;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: PlancheTappable(
          onTap: onTap,
          semanticLabel: 'Modifier la photo de profil',
          focusRadius: size / 2,
          minWidth: size,
          minHeight: size,
          builder: (context, pressed) => Opacity(
            opacity: pressed ? .7 : 1,
            child: path == null
                ? Container(
                    width: size,
                    height: size,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: PlancheColors.avatarLargeFill,
                    ),
                    child: Text(
                      PlancheAvatar.initialsOf(name),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        color: PlancheColors.accentDark,
                      ),
                    ),
                  )
                : UserAvatar(name: name, avatarPath: path, size: size),
          ),
        ),
      ),
    );
  }
}
