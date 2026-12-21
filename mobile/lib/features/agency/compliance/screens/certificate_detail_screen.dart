import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/media/media_paths.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../models/certificate.dart';
import '../models/certificate_subject.dart';
import '../models/compliance_scope.dart';
import '../services/subject_lookup_service.dart';
import '../viewmodels/compliance_viewmodels.dart';
import '../widgets/certificate_facts.dart';
import '../widgets/certificate_history.dart';

class const CertificateDetailScreen({super.key}) extends StatefulWidget {
  @override
  State<CertificateDetailScreen> createState() =>
      _CertificateDetailScreenState();
}

class _CertificateDetailScreenState() extends State<CertificateDetailScreen> {
  int _tab = 0;
  bool _opening = false;

  void _snack(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _renew(Certificate certificate) async {
    final viewModel = context.read<CertificateDetailViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyCertificateNew,
      arguments: ResourceArgs(certificate.id),
    );
    if (mounted) await viewModel.load();
  }

  Future<void> _openVersion(Certificate version) =>
      Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyCertificate,
        arguments: ResourceArgs(version.id),
      );

  void _openFile(Certificate certificate) {
    final fileId = certificate.storedFileId;
    if (fileId == null) return;
    final media = context.read<MediaRepository>();
    final organization = context.read<ComplianceScope>().organization;
    showDocumentViewer(
      context,
      title: certificate.type.label,
      load: () => media.document(MediaPaths.orgDocument(organization, fileId)),
      fileName: certificate.type.label,
    );
  }

  bool _canOpenSubject(CertificateSubject subject) => const {
    SubjectKind.lease,
    SubjectKind.unit,
    SubjectKind.mandate,
  }.contains(subject.kind);

  Future<void> _openSubject(CertificateSubject subject) async {
    if (_opening) return;
    final lookup = context.read<SubjectLookupService>();
    final organization = context.read<ComplianceScope>().organization;
    setState(() => _opening = true);
    try {
      final (route, arguments) = switch (subject.kind) {
        SubjectKind.lease => (
          RouteName.agencyLease,
          ItemArgs(await lookup.lease(organization, subject.id)),
        ),
        SubjectKind.unit => (
          RouteName.agencyProperty,
          ItemArgs(await lookup.propertyOfUnit(organization, subject.id)),
        ),
        _ => (RouteName.agencyMandate, ResourceArgs(subject.id)),
      };
      if (!mounted) return;
      await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    } on ApiException catch (error) {
      if (mounted) _snack(ApiErrorText.of(error));
    } on Exception {
      if (mounted) _snack(AsyncViewModel.genericFailure);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CertificateDetailViewModel>();
    final access = context.watch<ComplianceAccessViewModel>();
    final canWrite = access.state.dataOrNull?.write ?? false;
    final detail = viewModel.state.dataOrNull;
    final current = detail?.certificate;
    return SubPageScaffold(
      title: current?.type.label ?? 'Pièce',
      fallbackRoute: RouteName.agencyCompliance,
      bottom: detail == null
          ? null
          : UnderlineTabs(
              labels: ['Fiche', 'Historique (${detail.history.length})'],
              selectedIndex: _tab,
              onChanged: (index) => setState(() => _tab = index),
            ),
      footer: current != null && canWrite && current.isCurrent
          ? AppButton(
              label: 'Renouveler cette pièce',
              expanded: true,
              onPressed: () => _renew(current),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<CertificateDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, data) {
            final certificate = data.certificate;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              children: [
                if (_tab == 0) ...[
                  _Header(certificate: certificate),
                  if (!certificate.isCurrent) ...[
                    const InlineMessage(
                      message: 'Cette pièce a été remplacée par une version plus récente.',
                      tone: PillTone.info,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _openLatest(data),
                        child: const Text('Voir la version à jour'),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  CertificateFacts(
                    certificate: certificate,
                    onOpenSubject:
                        _canOpenSubject(certificate.subject) && !_opening
                        ? () => _openSubject(certificate.subject)
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  const SectionLabel(title: 'Justificatif'),
                  if (certificate.storedFileId != null)
                    NavTile(
                      icon: Icons.description_outlined,
                      title: 'Consulter le justificatif',
                      subtitle: 'Ouvre le document joint à cette pièce',
                      onTap: () => _openFile(certificate),
                    )
                  else
                    Text(
                      'Aucun justificatif n’est joint à cette pièce.',
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: context.palette.textMuted),
                    ),
                ] else
                  CertificateHistory(
                    history: data.history,
                    currentId: certificate.id,
                    onOpen: _openVersion,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _openLatest(CertificateDetail data) {
    final latest = data.history.firstOrNull;
    if (latest != null && latest.id != data.certificate.id) {
      _openVersion(latest);
    }
  }
}

class const _Header({required final Certificate certificate})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Text(certificate.type.label, style: theme.textTheme.titleLarge),
        StatusPill(
          label: certificate.state.label,
          tone: certificate.state.tone,
        ),
      ],
    );
  }
}
