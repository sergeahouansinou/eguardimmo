import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/reauth/reauth_guard.dart';
import '../../../../../core/services/api_client.dart';
import '../../../../../core/services/file_sharer.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../models/owner_funds_access.dart';
import '../models/support.dart';

/// Droits d'affichage : lecture seule tant que les droits ne sont pas lus.
OwnerFundsAccess ownerFundsAccessOf(
  BuildContext context, {
  bool listen = true,
}) {
  final model = listen
      ? context.watch<MoneyAccessViewModel>()
      : context.read<MoneyAccessViewModel>();
  final access = model.state.dataOrNull;
  return access == null
      ? OwnerFundsAccess.readOnly
      : OwnerFundsAccess.from(access);
}

ReauthRunner reauthRunnerOf(BuildContext context) =>
    (action) => ReauthGuard.runWrite(context, action);

String dayText(DateTime? day) => day == null ? '—' : Formatters.dateLong(day);

String last4Text(String? last4) =>
    last4 == null ? 'Aucun compte' : 'Compte •••• $last4';

String refusalText(String message, Map<String, List<String>> fieldErrors) {
  final details = {for (final errors in fieldErrors.values) ...errors};
  return details.isEmpty ? message : '$message ${details.join(' ')}';
}

/// Résultat d'une écriture : message de succès, ou erreur du serveur
/// affichée en haut de l'écran jusqu'à la prochaine tentative.
mixin OwnerFundsWrites<T extends StatefulWidget> on State<T> {
  String? writeError;

  Future<bool> report(
    Future<WriteResult> Function() action,
    String success,
  ) async {
    setState(() => writeError = null);
    final result = await action();
    if (!mounted) return false;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
        return true;
      case WriteRefused(:final message, :final fieldErrors):
        setState(() => writeError = refusalText(message, fieldErrors));
      case WriteIgnored():
        break;
    }
    return false;
  }

  Widget? get writeErrorBanner => writeError == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InlineMessage(message: writeError!),
        );
}

class const NamesNotice({super.key, required final String? notice})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => notice == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InlineMessage(message: notice!, tone: PillTone.warning),
        );
}

class const SecondaryReadNotice(
  final String? error,
  final String label, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: InlineMessage(
            message: '$label indisponible : $error',
            tone: PillTone.warning,
          ),
        );
}

class const ReadOnlyNotice({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    'Lecture seule : votre rôle ne permet pas cette action.',
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted),
  );
}

Future<void> shareDownloaded(
  BuildContext context,
  DownloadedFile file, {
  required String fileName,
  required String mimeType,
}) => context.read<FileSharer>().share(
  file.bytes,
  fileName: fileName,
  mimeType: mimeType,
);

/// Bouton d'action secondaire (texte), désactivé pendant un envoi.
class const TextAction({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final bool destructive = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppButton(
    label: label,
    style: destructive ? AppButtonStyle.dangerOutline : AppButtonStyle.ghost,
    onPressed: onPressed,
  );
}

PillTone toneOfCovered(bool covered) =>
    covered ? PillTone.success : PillTone.danger;
