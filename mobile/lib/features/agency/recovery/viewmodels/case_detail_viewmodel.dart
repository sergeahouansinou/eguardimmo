import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/formatters.dart';
import '../models/case_detail.dart';
import '../models/case_phase.dart';
import '../models/recovery_case.dart';
import '../models/recovery_enums.dart';
import '../services/recovery_service.dart';

class CaseDetailViewModel(
  final RecoveryService _service,
  final String organization,
  final String caseId,
  final DateTime Function() _clock, {
  super.logger,
}) extends AsyncViewModel<CaseDetail> with IdempotentWrites<CaseDetail> {
  DateTime get today {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Future<CaseDetail> fetch() async {
    final caseLoad = _service.recoveryCase(organization, caseId);
    final actsLoad = _service.acts(organization, caseId);
    await Future.wait<Object?>([caseLoad, actsLoad]);
    final recoveryCase = await caseLoad;
    final acts = await actsLoad;
    final bundles = await Future.wait([
      for (final ref in recoveryCase.bundles)
        _service.bundle(organization, ref.id),
    ]);
    return CaseDetail(recoveryCase: recoveryCase, acts: acts, bundles: bundles);
  }

  String bundlePath(Bundle bundle) =>
      _service.bundleDownloadPath(organization, bundle.id);

  Future<WriteResult> addAct({
    required ActType type,
    required DateTime day,
    String note = '',
    String reference = '',
    bool startPlan = false,
  }) {
    final iso = Formatters.isoDate(day);
    return write('act|${type.key}|$iso|$note|$reference|$startPlan', (
      key,
    ) async {
      await _service.addAct(
        organization,
        caseId,
        type: type,
        day: iso,
        note: note,
        reference: reference,
        idempotencyKey: key,
      );
      try {
        if (startPlan) {
          await _service.changeStatus(organization, caseId, CaseStatus.inPlan);
        }
      } on ApiException catch (error) {
        await load();
        throw ApiException(
          statusCode: error.statusCode,
          message:
              'L’action est enregistrée, mais le passage en plan d’apurement '
              'a échoué : ${error.message}',
          code: error.code,
        );
      }
      await load();
    });
  }

  Future<WriteResult> escalate(CasePhase phase, String note) {
    final type = phase.act;
    if (type == null) return Future.value(const WriteIgnored());
    return addAct(type: type, day: today, note: note);
  }

  Future<WriteResult> addNote(String note) =>
      addAct(type: ActType.note, day: today, note: note);

  Future<WriteResult> close(CaseStatus status, String reason) => write(
    'status|${status.key}|$reason',
    (_) async {
      await _service.changeStatus(organization, caseId, status, reason: reason);
      await load();
    },
  );

  Future<WriteResult> generateBundle() => write('bundle|$caseId', (_) async {
    await _service.generateBundle(organization, caseId);
    await load();
  });

  Future<WriteResult> transmit(
    Bundle bundle, {
    required String recipientPartyId,
    int? validDays,
  }) => write('transmit|${bundle.id}|$recipientPartyId|$validDays', (_) async {
    await _service.transmit(
      organization,
      bundle.id,
      recipientPartyId: recipientPartyId,
      validDays: validDays,
    );
    await load();
  });

  Future<WriteResult> revoke(Transmission transmission) =>
      write('revoke|${transmission.id}', (_) async {
        await _service.revokeTransmission(organization, transmission.id);
        await load();
      });

  Future<WriteResult> resend(Transmission transmission) =>
      write('resend|${transmission.id}', (_) async {
        await _service.resendTransmission(organization, transmission.id);
        await load();
      });
}
