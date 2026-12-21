import 'package:flutter/material.dart';

import '../../../../core/media/auth_image.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';

class const CoverThumbnail({
  super.key,
  required final String? path,
  required final String label,
  final IconData icon = Icons.apartment_rounded,
  final double? width = 56,
  final double height = 56,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final placeholder = ColoredBox(
      color: p.surfaceMuted,
      child: Center(child: Icon(icon, color: p.textSubtle)),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: AppRadius.field,
        child: SizedBox(
          width: width,
          height: height,
          child: switch (path) {
            final path? => AuthImage(
              path: path,
              semanticLabel: label,
              width: width,
              height: height,
              cacheWidth: 360,
              fallback: placeholder,
            ),
            null => placeholder,
          },
        ),
      ),
    );
  }
}
