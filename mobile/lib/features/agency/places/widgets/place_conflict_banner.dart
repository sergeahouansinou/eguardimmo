import 'package:flutter/material.dart';

import '../../ui/ag_form.dart';
import '../../ui/ag_style.dart';

class const PlaceConflictBanner({
  super.key,
  required final String message,
  required final VoidCallback onReload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      AgInfoBanner(
        text: message,
        ink: AgColors.error,
        background: AgColors.errorTint,
        border: AgColors.error,
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onReload,
          child: Text('Recharger la fiche', style: AgText.link),
        ),
      ),
    ],
  );
}
