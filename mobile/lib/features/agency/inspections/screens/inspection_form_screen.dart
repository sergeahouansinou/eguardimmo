import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/upload_zone.dart';
import '../../models/portfolio.dart';
import '../capture/capture_models.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../services/inspection_pdf_picker.dart';
import '../viewmodels/inspection_capture_viewmodel.dart';
import '../viewmodels/inspection_composer_viewmodel.dart';
import '../widgets/inspection_meta_controller.dart';
import '../widgets/inspection_meta_fields.dart';
import '../widgets/lease_picker_sheet.dart';
import 'inspection_capture_screen.dart';

/// Enregistrement d'un état des lieux d'entrée ou de sortie rattaché à un
/// bail. Le PDF vient de la saisie sur l'appareil ou d'un fichier existant ;
/// l'état reste un brouillon invisible du locataire jusqu'à sa publication.
class const InspectionFormScreen({
  super.key,
  final String? leaseId,
  final InspectionPdfPicker? pdfPicker,
}) extends StatefulWidget {
  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState() extends State<InspectionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final InspectionPdfPicker _pdfPicker =
      widget.pdfPicker ?? InspectionPdfPicker();
  late final _meta = InspectionMetaController(
    initialKind: InspectionKind.entry,
    initialDate: _today(),
  );
  InspectionCaptureViewModel? _capture;
  AgencyLease? _lease;
  bool _leasePreselected = false;
  InspectionPdf? _pdf;
  String? _capturedWith;
  String? _error;
  Map<String, List<String>> _fieldErrors = const {};
  String? _pickError;

  DateTime _today() {
    final now = context.read<AppClock>().now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _meta.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _capture?.dispose();
    _meta.dispose();
    super.dispose();
  }

  String _signature() =>
      '${_meta.kind.key}|${Formatters.isoDate(_meta.date)}|${_meta.performer.key}|${_lease?.id}';

  bool get _stale => _capturedWith != null && _capturedWith != _signature();

  void _preselect(List<AgencyLease> leases) {
    if (_leasePreselected || widget.leaseId == null) return;
    _leasePreselected = true;
    _lease = leases.where((l) => l.id == widget.leaseId).firstOrNull;
  }

  Future<void> _chooseLease(List<AgencyLease> leases) async {
    final chosen = await showAppSheet<AgencyLease>(
      context,
      builder: (_) => LeasePickerSheet(leases: leases),
    );
    if (chosen != null) {
      setState(() {
        _lease = chosen;
        _capture?.dispose();
        _capture = null;
      });
    }
  }

  CaptureHeader _header(AgencyLease lease) => CaptureHeader(
    kind: _meta.kind,
    performedOn: _meta.date,
    performer: _meta.performer,
    leaseLabel: lease.reference,
    unitLabel: lease.unitLabel,
    tenants: lease.tenantNames.join(', '),
  );

  Future<void> _openCapture() async {
    final lease = _lease;
    if (lease == null) {
      setState(() => _error = 'Choisissez d’abord le bail concerné.');
      return;
    }
    final capture = _capture ??= InspectionCaptureViewModel([
      for (final draft in _meta.signatories)
        CaptureSignature(
          name: draft.name.text.trim(),
          capacity: draft.capacity.text.trim(),
        ),
      if (_meta.signatories.isEmpty) ...[
        for (final tenant in lease.tenantNames)
          CaptureSignature(name: tenant, capacity: 'Locataire'),
        const CaptureSignature(name: '', capacity: 'Représentant de l’agence'),
      ],
    ]);
    final result = await Navigator.of(context).push<CaptureResult>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: capture,
          child: InspectionCaptureScreen(header: _header(lease)),
        ),
      ),
    );
    if (result == null || !mounted) return;
    _meta.replaceSignatories(result.signatories);
    setState(() {
      _pdf = InspectionPdf(bytes: result.pdf, name: result.fileName);
      _capturedWith = _signature();
      _pickError = null;
      _error = null;
    });
  }

  Future<void> _pickPdf() async {
    try {
      final picked = await _pdfPicker.pickPdf();
      if (picked == null || !mounted) return;
      setState(() {
        _pdf = picked;
        _capturedWith = null;
        _pickError = null;
        _error = null;
      });
    } on FileRejectedException catch (failure) {
      if (mounted) setState(() => _pickError = failure.message);
    } on Exception {
      if (mounted) {
        setState(
          () => _pickError = 'Le fichier n’a pas pu être lu. Réessayez.',
        );
      }
    }
  }

  Future<void> _submit(InspectionComposerViewModel viewModel) async {
    final lease = _lease;
    final pdf = _pdf;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (lease == null) {
      setState(() => _error = 'Choisissez le bail concerné.');
      return;
    }
    if (pdf == null) {
      setState(() => _error = 'Ajoutez le PDF de l’état des lieux.');
      return;
    }
    if (_stale) {
      setState(
        () => _error = 'Le type, la date, l’auteur ou le bail ont changé depuis la rédaction du PDF : rouvrez la saisie pour le régénérer.',
      );
      return;
    }
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    final result = await viewModel.record(lease.id, _meta.toMeta(), pdf);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('État des lieux enregistré en brouillon.'),
          ),
        );
        final created = viewModel.created;
        if (created == null) {
          Navigator.of(context).pop();
        } else {
          await Navigator.pushReplacementNamed<Object?, Object?>(
            context,
            RouteName.agencyInspection,
            arguments: ResourceArgs(created.id),
          );
        }
      case WriteRefused(:final message, :final fieldErrors):
        setState(() {
          _error = message;
          _fieldErrors = fieldErrors;
        });
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<InspectionComposerViewModel>();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final leases = viewModel.state.dataOrNull;
    if (leases != null) _preselect(leases);
    return SubPageScaffold(
      title: 'Nouvel état des lieux',
      fallbackRoute: RouteName.agencyInspections,
      footer: AppButton(
        label: 'Enregistrer en brouillon',
        expanded: true,
        loading: viewModel.busy,
        onPressed: viewModel.busy || leases == null
            ? null
            : () => _submit(viewModel),
      ),
      body: AsyncBody<List<AgencyLease>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, leases) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              if (_error case final message?) ...[
                InlineMessage(message: message),
                for (final entry in _fieldErrors.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      '${_fieldLabel(entry.key)} : ${entry.value.join(' ')}',
                      style: muted,
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text('Bail', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: _lease == null
                    ? 'Choisir un bail'
                    : LeasePickerSheet.label(_lease!),
                style: AppButtonStyle.outline,
                expanded: true,
                onPressed: () => _chooseLease(leases),
              ),
              if (_lease?.unitLabel case final unit?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text(unit, style: muted),
                ),
              const SizedBox(height: AppSpacing.lg),
              InspectionMetaFields(controller: _meta),
              const SizedBox(height: AppSpacing.xl),
              Text('Document PDF', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              _PdfSection(
                pdf: _pdf,
                stale: _stale,
                error: _pickError,
                onCapture: _openCapture,
                onPick: _pickPdf,
                onRemove: () => setState(() {
                  _pdf = null;
                  _capturedWith = null;
                }),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'L’état des lieux reste un brouillon : le locataire ne le voit qu’après sa publication.',
                style: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _fieldLabel(String key) => switch (key) {
    'file' => 'Fichier',
    'kind' => 'Type',
    'performed_on' => 'Date',
    'performed_by' => 'Réalisé par',
    'exit_matches_entry' => 'Conformité',
    'client_id' => 'Identifiant',
    _ when key.startsWith('signatories') => 'Signataires',
    _ => key,
  };
}

class const _PdfSection({
  required final InspectionPdf? pdf,
  required final bool stale,
  required final String? error,
  required final VoidCallback onCapture,
  required final VoidCallback onPick,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final attached = pdf;
    if (attached == null) {
      return UploadZone(
        title: 'Aucun document',
        hint: 'PDF de 10 Mo au plus, rédigé sur l’appareil ou déjà réalisé.',
        icon: Icons.picture_as_pdf_outlined,
        error: error,
        actions: [
          UploadAction(
            label: 'Saisir sur l’appareil',
            icon: Icons.edit_note_rounded,
            onPressed: onCapture,
          ),
          UploadAction(
            label: 'Choisir un PDF',
            icon: Icons.upload_file_rounded,
            onPressed: onPick,
          ),
        ],
      );
    }
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(attached.name, style: theme.textTheme.titleSmall),
          Text(
            Formatters.fileSize(attached.bytes.length),
            style: theme.textTheme.bodySmall,
          ),
          if (stale) ...[
            const SizedBox(height: AppSpacing.sm),
            const InlineMessage(
              message: 'Les informations ont changé depuis la rédaction : régénérez le PDF.',
              tone: PillTone.warning,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton(
                label: 'Saisie sur l’appareil',
                style: AppButtonStyle.outline,
                onPressed: onCapture,
              ),
              AppButton(
                label: 'Autre PDF',
                style: AppButtonStyle.outline,
                onPressed: onPick,
              ),
              TextButton(onPressed: onRemove, child: const Text('Retirer')),
            ],
          ),
        ],
      ),
    );
  }
}
