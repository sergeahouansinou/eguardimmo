import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../../models/portfolio.dart';
import '../models/certificate_subject.dart';
import '../models/subject_option.dart';

typedef SubjectSearch = ({List<SubjectOption> items, bool hasMore});

/// Lectures des autres modules (biens, baux, mandats, tiers) pour choisir ou
/// nommer l'objet d'une pièce. Une seule page de résultats : la recherche
/// sert à affiner, et `hasMore` dit quand la liste est partielle.
class const SubjectLookupService(final ApiClient _api) {
  static const pageSize = 25;

  Future<SubjectSearch> search(
    String organization,
    SubjectKind kind,
    String query,
  ) async {
    final path = switch (kind) {
      SubjectKind.unit => 'units',
      SubjectKind.lease => 'leases',
      SubjectKind.mandate => 'mandates',
      SubjectKind.party => 'parties',
      _ => throw ArgumentError('Pas de liste pour ${kind.key}'),
    };
    final page = CursorPages.parse(
      await _api.get(
        '${_org(organization)}/$path',
        query: {
          'per_page': pageSize,
          if (query.trim().isNotEmpty) 'q': query.trim(),
        },
      ),
      path,
      _reader(kind),
    );
    return (items: page.items, hasMore: page.nextCursor != null);
  }

  Future<SubjectOption> describe(
    String organization,
    CertificateSubject subject,
  ) async {
    if (subject.kind == SubjectKind.organization) {
      return SubjectOption.organization(subject.id);
    }
    final path = switch (subject.kind) {
      SubjectKind.unit => 'units',
      SubjectKind.lease => 'leases',
      SubjectKind.mandate => 'mandates',
      SubjectKind.party => 'parties',
      _ => throw ArgumentError('Pas de fiche pour ${subject.kind.key}'),
    };
    return _reader(subject.kind)(
      Json.data(
        await _api.get(
          '${_org(organization)}/$path/${PathIds.uuid(subject.id)}',
        ),
        path,
      ),
    );
  }

  Future<AgencyLease> lease(String organization, String id) async =>
      AgencyLease.fromJson(
        Json.data(
          await _api.get('${_org(organization)}/leases/${PathIds.uuid(id)}'),
          'bail',
        ),
      );

  Future<AgencyProperty> propertyOfUnit(
    String organization,
    String unit,
  ) async {
    final lot = Json.data(
      await _api.get('${_org(organization)}/units/${PathIds.uuid(unit)}'),
      'lot',
    );
    final property = Json.string(Json.child(lot, 'property'), 'id');
    return AgencyProperty.fromJson(
      Json.data(
        await _api.get(
          '${_org(organization)}/properties/${PathIds.uuid(property)}',
        ),
        'bien',
      ),
    );
  }

  SubjectOption Function(Map<String, Object?>) _reader(SubjectKind kind) =>
      switch (kind) {
        SubjectKind.unit => SubjectOption.unit,
        SubjectKind.lease => SubjectOption.lease,
        SubjectKind.mandate => SubjectOption.mandate,
        SubjectKind.party => SubjectOption.party,
        _ => throw ArgumentError('Pas de lecture pour ${kind.key}'),
      };

  String _org(String organization) => '/org/${PathIds.segment(organization)}';
}
