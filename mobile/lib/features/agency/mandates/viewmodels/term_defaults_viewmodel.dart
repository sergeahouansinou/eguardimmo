import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_term_defaults.dart';
import '../services/mandates_service.dart';

/// Honoraires proposés par défaut aux nouveaux mandats. `null` : l'agence n'en
/// a pas encore défini (état normal, pas une panne).
class TermDefaultsViewModel(
  final MandatesService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<TermDefaultsState>
    with IdempotentWrites<TermDefaultsState> {
  @override
  Future<TermDefaultsState> fetch() async {
    final results = await Future.wait<Object?>([
      _service.termDefaults(organization),
      _service.currency(organization),
    ]);
    return TermDefaultsState(
      defaults: results[0] as MandateTermDefaults?,
      currency: results[1]! as String,
    );
  }

  Future<WriteResult> save(TermsInput terms) async {
    final lockVersion = state.dataOrNull?.defaults?.lockVersion;
    final result = await write(
      'save|${terms.toJson()}|$lockVersion',
      (_) => _service.saveTermDefaults(
        organization,
        terms,
        lockVersion: lockVersion,
      ),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
