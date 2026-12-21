import 'dart:typed_data';

import 'package:eguardimmo/features/agency/properties/models/catalog_models.dart';
import 'package:eguardimmo/features/agency/properties/models/catalog_tag.dart';
import 'package:eguardimmo/features/agency/properties/models/country_catalog.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:eguardimmo/features/agency/properties/models/occupancy.dart';
import 'package:eguardimmo/features/agency/properties/models/ownership.dart';
import 'package:eguardimmo/features/agency/properties/models/property.dart';
import 'package:eguardimmo/features/agency/properties/models/property_address.dart';
import 'package:eguardimmo/features/agency/properties/models/property_contact.dart';
import 'package:eguardimmo/features/agency/properties/models/unit.dart';
import 'package:eguardimmo/features/agency/properties/models/unit_characteristics.dart';
import 'package:eguardimmo/features/agency/properties/models/unit_photo.dart';
import 'package:eguardimmo/features/agency/properties/viewmodels/unit_photos_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'properties_api.dart';

Map<String, Object?> _object(String name) =>
    propertiesFixture(name)! as Map<String, Object?>;

List<Map<String, Object?>> _list(String name) => [
  for (final entry in _object(name)['data']! as List<Object?>)
    entry! as Map<String, Object?>,
];

Map<String, Object?> _data(String name) =>
    _object(name)['data']! as Map<String, Object?>;

