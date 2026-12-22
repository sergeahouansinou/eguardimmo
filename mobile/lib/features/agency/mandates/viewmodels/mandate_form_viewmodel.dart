import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/mandate_commands.dart';
import '../models/mandate_detail.dart';
import '../models/mandate_options.dart';
import '../models/mandate_term_defaults.dart';
import '../services/mandate_options_service.dart';
import '../services/mandates_service.dart';

class const MandateFormSetup({
  required final List<MandateTypeOption> types,
  required final MandateTermDefaults? defaults,
  required final String currency,
  required final MandateDetail? existing,
}) {}

/// Création (sans `editId`) ou modification d'un mandat : types, honoraires
/// par défaut de l'agence et mandat existant sont lus avant l'affichage ; le
/// serveur valide chaque champ et ses refus sont rendus tels quels.
class MandateFormViewModel(
  final MandatesService _service,
  final MandateOptionsService _options,
  final String organization, {
  final String? editId,
  super.logger,
}) extends AsyncViewModel<MandateFormSetup>
    with IdempotentWrites<MandateFormSetup> {
  String? _savedId;
  String? _savedReference;

  String? get savedId => _savedId;
  String? get savedReference => _savedReference;

  @override
  Future<MandateFormSetup> fetch() async {
    final id = editId;
    final results = await Future.wait<Object?>([
      _options.mandateTypes(organization),
      _service.termDefaults(organization),
      _service.currency(organization),
      if (id != null) _service.detail(organization, id),
    ]);
    return MandateFormSetup(
      types: results[0]! as List<MandateTypeOption>,
      defaults: results[1] as MandateTermDefaults?,
      currency: results[2]! as String,
      existing: id == null ? null : results[3]! as MandateDetail,
    );
  }

  Future<WriteResult> create(NewMandateCommand command) =>
      write('create|${command.toJson()}', (_) async {
        final created = await _service.create(organization, command);
        _savedId = created.id;
        _savedReference = created.reference;
      });

  Future<WriteResult> update(MandateChanges changes) {
    final existing = state.dataOrNull?.existing;
    final id = editId;
    if (existing == null || id == null) {
      return Future.value(const WriteIgnored());
    }
    return write('update|${changes.toJson(existing.lockVersion)}', (_) async {
      await _service.update(
        organization,
        id,
        changes,
        lockVersion: existing.lockVersion,
      );
      _savedId = id;
    });
  }
}
