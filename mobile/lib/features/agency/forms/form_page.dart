import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/sub_page_scaffold.dart';

/// Page de formulaire : champs défilants, erreur générale sous les champs,
/// action d'envoi dans le pied (toujours active : elle ramène aux erreurs).
class const FormPage({
  super.key,
  required final String title,
  required final String fallbackRoute,
  required final List<Widget> children,
  required final VoidCallback onSubmit,
  final String submitLabel = 'Enregistrer',
  final bool busy = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: title,
      fallbackRoute: fallbackRoute,
      footer: AppButton(
        label: submitLabel,
        expanded: true,
        loading: busy,
        onPressed: onSubmit,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            for (final child in children) ...[
              child,
              const SizedBox(height: AppSpacing.lg),
            ],
            if (error case final message?) InlineMessage(message: message),
          ],
        ),
      ),
    );
  }
}

class const FormGroupTitle(final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}