void main() {
  group('biens', () {
    test('liste : trois biens dont un archivé', () {
      final properties = [
        for (final json in _list('properties')) PropertySummary.fromJson(json),
      ];
      expect(properties.map((p) => p.name), [
        'Résidence Roy',
        'Villa des Pins',
        'Ancien entrepôt',
      ]);
      expect(properties.map((p) => p.isArchived), [false, false, true]);
      expect(properties.last.address.postalCode, '');
      expect(properties.last.address.countryName, 'Bénin');
      expect(properties.first.type, PropertyType.building);
      expect(properties.first.address.oneLine, '12 rue des Lilas, 69003 Lyon');
    });

    test('détail : champs personnalisés, étiquettes et version', () {
      final detail = PropertyDetail.fromJson(_data('property_roy'));
      expect(detail.lockVersion, 3);
      expect(detail.customFields['syndic_ref'], 'SY-204');
      expect(detail.tags.single.name, 'Centre-ville');
    });

    test('type de bien inconnu : erreur franche', () {
      final json = {..._data('property_roy'), 'type': 'castle'};
      expect(() => PropertyDetail.fromJson(json), throwsFormatException);
    });

    test('brouillon : création sans version, modification avec version', () {
      const draft = PropertyDraft(
        name: '  Résidence Roy ',
        type: PropertyType.building,
        address: PropertyAddress(
          line1: ' 12 rue des Lilas ',
          line2: '  ',
          postalCode: '',
          city: 'Lyon',
          country: 'FR',
        ),
        customFields: {'floors_count': 5},
        tagIds: ['t1'],
      );
      final body = draft.createBody();
      expect(body['name'], 'Résidence Roy');
      expect((body['address']! as Map)['line2'], isNull);
      expect((body['address']! as Map)['postal_code'], isNull);
      expect(body.containsKey('lock_version'), isFalse);
      expect(draft.updateBody(3)['lock_version'], 3);
    });

    test('pays : sans code postal au Bénin, obligatoire en France', () {
      expect(CountryCatalog.postalCodeOptional('BJ'), isTrue);
      expect(CountryCatalog.postalCodeOptional('FR'), isFalse);
      expect(CountryCatalog.nameOf('FR'), 'France');
      expect(CountryCatalog.defaultCode, 'BJ');
    });
  });

  group('lots', () {
    test('liste : type, surface en centièmes, couverture', () {
      final units = [
        for (final json in _list('units')) UnitSummary.fromJson(json),
      ];
      final a1 = units.first;
      expect(a1.reference, 'A-1');
      expect(a1.surfaceHundredths, 6850);
      expect(a1.coverPhotoId, photo1);
      expect(a1.type.sense, UnitSense.residential);
      expect(a1.title, 'Résidence Roy · A-1');
      expect(units[2].isAnnex, isTrue);
      expect(units.last.isArchived, isTrue);
    });

    test('arbre : les annexes à plat avec leur profondeur', () {
      final tree = UnitNode.fromJson(_data('unit_tree_a1'));
      final flat = tree.flattenedAnnexes();
      expect(flat.single.$1.reference, 'P-1');
      expect(flat.single.$2, 1);
    });

    test('caractéristiques lisibles selon le sens du type', () {
      final unit = UnitDetail.fromJson(_data('unit_a1')).summary;
      final readable = UnitCharacteristics.readable(
        unit.type.sense,
        unit.characteristics,
      );
      expect(readable, contains(('Pièces', '3')));
      expect(readable, contains(('Balcon', 'Oui')));
      expect(readable, contains(('Mode de chauffage', 'collectif')));
    });

    test(
      'brouillon de lot : parent et type envoyés seulement s’ils changent',
      () {
        const draft = UnitDraft(
          propertyId: propertyRoy,
          parentUnitId: null,
          unitTypeTermId: 'type-1',
          reference: ' A-1 ',
          floor: 0,
          surfaceHundredths: 6850,
          characteristics: {'rooms': 3},
          customFields: {},
          tagIds: [],
        );
        expect(draft.createBody()['reference'], 'A-1');
        expect(draft.createBody()['surface_hundredths'], 6850);
        final unchanged = draft.updateBody(
          lockVersion: 4,
          originalParentId: null,
          originalTypeId: 'type-1',
        );
        expect(unchanged.containsKey('parent_unit_id'), isFalse);
        expect(unchanged.containsKey('unit_type_term_id'), isFalse);
        expect(unchanged['lock_version'], 4);
        final moved = draft.updateBody(
          lockVersion: 4,
          originalParentId: unitA2,
          originalTypeId: 'autre',
        );
        expect(moved.containsKey('parent_unit_id'), isTrue);
        expect(moved['parent_unit_id'], isNull);
        expect(moved['unit_type_term_id'], 'type-1');
      },
    );
  });

  group('occupation, propriété, contacts, photos', () {
    test('occupation : lot loué avec locataire, lot libre', () {
      final entries = [
        for (final json in _list('occupancy')) Occupancy.fromJson(json),
      ];
      expect(entries.first.label, 'Loué');
      expect(entries.first.lease?.tenantNames, 'Awa Diallo');
      expect(entries.first.lease?.phase, OccupancyPhase.running);
      expect(entries[1].label, 'Libre');
      expect(entries[1].lease, isNull);
    });

    test('propriété : part en points de base lue sans flottant', () {
      final ownership = Ownership.fromJson(_list('ownerships_a1').single);
      expect(ownership.shareBp, 10000);
      expect(ownership.shareText, '100 %');
      expect(Ownership.sharePercent(3333), '33,33 %');
      expect(Ownership.sharePercent(5050), '50,5 %');
      expect(ownership.isOpen, isTrue);
      expect(ownership.nature, OwnershipNature.full);
    });

    test('contact de bien : catégorie et rattachement', () {
      final contact = PropertyContact.fromJson(
        _list('property_contacts').single,
      );
      expect(contact.category?.label, 'Syndic');
      expect(contact.scope, 'Tout le bien');
      expect(contact.partyName, 'Cabinet Syndic Lyon');
    });

    test('photos : couverture et position', () {
      final photos = [
        for (final json in _list('photos_a1')) UnitPhoto.fromJson(json),
      ];
      expect(photos.first.isCover, isTrue);
      expect(photos.last.caption, isNull);
      expect(UnitPhoto.maxPerUnit, 12);
    });

    test('catalogue : libellé français, champs de type select', () {
      final terms = [
        for (final json in _list('terms_unit_type')) CatalogTerm.fromJson(json),
      ];
      expect(terms.first.label, 'Appartement');
      expect(terms.first.semanticKey, 'residential');
      final fields = [
        for (final json in _list('custom_fields_unit'))
          CustomFieldDefinition.fromJson(json),
      ];
      expect(fields.single.type, CustomFieldType.select);
      expect(fields.single.optionLabel('sud'), 'Sud');
      final tags = [
        for (final json in _list('tags')) CatalogTag.fromJson(json),
      ];
      expect(tags.map((t) => t.name), ['Centre-ville', 'Rénové']);
    });
  });

  group('photo : contrôle sur l’appareil', () {
    test('PNG valide : accepté', () {
      expect(UnitPhotosViewModel.check(pngHeader(), existing: 0), isNull);
    });

    test('format inconnu : refusé', () {
      final text = Uint8List.fromList('pas une image'.codeUnits);
      expect(
        UnitPhotosViewModel.check(text, existing: 0),
        contains('JPEG, PNG et WebP'),
      );
    });

    test('plus de 8 Mo : refusé', () {
      final header = pngHeader();
      final big = Uint8List(UnitPhoto.maxBytes + 1)..setAll(0, header);
      expect(UnitPhotosViewModel.check(big, existing: 0), contains('8 Mo'));
    });

    test('douze photos déjà : refusé', () {
      expect(
        UnitPhotosViewModel.check(pngHeader(), existing: 12),
        contains('12 photos'),
      );
    });
  });
}
