import '../../../../../core/services/api_exception.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/utils/idempotency_key.dart';
import '../models/lease_terms.dart';
import '../models/new_installment_data.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class NewInstallmentViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<NewInstallmentData>
    with IdempotentWrites<NewInstallmentData> {
  String? _leaseId;
  LeaseTerms? _terms;
  String? _termsError;
  bool _termsLoading = false;
  GenerationOutcome? _outcome;

  String? get leaseId => _leaseId;
  LeaseTerms? get terms => _terms;
  String? get termsError => _termsError;
  bool get termsLoading => _termsLoading;
  GenerationOutcome? get outcome => _outcome;

  @override
  Future<NewInstallmentData> fetch() async {
    final leases = await _read.leases(organization);
    final installments = await _read.installments(organization);
    return NewInstallmentData.build(
      leases.items,
      installments.items,
      leases.truncated || installments.truncated,
    );
  }

  Future<void> pick(String leaseId) async {
    if (leaseId == _leaseId) return;
    _leaseId = leaseId;
    _terms = null;
    _termsError = null;
    _termsLoading = true;
    notifySafely();
    try {
      final terms = await _read.leaseTerms(organization, leaseId);
      if (_leaseId == leaseId) _terms = terms;
    } on ApiException catch (error) {
      if (_leaseId == leaseId) _termsError = error.message;
    } finally {
      if (_leaseId == leaseId) _termsLoading = false;
      notifySafely();
    }
  }

  Future<WriteResult> generate({required bool issue}) async {
    final leaseId = _leaseId;
    if (leaseId == null) return const WriteIgnored();
    _outcome = null;
    return write('generate|$leaseId|$issue', (key) async {
      final report = await _writes.generateInstallments(
        organization,
        leaseId,
        idempotencyKey: key,
      );
      var issued = 0;
      if (issue) {
        final upcoming = await _read.installments(
          organization,
          status: 'upcoming',
          lease: leaseId,
        );
        for (final item in upcoming.items) {
          await _writes.issueNotice(
            organization,
            item.id,
            idempotencyKey: IdempotencyKey.generate(),
          );
          issued++;
        }
      }
      _outcome = GenerationOutcome(
        created: report.created,
        existing: report.existing,
        issued: issued,
      );
    });
  }
}
