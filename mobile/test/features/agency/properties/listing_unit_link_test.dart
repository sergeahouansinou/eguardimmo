import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing_draft.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing_enums.dart';
import 'package:eguardimmo/features/agency/visits/listings/viewmodels/listing_errors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'properties_api.dart';

const _unit = '01a1ef81-4fa8-7000-8000-000000000001';

ListingDraft _draft({String? unitId, bool linkUnit = false}) => ListingDraft(
  kind: ListingKind.longTerm,
  category: ListingCategory.apartment,
  cancellationPolicy: CancellationPolicy.flexible,
  unitId: unitId,
  linkUnit: linkUnit,
);

void main() {
  group('lien annonce ↔ lot', () {
    test('la réponse de l’API expose unit_id et les photos', () {
      final json =
          (propertiesFixture('listing_unit_linked')!
                  as Map<String, Object?>)['data']!
              as Map<String, Object?>;
      final listing = Listing.fromJson(json);
      expect(listing.unitId, _unit);
      expect(listing.photos.single.position, 1);
    });

    test('une annonce sans lot garde unit_id nul', () {
      final json =
          (apiFixture('agency/visits/listing_published')!
                  as Map<String, Object?>)['data']!
              as Map<String, Object?>;
      final listing = Listing.fromJson(json);
      expect(listing.unitId, isNull);
      expect(listing.photos, isEmpty);
    });

    test('création : unit_id envoyé quand le lot est lié', () {
      expect(
        _draft(unitId: _unit, linkUnit: true).toJson(creation: true),
        containsPair('unit_id', _unit),
      );
    });

    test('modification : unit_id absent sauf demande, nul pour détacher', () {
      expect(
        _draft(unitId: _unit).toJson(lockVersion: 2).containsKey('unit_id'),
        isFalse,
      );
      final detach = _draft(linkUnit: true).toJson(lockVersion: 2);
      expect(detach.containsKey('unit_id'), isTrue);
      expect(detach['unit_id'], isNull);
    });

    test('un identifiant de lot invalide n’est jamais envoyé', () {
      expect(
        () => _draft(unitId: '../x', linkUnit: true).toJson(creation: true),
        throwsA(anything),
      );
    });

    test('messages français des erreurs 422 du lien', () {
      String text(String code) => ListingErrors.text(
        ApiException(statusCode: 422, message: 'x', code: code),
      );
      expect(
        text(ListingErrors.unitInvalid),
        contains('appartient à une autre agence'),
      );
      expect(
        text(ListingErrors.unitAlreadyListed),
        contains('déjà une annonce active'),
      );
    });
  });
}
