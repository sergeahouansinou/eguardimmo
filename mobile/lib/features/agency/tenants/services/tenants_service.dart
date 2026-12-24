import '../../../../core/services/api_client.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../leases/models/lease_detail.dart' as detail;
import '../../recovery/models/debt_row.dart';
import '../models/tenancy.dart';
import '../models/tenant_input.dart';
import '../models/tenant_party.dart';
import '../models/tenant_rent.dart';
import '../models/tenant_summary.dart';

typedef Debtors = Map<String, DebtRow>;

/// Locataires d'une agence : fiches (« parties »), baux, dette et loyers.
/// Les routes de la dette et des relances sont dans `RecoveryService`.
class TenantsService(final ApiClient _api) {
  static const _tenancyBatch = 100;

  String? _country;
  String? _currency;

  Future<List<TenantSummary>> list(String organization, Debtors debtors) async {
    final parties = await _parties(organization);
    final lines = await _tenancies(organization, [
      for (final party in parties) party.id,
    ]);
    final needsContacts = parties.any((p) => (lines[p.id] ?? const []).isEmpty);
    final contacts = needsContacts
        ? await _contactIds(organization)
        : const <String>{};
    return [
      for (final party in parties)
        if (_isTenant(lines[party.id] ?? const [], contacts.contains(party.id)))
          _summary(party, lines[party.id] ?? const [], debtors[party.id]),
    ];
  }

  bool _isTenant(List<TenancyLine> lines, bool isContact) => lines.isEmpty
      ? !isContact
      : lines.any((line) => line.role == LeaseRole.tenant);

  TenantSummary _summary(
    PartySummary party,
    List<TenancyLine> lines,
    DebtRow? debt,
  ) {
    final own = [
      for (final line in lines)
        if (line.role == LeaseRole.tenant) line,
    ];
    final live = own.where((line) => line.isLive).firstOrNull;
    return TenantSummary(
      party: party,
      state: TenantState.of(lines),
      leasesCount: own.length,
      unitLabel: (live ?? own.firstOrNull)?.unitLabel,
      leaseId: (live ?? own.firstOrNull)?.leaseId,
      debt: debt?.outstanding,
      daysOverdue: debt?.daysOverdue,
    );
  }

