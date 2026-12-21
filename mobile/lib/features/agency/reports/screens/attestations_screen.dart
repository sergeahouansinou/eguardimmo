import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/refresh_failure_banner.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/attestation.dart';
import '../models/reports_access.dart';
import '../services/attestations_service.dart';
import '../viewmodels/attestations_viewmodel.dart';
import '../viewmodels/reports_access_viewmodel.dart';
import '../widgets/attestation_form.dart';
import '../widgets/attestation_rows.dart';
import '../widgets/lease_picker_sheet.dart';

class const AttestationsScreen({super.key, required final String organization})
    extends StatefulWidget {
  @override
  State<AttestationsScreen> createState() => _AttestationsScreenState();
}

class _AttestationsScreenState()
    extends State<AttestationsScreen>
    with WriteReporting<AttestationsScreen> {
  Future<void> _chooseLease(AttestationsViewModel viewModel) async {
    final lease = await showLeaseSheet(
      context,
      service: context.read<AttestationsService>(),
      organization: widget.organization,
    );
    if (lease != null) await viewModel.selectLease(lease);
  }

  Future<void> _openPdf(Attestation attestation) => showDocumentViewer(
    context,
    title: attestation.number,
    fileName: '${attestation.number}.pdf',
    load: () => context.read<AttestationsService>().pdf(
      widget.organization,
      attestation.id,
    ),
  );

  Future<void> _share(Attestation attestation) async {
    final service = context.read<AttestationsService>();
    final sharer = context.read<FileSharer>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await service.pdf(widget.organization, attestation.id);
      await sharer.share(
        file.bytes,
        fileName: file.fileName ?? '${attestation.number}.pdf',
        mimeType: 'application/pdf',
      );
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(ApiErrorText.of(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AttestationsViewModel>();
    final access = context.watch<ReportsAccessViewModel>();
    final granted = access.state.dataOrNull;
    final today = context.read<AppClock>().now();
    return SubPageScaffold(
      title: 'Attestations',
      fallbackRoute: RouteName.agencyReportsHome,
      body: RefreshIndicator(
        onRefresh: () => Future.wait([viewModel.load(), access.load()]),
        child: AsyncBody<List<Attestation>>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, attestations) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  _AccessNotice(access: access),
                  if (writeError case final message?)
                    InlineMessage(message: message),
                  AttestationForm(
                    viewModel: viewModel,
                    today: DateTime(today.year, today.month, today.day),
                    canIssue: granted?.canIssueAttestations ?? false,
                    onChooseLease: () => _chooseLease(viewModel),
                    onSubmit: () =>
                        report(viewModel.issue, 'Attestation générée.'),
                  ),
                  if (viewModel.issued case final issued?)
                    IssuedAttestationCard(
                      attestation: issued,
                      onOpen: _openPdf,
                      onShare: _share,
                    ),
                  SectionLabelled(
                    title: viewModel.lease == null
                        ? 'Attestations émises'
                        : 'Attestations de ce bail',
                    child: AttestationHistory(
                      attestations: attestations,
                      onOpen: _openPdf,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const SectionLabelled({
  super.key,
  required final String title,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(title: title),
      child,
    ],
  );
}

class const _AccessNotice({required final ReportsAccessViewModel access})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = access.state;
    final ReportsAccess? data = state.dataOrNull;
    return switch ((data, state)) {
      (ReportsAccess(canIssueAttestations: false), _) => const InlineMessage(
        message: 'Lecture seule : l’émission d’attestations est réservée aux rôles propriétaire, administrateur et gestionnaire.',
        tone: PillTone.info,
      ),
      (null, Failed<ReportsAccess>(:final message)) => RefreshFailureBanner(
        message: 'Droits indisponibles : $message',
        onRetry: access.load,
        padding: EdgeInsets.zero,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
