import '../../../../core/state/async_view_model.dart';
import '../models/mandant.dart';
import '../models/mandant_statement.dart';
import '../models/termination_preview.dart';
import '../services/mandates_reporting_service.dart';

class MandantsViewModel(
  final MandatesReportingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<MandantRow>> {
  @override
  Future<List<MandantRow>> fetch() => _service.mandants(organization);
}

class MandantViewModel(
  final MandatesReportingService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<MandantOverview> {
  @override
  Future<MandantOverview> fetch() => _service.mandantOverview(organization, id);
}

class MandantStatementViewModel(
  final MandatesReportingService _service,
  final String organization,
  final String mandantId, {
  required final DateTime from,
  required final DateTime to,
  super.logger,
}) extends AsyncViewModel<MandantStatement> {
  @override
  Future<MandantStatement> fetch() =>
      _service.statement(organization, mandantId, from: from, to: to);
}

class TerminationPreviewViewModel(
  final MandatesReportingService _service,
  final String organization,
  final String mandateId, {
  required final DateTime noticeGivenOn,
  required final DateTime effectiveOn,
  super.logger,
}) extends AsyncViewModel<TerminationPreview> {
  @override
  Future<TerminationPreview> fetch() => _service.terminationPreview(
    organization,
    mandateId,
    noticeGivenOn: noticeGivenOn,
    effectiveOn: effectiveOn,
  );
}
