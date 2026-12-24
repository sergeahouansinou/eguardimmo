import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';

/// Message d'erreur sous un champ.
class const RegError(final String message, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: context.palette.onDangerSoft),
    ),
  );
}
