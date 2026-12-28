import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'app_button.dart';
import 'app_sheet.dart';
import 'inline_message.dart';

/// Contenu type d'une feuille de saisie : titre, champs, message d'erreur de
/// validation et bouton « Continuer » qui mène à la confirmation. Titre,
/// message et bouton restent en place, seuls les champs défilent.
class const FormSheet({
  super.key,
  required final String title,
  required final List<Widget> children,
  required final VoidCallback onSubmit,
  final String submitLabel = 'Continuer',
  final String? error,
}) extends StatelessWidget {
  static const double _minPinnedHeight = 220;

  @override
  Widget build(BuildContext context) {
    final viewport = SheetViewport.maybeHeightOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: viewport != null && viewport >= _minPinnedHeight
            ? viewport
            : double.infinity,
      ),
      child: PinnedSheetBody(
        header: [
          Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        footer: [
          if (error case final message?) ...[
            InlineMessage(message: message),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(label: submitLabel, expanded: true, onPressed: onSubmit),
        ],
        children: [
          for (final child in children) ...[
            child,
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

/// Ligne de pastilles de choix qui passe à la ligne : jamais de débordement à
/// 320 px.
class const ChoiceWrap({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: children,
  );
}
