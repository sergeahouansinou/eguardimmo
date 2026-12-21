import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/supplier_party.dart';
import '../models/supplier_profile.dart';
import '../models/trade_term.dart';
import '../services/supplier_parties_service.dart';
import '../services/suppliers_service.dart';

class const SupplierFormData({
  required final List<TradeTerm> terms,
  final String? country,
}) {}

/// Création ou modification d'un prestataire. À la création, la partie est
/// choisie dans l'annuaire ou créée d'abord ; une partie créée est gardée
/// pour la reprise si l'enregistrement du profil échoue ensuite, et n'est
/// jamais créée deux fois.
class SupplierFormViewModel(
  final SuppliersService _suppliers,
  final SupplierPartiesService _parties,
  final String organization, {
  final SupplierProfile? editing,
  super.logger,
}) extends AsyncViewModel<SupplierFormData>
    with IdempotentWrites<SupplierFormData> {
  SupplierContact? _createdParty;
  SupplierProfile? _saved;
  bool _possibleDuplicate = false;

  SupplierContact? get createdParty => _createdParty;

  SupplierProfile? get saved => _saved;

  bool get possibleDuplicate => _possibleDuplicate;

  @override
  Future<SupplierFormData> fetch() async {
    final terms = await _suppliers.tradeTerms(organization);
    if (editing != null) return SupplierFormData(terms: terms);
    final country = await _parties.organizationCountry(organization);
    return SupplierFormData(terms: terms, country: country);
  }

  Future<WriteResult> update(SupplierInput input) {
    final target = editing;
    if (target == null) return Future.value(const WriteIgnored());
    return write('update|${input.toBody()}', (_) async {
      _saved = await _suppliers.update(organization, target.id, input);
    });
  }

  Future<WriteResult> create({
    PartyHit? existing,
    NewParty? newParty,
    required SupplierInput input,
    bool allowDuplicate = false,
  }) {
    final partyKey = existing?.id ?? newParty?.fingerprint ?? '';
    return write('create|$partyKey|$allowDuplicate|${input.toBody()}', (
      _,
    ) async {
      final partyId =
          _createdParty?.partyId ??
          existing?.id ??
          await _createParty(newParty, allowDuplicate);
      _saved = await _suppliers.create(organization, partyId, input);
    });
  }

  Future<String> _createParty(NewParty? party, bool allowDuplicate) async {
    if (party == null) {
      throw const FormatException('Aucun contact choisi pour le prestataire');
    }
    try {
      _possibleDuplicate = false;
      final created = await _parties.create(
        organization,
        party,
        allowDuplicate: allowDuplicate,
      );
      _createdParty = created;
      return created.partyId;
    } on ApiException catch (error) {
      _possibleDuplicate = error.isConflict;
      rethrow;
    } finally {
      notifySafely();
    }
  }
}
