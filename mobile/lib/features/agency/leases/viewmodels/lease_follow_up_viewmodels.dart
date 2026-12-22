import 'dart:typed_data';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../suppliers/viewmodels/parallel_reads.dart';
import '../models/lease_enums.dart';
import '../models/lease_follow_up.dart';
import '../services/lease_follow_up_service.dart';
import 'lease_writes.dart';

class LeaseDocumentsViewModel(
  final LeaseFollowUpService _service,
  final String organization,
  final String leaseId, {
  super.logger,
}) extends AsyncViewModel<List<LeaseDocument>>
    with LeaseWrites<List<LeaseDocument>> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<List<LeaseDocument>> fetch() async {
    final all = await _service.documents(organization, leaseId);
    return [
      for (final document in all)
        if (document.isActive) document,
    ];
  }

  Future<WriteResult> revoke(LeaseDocument document) async {
    final result = await guarded(
      () => _service.revokeDocument(organization, leaseId, document.id),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> share({
    required DocumentKind kind,
    required Uint8List file,
    String? partyId,
  }) async {
    final result = await guarded(() async {
      final fileId = await _service.uploadFile(organization, leaseId, file);
      await _service.shareDocument(
        organization,
        leaseId,
        storedFileId: fileId,
        kind: kind,
        partyId: partyId,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}

class LeaseFollowUpViewModel(
  final LeaseFollowUpService _service,
  final String organization,
  final String leaseId, {
  super.logger,
}) extends AsyncViewModel<LeaseFollowUp> with LeaseWrites<LeaseFollowUp> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<LeaseFollowUp> fetch() async {
    final (notices, insurance) = await readBoth(
      _service.noticeRequests(organization, leaseId),
      _service.insurance(organization, leaseId),
    );
    return LeaseFollowUp(notices: notices, insurance: insurance);
  }

  Future<WriteResult> remind() async {
    final result = await guarded(
      () => _service.remindInsurance(organization, leaseId),
    );
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> acknowledge(String requestId, DateTime receivedOn) =>
      _decide(
        () => _service.acknowledgeNotice(organization, requestId, receivedOn),
      );

  Future<WriteResult> accept(String submissionId) =>
      _decide(() => _service.acceptInsurance(organization, submissionId));

  Future<WriteResult> reject(
    String submissionId, {
    required InsuranceRejection reason,
    String? note,
  }) => _decide(
    () => _service.rejectInsurance(
      organization,
      submissionId,
      reason: reason,
      note: note,
    ),
  );

  Future<WriteResult> _decide(Future<void> Function() send) async {
    final result = await guarded(send);
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