  Future<List<PartySummary>> _parties(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_base(organization)}/parties',
            query: {
              'status': 'all',
              'per_page': CursorPages.pageSize,
              'cursor': ?cursor,
            },
          ),
          'locataires',
          PartySummary.fromJson,
        ),
      );

  Future<List<PartySummary>> search(String organization, String text) async =>
      CursorPages.parse(
        await _api.get(
          '${_base(organization)}/parties',
          query: {'q': text.trim(), 'per_page': 25},
        ),
        'contacts',
        PartySummary.fromJson,
      ).items;

  Future<String> _bailiffCategory(String organization) async {
    final terms = Json.dataList(
      await _api.get(
        '${_base(organization)}/catalog/vocabularies/contact_category/terms',
      ),
      'catégories',
    );
    for (final term in terms) {
      final entry = Json.object(term, 'catégorie');
      if (Json.stringOrNull(entry, 'semantic_key') == 'bailiff') {
        return Json.string(entry, 'id');
      }
    }
    throw const FormatException(
      'La catégorie « commissaire de justice » est introuvable.',
    );
  }

  Future<List<PartySummary>> bailiffs(String organization) async {
    final category = await _bailiffCategory(organization);
    final found = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '${_base(organization)}/parties',
          query: {
            'category': category,
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
        'commissaires de justice',
        PartySummary.fromJson,
      ),
    );
    return [
      for (final party in found)
        if (party.email != null && !party.isAnonymized) party,
    ];
  }

  Future<PartySummary> createBailiff(
    String organization, {
    required String name,
    required String email,
  }) async {
    final category = await _bailiffCategory(organization);
    final body = Json.data(
      await _api.post(
        '${_base(organization)}/parties',
        body: {
          'kind': 'company',
          'company_name': name.trim(),
          'language': 'fr',
          'contact_category_ids': [category],
          'contact_points': [
            {'type': 'email', 'value': email.trim(), 'primary': true},
          ],
        },
      ),
      'commissaire de justice',
    );
    return PartySummary(
      id: Json.string(body, 'id'),
      kind: PartyKind.company,
      name: Json.string(body, 'display_name'),
      email: email.trim(),
      isAnonymized: false,
    );
  }

  Future<Set<String>> _contactIds(String organization) async {
    final terms = Json.dataList(
      await _api.get(
        '${_base(organization)}/catalog/vocabularies/contact_category/terms',
      ),
      'catégories',
    );
    final ids = <String>{};
    for (final term in terms) {
      final id = Json.string(Json.object(term, 'catégorie'), 'id');
      final page = await CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_base(organization)}/parties',
            query: {
              'status': 'all',
              'category': id,
              'per_page': CursorPages.pageSize,
              'cursor': ?cursor,
            },
          ),
          'contacts',
          PartySummary.fromJson,
        ),
      );
      ids.addAll([for (final party in page) party.id]);
    }
    return ids;
  }

  Future<Map<String, List<TenancyLine>>> _tenancies(
    String organization,
    List<String> ids,
  ) async {
    final result = <String, List<TenancyLine>>{};
    for (var start = 0; start < ids.length; start += _tenancyBatch) {
      final batch = ids.sublist(
        start,
        start + _tenancyBatch > ids.length ? ids.length : start + _tenancyBatch,
      );
      final body = await _api.get(
        '${_base(organization)}/leases/tenancies',
        query: {
          for (var i = 0; i < batch.length; i++)
            'parties[$i]': PathIds.uuid(batch[i]),
        },
      );
      for (final entry in Json.dataList(body, 'baux des locataires')) {
        final item = Json.object(entry, 'locataire');
        result[Json.string(Json.child(item, 'party'), 'id')] = [
          for (final line in Json.list(item['leases'], 'baux'))
            TenancyLine.fromJson(Json.object(line, 'bail')),
        ];
      }
    }
    return result;
  }

  Future<List<TenancyLine>> tenancies(
    String organization,
    String party,
  ) async => (await _tenancies(organization, [party]))[party] ?? const [];

  Future<TenantProfile> profile(String organization, String id) async =>
      TenantProfile.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/parties/${PathIds.uuid(id)}'),
          'locataire',
        ),
      );

  Future<List<LeaseParty>> leaseParties(
    String organization,
    String lease,
  ) async => (await leaseDetail(organization, lease)).parties;

  Future<({List<LeaseParty> parties, detail.Lease lease})> leaseDetail(
    String organization,
    String lease,
  ) async {
    final data = Json.data(
      await _api.get('${_base(organization)}/leases/${PathIds.uuid(lease)}'),
      'bail',
    );
    return (
      parties: [
        for (final entry in Json.list(data['parties'], 'parties du bail'))
          LeaseParty.fromJson(Json.object(entry, 'partie')),
      ],
      lease: detail.Lease.fromJson(data),
    );
  }

  Future<LeaseBalance> leaseBalance(String organization, String lease) async =>
      LeaseBalance.fromJson(
        Json.data(
          await _api.get(
            '${_base(organization)}/rent/leases/${PathIds.uuid(lease)}/balance',
          ),
          'solde du bail',
        ),
      );

  Future<List<TenantInstallment>> installments(
    String organization,
    String lease,
  ) => _leaseList(
    organization,
    '/rent/installments',
    lease,
    TenantInstallment.fromJson,
  );

  Future<List<TenantPayment>> payments(String organization, String lease) =>
      _leaseList(organization, '/rent/payments', lease, TenantPayment.fromJson);

  Future<List<T>> _leaseList<T>(
    String organization,
    String path,
    String lease,
    T Function(Map<String, Object?> entry) read,
  ) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_base(organization)}$path',
        query: {
          'lease': PathIds.uuid(lease),
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      path,
      read,
    ),
  );

  String noticePath(String organization, String installment) =>
      '${_base(organization)}/rent/installments/${PathIds.uuid(installment)}/notice/download';

  String receiptPath(String organization, String receipt) =>
      '${_base(organization)}/rent/receipts/${PathIds.uuid(receipt)}/download';

  Future<TenantAccess> access(
    String organization,
    String party,
  ) async => TenantAccess.fromJson(
    Json.data(
      await _api.get(
        '${_base(organization)}/parties/${PathIds.uuid(party)}/tenant-access',
      ),
      'accès locataire',
    ),
  );

  Future<void> inviteAccess(
    String organization,
    String party, {
    String? email,
  }) async {
    await _api.post(
      '${_base(organization)}/parties/${PathIds.uuid(party)}/tenant-access',
      body: {if (email != null && email.isNotEmpty) 'email': email},
    );
  }

  Future<void> revokeAccess(String organization, String party) async {
    await _api.delete(
      '${_base(organization)}/parties/${PathIds.uuid(party)}/tenant-access',
    );
  }

  Future<String> create(
    String organization,
    TenantInput input, {
    bool allowDuplicate = false,
  }) async {
    final country = await _organizationCountry(organization);
    final address = input.address(country);
    final body = Json.data(
      await _api.post(
        '${_base(organization)}/parties',
        body: {
          'kind': input.kind.key,
          ...input.identity(),
          'language': input.language,
          if (allowDuplicate) 'allow_duplicate': true,
          if (address != null) 'address': address.toJson(),
          if (input.profession.trim().isNotEmpty)
            'profession': input.profession.trim(),
          if (input.note.trim().isNotEmpty) 'note': input.note.trim(),
          'contact_points': [
            if (input.email.trim().isNotEmpty)
              {'type': 'email', 'value': input.email.trim(), 'primary': true},
            if (input.phone.trim().isNotEmpty)
              {'type': 'phone', 'value': input.phone.trim(), 'primary': true},
          ],
          'identifiers': [
            if (input.idScheme != null && input.idNumber.trim().isNotEmpty)
              {
                'scheme': input.idScheme!.key,
                'country': address?.country ?? country,
                'value': input.idNumber.trim(),
              },
          ],
        },
      ),
      'locataire',
    );
    return Json.string(body, 'id');
  }

  Future<void> update(
    String organization,
    TenantProfile current,
    TenantInput input,
  ) async {
    final country = await _organizationCountry(organization);
    final address = input.address(country);
    final base = '${_base(organization)}/parties/${PathIds.uuid(current.id)}';
    await _api.patch(
      base,
      body: {
        'lock_version': current.lockVersion,
        'language': input.language,
        ...input.identity(),
        'address': address?.toJson(),
        'profession': input.profession.trim().isEmpty
            ? null
            : input.profession.trim(),
        'note': input.note.trim().isEmpty ? null : input.note.trim(),
      },
    );
    try {
      await _syncContact(base, current, ContactType.email, input.email);
      await _syncContact(base, current, ContactType.phone, input.phone);
      await _syncIdentifier(base, current, input, address?.country ?? country);
    } on ApiException catch (error) {
      throw ApiException(
        statusCode: error.statusCode,
        code: error.code,
        fieldErrors: error.fieldErrors,
        retryAfterSeconds: error.retryAfterSeconds,
        message:
            'La fiche est enregistrée, mais une coordonnée ou une pièce ne l’a pas été : ${error.message}',
      );
    }
  }

  Future<void> _syncContact(
    String base,
    TenantProfile current,
    ContactType type,
    String raw,
  ) async {
    final value = raw.trim();
    final existing = current.primary(type);
    if (value.isEmpty || existing?.value == value) return;
    if (existing != null) {
      await _api.patch(
        '$base/contact-points/${PathIds.uuid(existing.id)}',
        body: {'value': value},
      );
    } else {
      await _api.post(
        '$base/contact-points',
        body: {'type': type.key, 'value': value, 'is_primary': true},
      );
    }
  }

  Future<void> _syncIdentifier(
    String base,
    TenantProfile current,
    TenantInput input,
    String country,
  ) async {
    final scheme = input.idScheme;
    final number = input.idNumber.trim();
    if (scheme == null || number.isEmpty) return;
    final existing = current.identifiers
        .where((identifier) => identifier.scheme == scheme)
        .firstOrNull;
    if (existing != null) {
      await _api.patch(
        '$base/identifiers/${PathIds.uuid(existing.id)}',
        body: {'value': number},
      );
    } else {
      await _api.post(
        '$base/identifiers',
        body: {'scheme': scheme.key, 'country': country, 'value': number},
      );
    }
  }

  Future<void> setArchived(
    String organization,
    String id, {
    required bool archived,
  }) async {
    final path = '${_base(organization)}/parties/${PathIds.uuid(id)}/archive';
    if (archived) {
      await _api.post(path);
    } else {
      await _api.delete(path);
    }
  }

  Future<String> _organizationCountry(String organization) async {
    await _organization(organization);
    return _country!;
  }

  Future<String> currency(String organization) async {
    await _organization(organization);
    return _currency!;
  }

  Future<void> _organization(String organization) async {
    if (_country != null && _currency != null) return;
    final data = Json.data(await _api.get(_base(organization)), 'agence');
    _country = Json.string(data, 'country');
    _currency = Json.string(data, 'currency');
  }

  String _base(String organization) => '/org/${PathIds.segment(organization)}';
}
