import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/inline_message.dart';

class const ConflictNotice({
  super.key,
  required final String message,
  required final VoidCallback onReload,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InlineMessage(message: message),
      const SizedBox(height: AppSpacing.sm),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: onReload,
          child: const Text('Recharger la fiche'),
        ),
      ),
    ],
  );
}
