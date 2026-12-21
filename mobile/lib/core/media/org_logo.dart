import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../utils/initials.dart';
import 'auth_image.dart';
import 'media_paths.dart';

/// Logo d'une organisation (agence), ou ses initiales quand elle n'en a pas
/// ou que le logo ne se charge pas. [logoVersion] vient de `/me/profiles`
/// (`meta.logo`) : null = pas de logo, aucune requête.
class const OrgLogo({
  super.key,
  required final String name,
  final String? organization,
  final String? logoVersion,
  final double size = 28,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.primarySoft,
        borderRadius: BorderRadius.circular(size * .25),
      ),
      child: Text(
        initialsOf(name),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: p.onPrimarySoft,
          fontWeight: FontWeight.w700,
          fontSize: size * .4,
        ),
      ),
    );
    final org = organization;
    if (org == null || logoVersion == null) {
      return ExcludeSemantics(child: initials);
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(size * .25),
        border: Border.all(color: p.border),
      ),
      child: AuthImage(
        path: MediaPaths.orgLogo(org, version: logoVersion),
        semanticLabel: 'Logo de $name',
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: (size * 3).round(),
        borderRadius: BorderRadius.circular(size * .25 - 1),
        fallback: initials,
      ),
    );
  }
}
