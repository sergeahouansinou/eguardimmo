import 'package:eguardimmo/features/agency/places/models/address_text_parser.dart';
import 'package:eguardimmo/features/agency/places/models/place_draft.dart';
import 'package:eguardimmo/features/agency/places/models/place_models.dart';
import 'package:eguardimmo/features/agency/places/models/place_suggestion.dart';
import 'package:eguardimmo/features/agency/properties/models/property.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

List<PropertySummary> _places() {
  final json = apiObject('agency/properties/properties');
  return [
    for (final item in json['data']! as List<Object?>)
      PropertySummary.fromJson(item! as Map<String, Object?>),
  ];
}

void main() {
  group('AddressTextParser', () {
    const base = PlaceDraft(country: 'FR');

    test('découpe rue, code postal et ville', () {
      final draft = AddressTextParser.parse(
        '12 rue de Bellevue, 94470 Boissy-Saint-Léger',
        base,
      )!;
      expect(draft.line1, '12 rue de Bellevue');
      expect(draft.postalCode, '94470');
      expect(draft.city, 'Boissy-Saint-Léger');
    });

    test('un nom en première ligne devient le nom de la place', () {
      final draft = AddressTextParser.parse(
        'Résidence Les Palmiers\n12 rue de Bellevue\n94470 Boissy-Saint-Léger',
        base,
      )!;
      expect(draft.name, 'Résidence Les Palmiers');
      expect(draft.line1, '12 rue de Bellevue');
    });

    test('ne vide jamais un champ déjà rempli', () {
      final draft = AddressTextParser.parse(
        '94470 Boissy-Saint-Léger',
        base.copyWith(name: 'Mon site', line1: '3 allée des Tilleuls'),
      )!;
      expect(draft.name, 'Mon site');
      expect(draft.line1, '3 allée des Tilleuls');
      expect(draft.city, 'Boissy-Saint-Léger');
    });

    test('texte vide : rien de reconnu', () {
      expect(AddressTextParser.parse('  \n ', base), isNull);
    });
  });

  group('PlaceDraft', () {
    test('liste les champs requis manquants', () {
      const draft = PlaceDraft(country: 'FR');
      expect(draft.problems.keys, [
        'name',
        'address.line1',
        'address.postal_code',
        'address.city',
      ]);
      expect(draft.missingCount, 4);
    });

    test('le code postal est facultatif dans un pays sans code postal', () {
      final keys = const PlaceDraft(country: 'BJ').problems.keys;
      expect(keys.contains('address.postal_code'), isFalse);
    });
  });

  group('PlacesFilter', () {
    test('par défaut : actifs seulement', () {
      final shown = const PlacesFilter().apply(_places());
      expect(shown.map((p) => p.name), ['Résidence Roy', 'Villa des Pins']);
    });

    test('archivés, ville, type et recherche sans accent', () {
      final places = _places();
      expect(
        const PlacesFilter(status: PlaceStatusFilter.archived)
            .apply(places)
            .single
            .name,
        'Ancien entrepôt',
      );
      expect(
        const PlacesFilter(city: 'Lyon').apply(places).single.name,
        'Résidence Roy',
      );
      expect(
        const PlacesFilter(type: PropertyType.house).apply(places).single.name,
        'Villa des Pins',
      );
      expect(
        const PlacesFilter(query: 'sainte-foy').apply(places).single.name,
        'Villa des Pins',
      );
    });

    test('villes triées sans doublon', () {
      expect(citiesOf(_places()), ['Cotonou', 'Lyon', 'Sainte-Foy-lès-Lyon']);
    });
  });

  group('PlaceSuggestion', () {
    test('moins de deux caractères : aucune suggestion', () {
      expect(PlaceSuggestion.search(_places(), 'l'), isEmpty);
    });

    test('ville sans accent ou code postal en préfixe', () {
      expect(
        PlaceSuggestion.search(_places(), 'sainte').single.city,
        'Sainte-Foy-lès-Lyon',
      );
      expect(PlaceSuggestion.search(_places(), '691').length, 1);
      expect(PlaceSuggestion.search(_places(), 'zzz'), isEmpty);
    });
  });
}
