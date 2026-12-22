import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/state/async_view_model.dart';
import '../../../../../../core/state/idempotent_writes.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../../../../../../core/utils/formatters.dart';
import '../models/exercise.dart';
import '../models/exercise_input.dart';
import '../models/regularization_lookup.dart';
import '../models/regularization_preview.dart';
import '../services/exercises_service.dart';
import '../services/regularization_lookup_service.dart';
import 'guarded_writes.dart';

/// Nouvelle régularisation : locataire, bail, période, aperçu puis émission.
/// Le serveur régularise par bien : l'exercice créé couvre tous les baux du
/// bien du bail choisi, et l'émission les concerne tous.
class RegularizationFormViewModel(
  final ExercisesService _exercises,
  final RegularizationLookupService _lookup,
  final String organization, {
  final DateTime Function() now = DateTime.now,
  super.logger,
}) extends AsyncViewModel<void>
    with IdempotentWrites<void>, GuardedWrites<void> {
  static const prescriptionCode = 'charges_prescription_ack_required';
  static const _prescriptionYears = 3;

  List<TenantChoice> _results = const [];
  bool _searching = false;
  bool _searched = false;
  String? _searchError;
  TenantChoice? _tenant;
  List<LeaseChoice> _leases = const [];
  bool _loadingLeases = false;
  String? _leaseError;
  LeaseChoice? _lease;
  DateTime? _from;
  DateTime? _to;
  bool _acknowledged = false;
  bool _serverRequiresAck = false;
  RegularizationPreview? _preview;
  String? _issuedStatementId;
  int _searchTicket = 0;

  List<TenantChoice> get results => _results;
  bool get searching => _searching;
  bool get searched => _searched;
  String? get searchError => _searchError;
  TenantChoice? get tenant => _tenant;
  List<LeaseChoice> get leases => _leases;
  bool get loadingLeases => _loadingLeases;
  String? get leaseError => _leaseError;
  LeaseChoice? get lease => _lease;
  DateTime? get from => _from;
  DateTime? get to => _to;
  bool get acknowledged => _acknowledged;
  RegularizationPreview? get preview => _preview;
  String? get issuedStatementId => _issuedStatementId;

  @override
  Future<void> fetch() async {}

  bool get prescriptionConcerned {
    final end = _to;
    if (_serverRequiresAck) return true;
    if (end == null) return false;
    final today = now();
    return end.isBefore(
      DateTime(today.year - _prescriptionYears, today.month, today.day),
    );
  }

  String? get periodError {
    final start = _from;
    final end = _to;
    if (start == null || end == null) {
      return 'Indiquez le début et la fin de la période.';
    }
    if (!end.isAfter(start)) return 'La fin doit être postérieure au début.';
    return null;
  }

  String? get leaseMissing =>
      _tenant != null && _leases.isNotEmpty && _lease == null
      ? 'Sélectionnez un bail.'
      : null;

  String? get acknowledgementMissing => prescriptionConcerned && !_acknowledged
      ? 'Confirmez en connaissance de la prescription.'
      : null;

  bool get valid =>
      _tenant != null &&
      _lease != null &&
      _lease!.propertyId != null &&
      periodError == null &&
      acknowledgementMissing == null;

  void _invalidate() => _preview = null;

  Future<void> search(String text) async {
    final query = text.trim();
    final ticket = ++_searchTicket;
    if (query.length < 2) {
      _results = const [];
      _searched = false;
      _searching = false;
      _searchError = null;
      notifySafely();
      return;
    }
    _searching = true;
    _searchError = null;
    notifySafely();
    try {
      final found = await _lookup.searchTenants(organization, query);
      if (ticket != _searchTicket) return;
      _results = found;
      _searched = true;
    } on ApiException catch (error) {
      if (ticket != _searchTicket) return;
      _results = const [];
      _searchError = ApiErrorText.of(error);
    } on FormatException catch (error, stack) {
      logger.error(
        'Recherche de locataires illisible',
        error: error,
        stack: stack,
      );
      if (ticket != _searchTicket) return;
      _results = const [];
      _searchError = AsyncViewModel.genericFailure;
    } finally {
      if (ticket == _searchTicket) {
        _searching = false;
        notifySafely();
      }
    }
  }

  Future<void> pickTenant(TenantChoice tenant) async {
    _tenant = tenant;
    _results = const [];
    _searched = false;
    _searchTicket++;
    _lease = null;
    _leases = const [];
    _leaseError = null;
    _loadingLeases = true;
    _invalidate();
    notifySafely();
    try {
      final leases = await _lookup.leasesOf(organization, tenant.id);
      if (_tenant?.id != tenant.id) return;
      _leases = leases;
      if (leases.length == 1) _lease = leases.single;
    } on ApiException catch (error) {
      if (_tenant?.id == tenant.id) _leaseError = ApiErrorText.of(error);
    } on FormatException catch (error, stack) {
      logger.error('Baux du locataire illisibles', error: error, stack: stack);
      if (_tenant?.id == tenant.id) _leaseError = AsyncViewModel.genericFailure;
    } finally {
      if (_tenant?.id == tenant.id) {
        _loadingLeases = false;
        notifySafely();
      }
    }
  }

  void clearTenant() {
    _tenant = null;
    _lease = null;
    _leases = const [];
    _leaseError = null;
    _loadingLeases = false;
    _invalidate();
    notifySafely();
  }

  void toggleLease(LeaseChoice lease) {
    _lease = _lease?.id == lease.id ? null : lease;
    _invalidate();
    notifySafely();
  }

  void setFrom(DateTime value) {
    _from = value;
    _invalidate();
    notifySafely();
  }

  void setTo(DateTime value) {
    _to = value;
    _invalidate();
    notifySafely();
  }

  void toggleAcknowledged() {
    _acknowledged = !_acknowledged;
    notifySafely();
  }

  Future<String?> _existingExercise(LeaseChoice lease) async {
    final start = Formatters.isoDate(_from!);
    final end = Formatters.isoDate(_to!.add(const Duration(days: 1)));
    final found = await _exercises.list(
      organization,
      propertyId: lease.propertyId,
    );
    return found
        .where(
          (exercise) =>
              exercise.status.editable &&
              Formatters.isoDate(exercise.periodStart) == start &&
              Formatters.isoDate(exercise.periodEnd) == end,
        )
        .firstOrNull
        ?.id;
  }

  /// Crée (ou retrouve) l'exercice du bien et de la période, puis le calcule.
  Future<WriteResult> calculate() async {
    final lease = _lease;
    if (!valid || lease == null) return const WriteIgnored();
    final input = NewExerciseInput(
      propertyId: lease.propertyId!,
      periodStart: Formatters.isoDate(_from!),
      periodEnd: Formatters.isoDate(_to!.add(const Duration(days: 1))),
    );
    String? exerciseId;
    final created = await guardedWrite(
      'create|${input.propertyId}|${input.periodStart}|${input.periodEnd}',
      (key) async {
        exerciseId = await _existingExercise(lease);
        exerciseId ??= (await _exercises.create(
          organization,
          input,
          idempotencyKey: key,
        )).exercise.id;
      },
    );
    final id = exerciseId;
    if (created is! WriteDone || id == null) return created;
    ExerciseDetail? computed;
    final result = await guardedWrite('compute|$id', (key) async {
      computed = await _exercises.compute(
        organization,
        id,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone && computed != null) {
      _preview = RegularizationPreview.of(computed!, lease.id);
      notifySafely();
    }
    return result;
  }

  /// Émet les décomptes de l'exercice calculé.
  Future<WriteResult> finalize() async {
    final preview = _preview;
    final lease = _lease;
    if (preview == null || lease == null) return const WriteIgnored();
    ExerciseDetail? issued;
    final result = await guardedWrite(
      'issue|${preview.exerciseId}|$_acknowledged',
      (key) async {
        try {
          issued = await _exercises.issue(
            organization,
            preview.exerciseId,
            acknowledgePrescription: _acknowledged,
            idempotencyKey: key,
          );
        } on ApiException catch (error) {
          if (error.code == prescriptionCode) {
            _serverRequiresAck = true;
            notifySafely();
          }
          rethrow;
        }
      },
    );
    if (result is WriteDone) {
      _issuedStatementId = issued?.statements
          .where((statement) => statement.leaseId == lease.id)
          .firstOrNull
          ?.id;
    }
    return result;
  }

  /// Nombre de décomptes que l'émission concerne.
  int get issuedCount => _preview?.statementCount ?? 0;
}
