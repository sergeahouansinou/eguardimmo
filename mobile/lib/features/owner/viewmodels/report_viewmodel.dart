import 'dart:async';

import '../../../core/services/api_exception.dart';
import '../../../core/state/async_view_model.dart';
import '../models/report_detail.dart';
import '../services/owner_finance_service.dart';

class ReportViewModel(
  final OwnerFinanceService _service,
  final String id, {
  final bool canMarkRead = true,
  super.logger,
}) extends AsyncViewModel<ReportDetail> {
  @override
  Future<ReportDetail> fetch() async {
    final report = await _service.report(id);
    if (canMarkRead && report.summary.isNew) unawaited(_markRead());
    return report;
  }

  Future<void> _markRead() async {
    try {
      await _service.markReportRead(id);
    } on ApiException catch (error) {
      logger.warning('Marquage de lecture du relevé impossible', error: error);
    }
  }
}
