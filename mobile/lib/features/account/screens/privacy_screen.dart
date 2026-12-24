import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/file_sharer.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/consents.dart';
import '../models/privacy_request.dart';
import '../services/account_service.dart';
import '../viewmodels/consent_viewmodel.dart';
import '../viewmodels/privacy_viewmodel.dart';
import '../widgets/account_scroll.dart';
import '../widgets/planche_session_gate.dart';
import '../widgets/privacy/privacy_request_row.dart';
import '../widgets/privacy/privacy_request_sheet.dart';
import '../widgets/proof/account_proof.dart';

/// Maquette 47 : « Confidentialité ».
class const PrivacyScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheSessionGate(
      title: 'Confidentialité',
      signedOutMessage: 'Connectez-vous pour gérer votre confidentialité.',
      builder: (context, _) => const _PrivacyView(),
    );
  }
}

class const _PrivacyView() extends StatelessWidget {
  static const _consents = [
    (
      ConsentKind.marketing,
      'Actualités et offres eGuardImmo',
      'Conseils et nouveautés par e-mail',
    ),
    (
      ConsentKind.audience,
      'Mesure d’audience anonyme',
      'Améliorer l’application sans vous identifier',
    ),
    (
      ConsentKind.personalized,
      'Annonces personnalisées',
      'Suggestions selon vos favoris et recherches',
    ),
  ];

  Future<void> _toggle(
    BuildContext context,
    ConsentKind kind,
    bool value,
  ) async {
    final viewModel = context.read<ConsentViewModel>();
    final outcome = await guardedWrite<bool>(context, () async {
      await viewModel.set(kind, value);
      return true;
    });
    if (!context.mounted) return;
    switch (outcome) {
      case GuardedDone():
        showPlancheToast(
          context,
          value ? 'Consentement enregistré' : 'Consentement retiré',
        );
      case GuardedRefused(:final message):
        showPlancheToast(context, message, warning: true);
      case GuardedCancelled():
        break;
    }
  }

  Future<PrivacySubmission> _send(
    BuildContext context,
    PrivacyViewModel viewModel,
    PrivacyKind kind,
    String password,
  ) async {
    final outcome = await AccountProof(context.read<AccountService>())
        .run<PrivacyRequest>(
          context,
          () => viewModel.create(kind),
          password: password,
        );
    switch (outcome) {
      case GuardedDone():
        return (sent: true, error: null);
      case GuardedCancelled():
        return (sent: false, error: null);
      case GuardedRefused(:final message, :final fieldErrors):
        return (
          sent: false,
          error: fieldErrors[AccountProof.passwordKey]?.firstOrNull ?? message,
        );
    }
  }

  Future<void> _openSheet(
    BuildContext context,
    PrivacyViewModel viewModel, {
    required bool limit,
  }) async {
    final sent = await showPrivacyRequestSheet(
      context,
      limit: limit,
      onSubmit: (kind, password) => _send(context, viewModel, kind, password),
    );
    if (sent && context.mounted) {
      showPlancheToast(context, 'Demande envoyée');
    }
  }

  Future<void> _download(
    BuildContext context,
    PrivacyViewModel viewModel,
    PrivacyRequest request,
  ) async {
    final sharer = context.read<FileSharer>();
    final outcome = await AccountProof(context.read<AccountService>())
        .run<DownloadedFile>(context, () => viewModel.export(request));
    if (!context.mounted) return;
    switch (outcome) {
      case GuardedDone<DownloadedFile>(:final value?):
        await sharer.share(
          value.bytes,
          fileName: 'export-donnees-personnelles.json',
          mimeType: 'application/json',
        );
        if (context.mounted) showPlancheToast(context, 'Archive téléchargée');
      case GuardedRefused(:final message):
        showPlancheToast(context, message, warning: true);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PrivacyViewModel>();
    final consents = context.watch<ConsentViewModel>();
    final values = consents.state.dataOrNull;
    return PlancheScaffold(
      title: 'Confidentialité',
      body: PlancheLoadBody<List<PrivacyRequest>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        emptyBuilder: (_) => const SizedBox.shrink(),
        builder: (context, requests) => AccountScroll(
          onRefresh: () async {
            await consents.load();
            await viewModel.load();
          },
          children: [
            const PlancheSectionHeader(title: 'Consentements'),
            PlancheList(
              children: [
                for (final (kind, title, subtitle) in _consents)
                  PlancheRow(
                    title: title,
                    subtitle: subtitle,
                    switchValue: values?.valueOf(kind) ?? false,
                    onSwitchChanged: values?.valueOf(kind) == null
                        ? null
                        : (value) => _toggle(context, kind, value),
                  ),
              ],
            ),
            const PlancheSectionHeader(title: 'Mes droits sur mes données'),
            PlancheList(
              children: [
                PlancheRow(
                  title: 'Exporter mes données',
                  subtitle: 'Archive de vos informations, sous 1 mois',
                  icon: PlancheIcons.arrowDownDoc,
                  onTap: () => _openSheet(context, viewModel, limit: false),
                ),
                PlancheRow(
                  title: 'Rectifier mes informations',
                  subtitle: 'Nom, téléphone, adresse',
                  icon: PlancheIcons.pencil,
                  onTap: () =>
                      Navigator.of(context)
                          .pushNamed<Object?>(RouteName.accountProfileEdit),
                ),
                PlancheRow(
                  title: 'Limiter ou refuser un traitement',
                  subtitle: 'Restriction, opposition',
                  icon: PlancheIcons.handRaised,
                  onTap: () => _openSheet(context, viewModel, limit: true),
                ),
                PlancheRow(
                  title: 'Supprimer mon compte',
                  subtitle: 'Suppression et effacement des données',
                  icon: PlancheIcons.trash,
                  danger: true,
                  onTap: () =>
                      Navigator.of(context)
                          .pushNamed<Object?>(RouteName.accountDeletion),
                ),
              ],
            ),
            if (requests.isNotEmpty) ...[
              const PlancheSectionHeader(title: 'Mes demandes'),
              PlancheList(
                children: [
                  for (final request in requests)
                    PrivacyRequestRow(
                      key: ValueKey(request.id),
                      request: request,
                      busy: viewModel.busy,
                      onDownload: () => _download(context, viewModel, request),
                    ),
                ],
              ),
            ],
            const PlancheNote(
              text: 'Nous répondons sous un mois, prolongeable de deux mois pour les demandes complexes. Trois demandes par jour au maximum.',
              icon: PlancheIcons.infoCircle,
            ),
          ],
        ),
      ),
    );
  }
}
