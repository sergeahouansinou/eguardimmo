import 'dart:typed_data';

import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../forms/date_field.dart';
import '../../money/rent/models/lease_balance.dart';
import '../../money/rent/services/rent_read_service.dart';
import '../models/lease_attestation.dart';
import '../models/lease_attestation_tabs.dart';
import '../models/lease_detail.dart';
import '../services/lease_attestations_service.dart';
import '../services/leases_service.dart';

class const AttestationBase({
  required final Lease lease,
  required final LeaseBalance? balance,
});

sealed class const AttestationDoc();

final class const DocLoading() extends AttestationDoc;

final class const DocUnavailable(final String message) extends AttestationDoc;

final class const DocMissing() extends AttestationDoc;

final class const DocFailed(final String message) extends AttestationDoc;

final class const DocReady({
  required final LeaseAttestation attestation,
  required final Uint8List bytes,
}) extends AttestationDoc;

class LeaseAttestationViewModel(
  final LeasesService _leases,
  final RentReadService _rent,
  final LeaseAttestationsService _attestations,
  final String organization,
  final String id,
  var AttestationTab _tab, {
  super.logger,
}) extends AsyncViewModel<AttestationBase>
    with IdempotentWrites<AttestationBase> {
  AttestationDoc _doc = const DocLoading();
  int _ticket = 0;

  AttestationTab get tab => _tab;

  AttestationDoc get doc => _doc;

  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<AttestationBase> fetch() async {
    final lease = await _leases.lease(organization, id);
    LeaseBalance? balance;
    try {
      balance = await _rent.leaseBalance(organization, id);
    } on ApiException catch (error) {
      if (error.cancelled || error.isUnauthorized) rethrow;
      logger.warning('Solde du bail illisible', error: error);
    }
    return AttestationBase(lease: lease, balance: balance);
  }

  @override
  Future<void> load({bool keepPrevious = true}) async {
    await super.load(keepPrevious: keepPrevious);
    await _refreshDoc();
  }

  Future<void> select(AttestationTab tab) async {
    if (tab == _tab) return;
    _tab = tab;
    await _refreshDoc();
  }

  Future<void> reloadDoc() => _refreshDoc();

  Future<void> _refreshDoc() async {
    final base = state.dataOrNull;
    final ticket = ++_ticket;
    if (base == null) return;
    final reason = _tab.unavailable(base.lease, base.balance?.balance);
    final kind = _tab.kind;
    if (reason != null || kind == null) {
      _doc = DocUnavailable(reason ?? '');
      notifySafely();
      return;
    }
    _doc = const DocLoading();
    notifySafely();
    try {
      final latest = await _attestations.latest(organization, id, kind);
      if (ticket != _ticket) return;
      if (latest == null) {
        _doc = const DocMissing();
      } else {
        final bytes = await _attestations.pdf(organization, latest.id);
        if (ticket != _ticket) return;
        _doc = DocReady(attestation: latest, bytes: bytes);
      }
    } on ApiException catch (error) {
      if (ticket != _ticket || error.cancelled) return;
      _doc = DocFailed(ApiErrorText.of(error));
    } on Exception catch (error, stack) {
      logger.error('Attestation illisible', error: error, stack: stack);
      if (ticket != _ticket) return;
      _doc = const DocFailed(AsyncViewModel.genericFailure);
    }
    notifySafely();
  }

  /// Émission volontaire d'une attestation numérotée et inaltérable.
  Future<WriteResult> issue({
    DateTime? periodStart,
    DateTime? periodEnd,
  }) async {
    final kind = _tab.kind;
    if (kind == null) return const WriteIgnored();
    final fingerprint =
        '${kind.key}|${periodStart == null ? '' : isoDay(periodStart)}|'
        '${periodEnd == null ? '' : isoDay(periodEnd)}';
    final result = await write(fingerprint, (key) async {
      await _attestations.issue(
        organization,
        id,
        idempotencyKey: key,
        kind: kind,
        periodStart: periodStart,
        periodEnd: periodEnd,
      );
    });
    if (result is WriteDone) await _refreshDoc();
    return result;
  }

  static String sizeLabel(int bytes) => Formatters.fileSize(bytes);
}
