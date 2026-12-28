import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../kit/kit_buttons.dart';
import '../../kit/kit_dock.dart';
import '../../kit/kit_frame.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';
import '../models/lease_attestation.dart';
import '../models/lease_attestation_tabs.dart';
import '../models/lease_end_dates.dart';
import '../viewmodels/lease_attestation_viewmodel.dart';
import '../widgets/attestation/attestation_issue_sheet.dart';
import '../widgets/attestation/attestation_pdf_card.dart';
import '../widgets/attestation/attestation_select.dart';
import '../widgets/attestation/attestation_states.dart';

/// Attestations d'un bail : un onglet par type, l'aperçu du PDF émis, ou
/// l'état « indisponible » avec sa raison.
class const LeaseAttestationScreen({super.key}) extends StatelessWidget {
  static const lock = IconData(0xf4c8, fontFamily: 'AuthIcons');
  static const share = IconData(0xf4ca, fontFamily: 'AuthIcons');
  static const send = IconData(0xf733, fontFamily: 'AuthIcons');

  Future<void> _share(
    BuildContext context,
    LeaseAttestation attestation,
    Uint8List bytes,
  ) async {
    final sharer = context.read<FileSharer>();
    try {
      await sharer.share(
        bytes,
        fileName: attestation.fileName,
        mimeType: 'application/pdf',
      );
    } on Exception {
      if (context.mounted) {
        showKitToast(
          context,
          'Impossible de partager l’attestation.',
          warning: true,
        );
      }
    }
  }

  Future<void> _issue(
    BuildContext context,
    LeaseAttestationViewModel viewModel,
  ) async {
    final base = viewModel.state.dataOrNull;
    if (base == null) return;
    final today = LeaseEndDates.day(context.read<AppClock>().now());
    String? message;
    if (viewModel.tab == AttestationTab.rent) {
      message = await showKitSheet<String>(
        context,
        builder: (_) => AttestationIssueSheet(
          viewModel: viewModel,
          leaseStart: base.lease.summary.startsOn,
          today: today,
        ),
      );
    } else {
      final confirmed = await showKitConfirm(
        context,
        title: 'Émettre l’attestation de résidence ?',
        message: 'Un document numéroté et inaltérable sera créé pour ce bail.',
        confirmLabel: 'Émettre',
      );
      if (!confirmed || !context.mounted) return;
      final result = await viewModel.issue();
      if (!context.mounted) return;
      switch (result) {
        case WriteDone():
          message = AttestationIssueSheet.message;
        case WriteRefused(:final message):
          showKitToast(context, message, warning: true);
        case WriteIgnored():
          break;
      }
    }
    if (message != null && context.mounted) showKitToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseAttestationViewModel>();
    final doc = viewModel.doc;
    final ready = doc is DocReady ? doc : null;
    return KitScreen(
      title: 'Attestation',
      actions: [
        KitIconButton(
          icon: share,
          tooltip: 'Envoyer l’attestation',
          size: 17,
          onPressed: ready == null
              ? null
              : () => _share(context, ready.attestation, ready.bytes),
        ),
      ],
      dock: ready == null
          ? null
          : KitDock(
              primaryLabel: 'Télécharger le PDF',
              primaryIcon: KitIcons.download,
              onPrimary: () => _share(context, ready.attestation, ready.bytes),
              left: KitDockAction(
                label: 'Envoyer',
                icon: send,
                onPressed: () =>
                    _share(context, ready.attestation, ready.bytes),
              ),
            ),
      body: AsyncBody<AttestationBase>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, base) => Column(
          children: [
            AttestationSelect(
              selected: viewModel.tab,
              available: (tab) =>
                  tab.unavailable(base.lease, base.balance?.balance) == null,
              onSelected: viewModel.select,
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.only(
                  bottom: KitScreenScope.bottomReserveOf(context),
                ),
                children: [
                  switch (doc) {
                    DocLoading() => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 64),
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    DocUnavailable(:final message) => AttestationNotice(
                      icon: lock,
                      title: 'Attestation indisponible',
                      message: message,
                    ),
                    DocMissing() => AttestationNotice(
                      icon: lock,
                      title: 'Aucune attestation émise',
                      message:
                          'Aucune attestation « ${viewModel.tab.label} » n’a '
                          'encore été émise pour ce bail.',
                      actionLabel: 'Émettre l’attestation',
                      busy: viewModel.busy,
                      onAction: () => _issue(context, viewModel),
                    ),
                    DocFailed(:final message) => AttestationNotice(
                      icon: lock,
                      title: 'Attestation illisible',
                      message: message,
                      actionLabel: 'Réessayer',
                      onAction: viewModel.reloadDoc,
                    ),
                    DocReady(:final attestation, :final bytes) =>
                      AttestationPdfCard(
                        attestation: attestation,
                        bytes: bytes,
                      ),
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
