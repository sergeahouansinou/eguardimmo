import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_choices.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_permissions.dart';
import 'package:eguardimmo/features/agency/money/charges/common/services/charges_choices_service.dart';
import 'package:eguardimmo/features/agency/money/charges/common/viewmodels/charges_choices_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/models/money_access.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';

void main() {
  group('droits', () {
    test('sans droits lus : tout est refusé à l’affichage', () {
      const permissions = ChargesPermissions();
      expect(permissions.write, isFalse);
      expect(permissions.approve, isFalse);
      expect(permissions.export, isFalse);
      expect(ChargesPermissions.of(null).issue, isFalse);
    });

    test('lus dans la matrice des rôles', () {
      final access = MoneyAccess({
        MoneyDomain.charges: MoneyLevel.write,
        MoneyDomain.chargesThirdParty: MoneyLevel.writeTwoFactor,
        MoneyDomain.chargesIssue: MoneyLevel.read,
      });
      final permissions = ChargesPermissions.of(access);
      expect(permissions.write, isTrue);
      expect(permissions.approve, isTrue);
      expect(permissions.export, isTrue);
      expect(permissions.issue, isFalse);
    });
  });

  group('énumérations du serveur', () {
    test('clés connues lues, clé inconnue refusée', () {
      expect(
        ExpenseSettlement.parse('own_funds_advance'),
        ExpenseSettlement.ownFundsAdvance,
      );
      expect(ExpenseState.parse('to_approve'), ExpenseState.toApprove);
      expect(() => ExpenseSettlement.parse('crypto'), throwsFormatException);
      expect(() => ExerciseStatus.parse('?'), throwsFormatException);
    });

    test('règlements sur fonds de tiers et pièce obligatoire', () {
      final thirdParty = [
        for (final s in ExpenseSettlement.values)
          if (s.movesThirdPartyFunds) s,
      ];
      expect(thirdParty, [
        ExpenseSettlement.trust,
        ExpenseSettlement.ownFundsAdvance,
      ]);
      final needsDocument = [
        for (final s in ExpenseSettlement.values)
          if (s.needsDocument) s,
      ];
      expect(needsDocument, [
        ExpenseSettlement.trust,
        ExpenseSettlement.paidByOwner,
        ExpenseSettlement.none,
      ]);
    });
  });

  group('choix communs', () {
    test('devise du serveur, biens triés, termes lisibles', () async {
      final api = FakeApiClient(ChargesApi().call);
      final viewModel = ChargesChoicesViewModel(
        ChargesChoicesService(api),
        agencyOrgId,
      );
      await viewModel.load();
      final choices = viewModel.state.dataOrNull!;
      expect(choices.currency, 'EUR');
      expect(choices.properties, isNotEmpty);
      expect(
        choices.categoryLabel('01a1ef81-7700-7000-8000-000000000001'),
        'Eau',
      );
      expect(choices.rubricLabel('heating'), 'Chauffage');
      expect(choices.rubricLabel('inconnue'), 'inconnue');
      expect(choices.propertyName('absent'), 'Bien');
    });

    test('lots d’un bien : lus une seule fois', () async {
      final api = FakeApiClient(ChargesApi().call);
      final viewModel = ChargesChoicesViewModel(
        ChargesChoicesService(api),
        agencyOrgId,
      );
      final first = await viewModel.unitsOf(propertyId);
      final second = await viewModel.unitsOf(propertyId);
      expect(first, hasLength(2));
      expect(second, same(first));
      expect(api.calls.where((c) => c.path.endsWith('/units')), hasLength(1));
    });

    test('panne : échec explicite, jamais des choix vides', () async {
      final server = ChargesApi();
      server.script['GET /properties'] = [
        problem(503, 'unavailable', 'Service indisponible.'),
      ];
      final api = FakeApiClient(server.call);
      final viewModel = ChargesChoicesViewModel(
        ChargesChoicesService(api),
        agencyOrgId,
      );
      await viewModel.load();
      expect(viewModel.state, isA<Failed<ChargesChoices>>());
    });
  });
}
