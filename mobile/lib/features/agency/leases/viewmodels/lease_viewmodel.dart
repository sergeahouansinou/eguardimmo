import 'dart:typed_data';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../suppliers/viewmodels/parallel_reads.dart';
import '../models/lease_detail.dart';
import '../models/lease_enums.dart';
import '../services/lease_follow_up_service.dart';
import '../services/leases_service.dart';
import 'lease_writes.dart';

class LeaseViewModel(
  final LeasesService _service,
  final LeaseFollowUpService _files,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<LeaseView> with LeaseWrites<LeaseView> {
  String? _createdId;
  Uint8List? _uploadedBytes;
  String? _uploadedId;

  String? get createdId => _createdId;

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<LeaseView> fetch() async {
    final (lease, history) = await readBoth(
      _service.lease(organization, id),
      _service.terms(organization, id),
    );
    return LeaseView(lease: lease, history: history);
  }

  Future<WriteResult> _act(
    Future<void> Function(Lease lease) send, {
    bool creates = false,
  }) async {
    final lease = state.dataOrNull?.lease;
    if (lease == null) return const WriteIgnored();
    final result = await guarded(() => send(lease), creates: creates);
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }

  Future<String> _upload(Uint8List bytes) async {
    if (identical(bytes, _uploadedBytes) && _uploadedId != null) {
      return _uploadedId!;
    }
    final fileId = await _files.uploadFile(organization, id, bytes);
    _uploadedBytes = bytes;
    _uploadedId = fileId;
    return fileId;
  }

  Future<WriteResult> sign(DateTime signedOn, {Uint8List? file}) =>
      _act((lease) async {
        final fileId = file == null ? null : await _upload(file);
        await _service.sign(
          organization,
          id,
          lockVersion: lease.lockVersion,
          signedOn: signedOn,
          signedFileId: fileId,
        );
      });

  Future<WriteResult> saveNote(String? note) => _act(
    (lease) => _service.update(organization, id, {
      'lock_version': lease.lockVersion,
      'note': note == null || note.trim().isEmpty ? null : note.trim(),
    }),
  );

  Future<WriteResult> setTacitRenewal(bool value) => _act(
    (lease) => _service.update(organization, id, {
      'lock_version': lease.lockVersion,
      'tacit_renewal': value,
    }),
  );

  Future<WriteResult> cancel() => _act(
    (lease) =>
        _service.cancel(organization, id, lockVersion: lease.lockVersion),
  );

  Future<WriteResult> archive() =>
      _act((_) => _service.archive(organization, id));

  Future<WriteResult> restore() =>
      _act((_) => _service.restore(organization, id));

  Future<WriteResult> duplicate(DateTime startsOn) => _act((_) async {
    _createdId = await _service.duplicate(organization, id, startsOn);
  }, creates: true);

  Future<WriteResult> revise({
    required TermReason reason,
    required DateTime effectiveOn,
    required List<TermChange> changes,
    Uint8List? amendmentFile,
  }) => _act((lease) async {
    await _service.revise(
      organization,
      id,
      lockVersion: lease.lockVersion,
      effectiveOn: effectiveOn,
      reason: reason.key,
      changes: changes,
    );
    if (amendmentFile != null) {
      await _files.shareDocument(
        organization,
        id,
        storedFileId: await _upload(amendmentFile),
        kind: DocumentKind.amendment,
      );
    }
  });

  Future<WriteResult> addParty(Map<String, Object?> body) => _act(
    (lease) => _service.addParty(organization, id, {
      ...body,
      'lock_version': lease.lockVersion,
    }),
  );

  Future<WriteResult> endParty(
    String lineId, {
    required DateTime validTo,
    String? noticeRequestId,
  }) => _act(
    (lease) => _service.endParty(
      organization,
      id,
      lineId,
      lockVersion: lease.lockVersion,
      validTo: validTo,
      noticeRequestId: noticeRequestId,
    ),
  );

  Future<WriteResult> addUnit({
    required String unitId,
    required bool isMain,
    required DateTime validFrom,
  }) => _act(
    (lease) => _service.addUnit(
      organization,
      id,
      lockVersion: lease.lockVersion,
      unitId: unitId,
      isMain: isMain,
      validFrom: validFrom,
    ),
  );

  Future<WriteResult> endUnit(
    String lineId, {
    required DateTime validTo,
    String? replaceWithUnitId,
  }) => _act(
    (lease) => _service.endUnit(
      organization,
      id,
      lineId,
      lockVersion: lease.lockVersion,
      validTo: validTo,
      replaceWithUnitId: replaceWithUnitId,
    ),
  );

  Future<WriteResult> recordNotice({
    required NoticeGivenBy givenBy,
    required DateTime receivedOn,
    required String reason,
    required bool replace,
    DateTime? departureOn,
    String? noticeRequestId,
  }) => _act(
    (lease) => _service.notice(
      organization,
      id,
      lockVersion: lease.lockVersion,
      givenBy: givenBy.key,
      receivedOn: receivedOn,
      reason: reason,
      replace: replace,
      departureOn: departureOn,
      noticeRequestId: noticeRequestId,
    ),
  );

  Future<WriteResult> terminate({
    required bool amicable,
    DateTime? endsOn,
    String? reason,
    NoticeGivenBy? requestedBy,
  }) => _act(
    (lease) => _service.terminate(
      organization,
      id,
      lockVersion: lease.lockVersion,
      amicable: amicable,
      endsOn: endsOn,
      reason: reason,
      requestedBy: requestedBy?.key,
    ),
  );

  Future<WriteResult> renew({
    required int durationMonths,
    required List<TermChange> changes,
  }) => _act(
    (lease) => _service.renew(
      organization,
      id,
      lockVersion: lease.lockVersion,
      durationMonths: durationMonths,
      changes: changes,
    ),
  );

  Future<WriteResult> shareDocument({
    required DocumentKind kind,
    required Uint8List file,
    String? partyId,
  }) => _act((_) async {
    await _files.shareDocument(
      organization,
      id,
      storedFileId: await _upload(file),
      kind: kind,
      partyId: partyId,
    );
  });
}
