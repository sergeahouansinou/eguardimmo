import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/media/media_paths.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_list_view.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/supplier_certificate.dart';
import '../services/document_file_picker.dart';
import '../services/supplier_documents_service.dart';
import '../viewmodels/supplier_documents_viewmodel.dart';
import 'certificate_form_sheet.dart';

enum _Action() {
  open,
  renew,
}

PillTone _tone(CertificateState state) => switch (state) {
  CertificateState.valid => PillTone.success,
  CertificateState.toRenew => PillTone.warning,
  CertificateState.expired => PillTone.danger,
};

class const SupplierDocumentsTab({
  super.key,
  required final String organization,
  required final String partyId,
  required final bool canWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => SupplierDocumentsViewModel(
      c.read<SupplierDocumentsService>(),
      organization,
      partyId,
    )..load(),
    child: _DocumentsList(organization: organization, canWrite: canWrite),
  );
}

class const _DocumentsList({
  required final String organization,
  required final bool canWrite,
}) extends StatelessWidget {
  Future<void> _add(
    BuildContext context,
    SupplierDocumentsViewModel viewModel, {
    SupplierCertificate? renewing,
  }) async {
    final saved = await showAppSheet<bool>(
      context,
      builder: (_) => CertificateFormSheet(
        viewModel: viewModel,
        picker: context.read<DocumentFilePicker>(),
        renewing: renewing,
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            renewing == null ? 'Document ajouté.' : 'Pièce renouvelée.',
          ),
        ),
      );
    }
  }

  void _open(BuildContext context, SupplierCertificate certificate) {
    final fileId = certificate.storedFileId;
    if (fileId == null) return;
    final media = context.read<MediaRepository>();
    showDocumentViewer(
      context,
      title: certificate.typeLabel,
      fileName: certificate.reference ?? certificate.typeLabel,
      load: () => media.document(MediaPaths.orgDocument(organization, fileId)),
    );
  }

  Future<void> _choose(
    BuildContext context,
    SupplierDocumentsViewModel viewModel,
    SupplierCertificate certificate,
  ) async {
    final action = await showAppSheet<_Action>(
      context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            certificate.typeLabel,
            style: Theme.of(sheetContext).textTheme.titleLarge,
          ),
          if (certificate.storedFileId != null)
            AppButton(
              label: 'Ouvrir le document',
              expanded: true,
              onPressed: () => Navigator.of(sheetContext).pop(_Action.open),
            )
          else
            Text(
              'Aucun fichier n’est joint à cette pièce.',
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
          if (canWrite)
            AppButton(
              label: 'Renouveler cette pièce',
              style: AppButtonStyle.outline,
              expanded: true,
              onPressed: () => Navigator.of(sheetContext).pop(_Action.renew),
            ),
          AppButton(
            label: 'Fermer',
            style: AppButtonStyle.ghost,
            expanded: true,
            onPressed: () => Navigator.of(sheetContext).pop(),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case _Action.open:
        _open(context, certificate);
      case _Action.renew:
        await _add(context, viewModel, renewing: certificate);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SupplierDocumentsViewModel>();
    final loaded = viewModel.state.dataOrNull != null;
    final list = AsyncListView<SupplierCertificate>(
      state: viewModel.state.map((data) => data.certificates),
      onRefresh: viewModel.load,
      emptyMessage: canWrite
          ? 'Aucun document pour ce prestataire. Ajoutez son attestation d’assurance.'
          : 'Aucun document pour ce prestataire.',
      itemBuilder: (context, certificate) => RegisterRow(
        title: certificate.typeLabel,
        subtitle: [
          ?certificate.reference,
          'Émise le ${Formatters.dateLong(certificate.issuedOn)}',
          certificate.validity,
        ].join(' · '),
        status: StatusPill(
          label: certificate.state.label,
          tone: _tone(certificate.state),
        ),
        note: certificate.storedFileId == null
            ? 'Sans fichier'
            : 'Fichier joint',
        onTap: () => _choose(context, viewModel, certificate),
      ),
    );
    if (!canWrite || !loaded) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.sm,
            AppSpacing.screenGutter,
            0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Ajouter un document',
              style: AppButtonStyle.ghost,
              onPressed: () => _add(context, viewModel),
            ),
          ),
        ),
        Expanded(child: list),
      ],
    );
  }
}
