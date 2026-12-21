import 'package:flutter/material.dart';

import '../../../core/media/auth_image.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/initials.dart';

/// Photo de la personne connectée ; ses initiales à défaut ou si le fichier
/// ne se charge pas. [avatarPath] est le chemin relatif donné par `/me`.
class const UserAvatar({
  super.key,
  required final String name,
  final String? avatarPath,
  final double size = 56,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: p.primarySoft, shape: BoxShape.circle),
      child: Text(
        initialsOf(name),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: p.onPrimarySoft,
          fontWeight: FontWeight.w700,
          fontSize: size * .36,
        ),
      ),
    );
    final path = avatarPath;
    if (path == null) return ExcludeSemantics(child: initials);
    return SizedBox.square(
      dimension: size,
      child: AuthImage(
        path: path,
        semanticLabel: 'Photo de $name',
        width: size,
        height: size,
        borderRadius: BorderRadius.circular(size / 2),
        cacheWidth: (size * 3).round(),
        fallback: initials,
      ),
    );
  }
}
