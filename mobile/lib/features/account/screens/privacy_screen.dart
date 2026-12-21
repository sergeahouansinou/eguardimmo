import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/session_gate.dart';
import '../models/privacy_request.dart';
import '../services/account_service.dart';
import '../viewmodels/privacy_viewmodel.dart';
import '../widgets/privacy_kind_sheet.dart';
import '../widgets/privacy_request_sheet.dart';

class const PrivacyScreen({super.key}) extends StatefulWidget {
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState() extends State<PrivacyScreen> {
  String? _failure;

  void _announce(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _create(PrivacyViewModel viewModel) async {
    final kind = await showAppSheet<PrivacyKind>(
      context,
      builder: (_) => const PrivacyKindSheet(),
    );
    if (kind == null || !mounted) return;
    setState(() => _failure = null);
    final outcome = await guardedWrite<PrivacyRequest>(
      context,
      () => viewModel.create(kind),
      reauth: kind.needsProof,
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        _announce('Demande enregistrée.');
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      case GuardedCancelled():
        break;
    }
  }

  Future<void> _open(PrivacyViewModel viewModel, PrivacyRequest request) async {
    final download = await showAppSheet<bool>(
      context,
      builder: (_) => PrivacyRequestSheet(request: request),
    );
    if (download != true || !mounted) return;
    setState(() => _failure = null);
    final sharer = context.read<FileSharer>();
    final outcome = await guardedWrite<DownloadedFile>(
      context,
      () => viewModel.export(request),
      reauth: true,
    );
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone<DownloadedFile>(:final value?):
        await sharer.share(
          value.bytes,
          fileName: 'export-donnees-personnelles.json',
          mimeType: 'application/json',
        );
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      default:
        break;
    }
  }

  Future<void> _deleteAccount() async {
    final session = context.read<SessionViewModel>();
    final service = context.read<AccountService>();
    final confirmed = await confirmAction(
      context,
      title: 'Supprimer mon compte ?',
      message: 'Votre accès est fermé immédiatement et ne peut pas être rétabli. Les pièces que la loi impose de conserver (factures, quittances) restent archivées.',
      confirmLabel: 'Supprimer mon compte',
      keepLabel: 'Annuler',
    );
    if (!confirmed || !mounted) return;
    setState(() => _failure = null);
    final outcome = await guardedWrite<bool>(context, () async {
      await service.deleteAccount();
      return true;
    }, reauth: true);
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        await session.signOut();
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      case GuardedCancelled():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PrivacyViewModel>();
    final now = context.read<AppClock>().now();
    return SubPageScaffold(
      title: 'Données personnelles',
      fallbackRoute: RouteName.account,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour gérer vos données.',
        builder: (context, _) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: AsyncBody<List<PrivacyRequest>>(
            skeleton: SkeletonKind.list,
            state: viewModel.state,
            onRetry: viewModel.load,
            builder: (context, requests) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                Text(
                  'Exercez vos droits sur vos données : accès, copie, rectification, opposition, effacement. Nous répondons sous un mois.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_failure case final message?) ...[
                  InlineMessage(message: message),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppButton(
                  label: 'Nouvelle demande',
                  expanded: true,
                  loading: viewModel.busy,
                  onPressed: () => _create(viewModel),
                ),
                const SizedBox(height: AppSpacing.section),
                SectionLabel(title: 'Mes demandes (${requests.length})'),
                if (requests.isEmpty)
                  Text(
                    'Aucune demande pour le moment.',
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: context.palette.textMuted),
                  )
                else
                  for (var i = 0; i < requests.length; i++)
                    RuledItem(
                      position: RuledPosition.of(i, requests.length),
                      child: RegisterRow(
                        title: requests[i].label,
                        subtitle:
                            'Reçue le ${Formatters.dateLong(requests[i].receivedAt)}',
                        status: StatusPill(
                          label: requests[i].status.label,
                          tone: _tone(requests[i].status),
                        ),
                        note: requests[i].status == PrivacyStatus.completed
                            ? null
                            : 'Réponse avant le ${Formatters.shortDateTime(requests[i].deadline, now: now)}',
                        onTap: () => _open(viewModel, requests[i]),
                      ),
                    ),
                const SizedBox(height: AppSpacing.section),
                const SectionLabel(title: 'Supprimer mon compte'),
                Text(
                  'La suppression ferme votre accès à eGuardImmo sur tous vos appareils.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: context.palette.textMuted),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Supprimer mon compte',
                  style: AppButtonStyle.dangerOutline,
                  expanded: true,
                  onPressed: _deleteAccount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static PillTone _tone(PrivacyStatus status) => switch (status) {
    PrivacyStatus.received => PillTone.info,
    PrivacyStatus.inProgress => PillTone.warning,
    PrivacyStatus.completed => PillTone.success,
    PrivacyStatus.refused => PillTone.danger,
  };
}
