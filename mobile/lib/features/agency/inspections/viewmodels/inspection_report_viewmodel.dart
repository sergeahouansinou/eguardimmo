import 'package:flutter/foundation.dart';

import '../../../../core/documents/pdf_renderer.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/inspection.dart';
import '../models/inspection_commands.dart';
import '../models/inspection_detail.dart';
import '../models/inspection_remark.dart';
import '../services/agency_inspections_service.dart';
import '../services/inspection_lookup_service.dart';
import '../services/inspection_report_builder.dart';

enum ReportTab(final String label) {
  document('Rapport'),
  remarks('Remarques'),
}

/// Rapport d'un état des lieux (planche 108) : aperçu du PDF, signataires,
/// envoi par e-mail et réponses aux remarques du locataire.
class InspectionReportViewModel(
  final AgencyInspectionsService _service,
  final InspectionLookupService _lookup,
  final InspectionReportBuilder _builder,
  final PdfRenderer _renderer,
  final String organization,
  final String id,
  final String agency, {
  final ReportTab initialTab = ReportTab.document,
  super.logger,
}) extends AsyncViewModel<InspectionReport>
    with IdempotentWrites<InspectionReport> {
  late ReportTab _tab = initialTab;

  ReportTab get tab => _tab;

  void selectTab(ReportTab value) {
    _tab = value;
    notifySafely();
  }

  @override
  Future<InspectionReport> fetch() async {
    final inspection = await _service.inspection(organization, id);
    final rows = await _service.rows(organization, leaseId: inspection.leaseId);
    final context = rows.where((row) => row.id == id).firstOrNull;
    final remarks = inspection.hasDocument
        ? await _service.remarks(organization, id)
        : const <InspectionRemark>[];
    final preview = !inspection.hasDocument;
    final bytes = preview
        ? await _builder.build(
            organization: organization,
            inspection: inspection,
            context: context,
            agency: agency,
            signatures: const [],
            preview: true,
          )
        : (await _service.document(organization, id)).bytes;
    return InspectionReport(
      inspection: inspection,
      context: context,
      pdf: bytes,
      preview: preview,
      pageCount: await _pageCount(bytes),
      remarks: remarks,
      leaseStart: inspection.kind == InspectionKind.entry
          ? await _lookup.leaseStart(organization, inspection.leaseId)
          : null,
    );
  }

  Future<int?> _pageCount(Uint8List bytes) async {
    try {
      final file = await _renderer.open(bytes);
      await _renderer.close(file);
      return file.pageCount;
    } on Exception catch (error) {
      logger.warning('Nombre de pages illisible', error: error);
      return null;
    }
  }

  Future<WriteResult> send(String email) => write(
    'send|$email',
    (_) => _service.send(organization, id, email.trim()),
  );

  Future<WriteResult> answer(
    String remarkId,
    RemarkAnswerCommand command,
  ) async {
    final result = await write(
      'answer|$remarkId|${command.answer.key}|${command.body}',
      (_) => _service.answerRemark(organization, remarkId, command),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
