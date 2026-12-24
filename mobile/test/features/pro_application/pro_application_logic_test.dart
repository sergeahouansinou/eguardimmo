import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/account/utils/workspace_labels.dart';
import 'package:eguardimmo/features/pro_application/models/pro_application.dart';
import 'package:eguardimmo/features/pro_application/models/pro_enums.dart';
import 'package:eguardimmo/features/pro_application/services/pro_application_service.dart';
import 'package:eguardimmo/features/pro_application/utils/pro_validation.dart';
import 'package:eguardimmo/features/profiles/models/app_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pro_application_api.dart';

void main() {
  group('ProValidation', () {
    test('SIREN : 9 chiffres et clé de Luhn', () {
      expect(ProValidation.sirenError('732 829 320'), isNull);
      expect(ProValidation.sirenError('73282932'), ProValidation.sirenLength);
      expect(ProValidation.sirenError('732829321'), ProValidation.sirenInvalid);
      expect(ProValidation.sirenError(''), ProValidation.sirenLength);
    });

    test('SIRET : facultatif, préfixé par le SIREN, valide par Luhn', () {
      const siren = '732829320';
      expect(ProValidation.siretError('', siren), isNull);
      expect(ProValidation.siretError('73282932000074', siren), isNull);
      expect(
        ProValidation.siretError('7328293200007', siren),
        ProValidation.siretLength,
      );
      expect(
        ProValidation.siretError('73282932000075', siren),
        ProValidation.siretInvalid,
      );
      expect(
        ProValidation.siretError('35600000000048', siren),
        ProValidation.siretInvalid,
      );
    });

    test('SIRET de La Poste : somme des chiffres multiple de 5', () {
      expect(ProValidation.siretValid('35600000000029'), isTrue);
      expect(ProValidation.siretValid('35600000000030'), isFalse);
    });

    test('téléphone : mobile ou fixe, avec ou sans indicatif', () {
      expect(ProValidation.nationalPhone('06 12 34 56 78'), '612345678');
      expect(ProValidation.nationalPhone('+33 6 12 34 56 78'), '612345678');
      expect(ProValidation.nationalPhone('612345678'), '612345678');
      expect(ProValidation.nationalPhone('0012345678'), isNull);
      expect(ProValidation.nationalPhone('12 34'), isNull);
      expect(ProValidation.nationalPhone(''), isNull);
    });

    test('e-mail, code postal et mise en forme', () {
      expect(ProValidation.emailValid(' contact@agence.fr '), isTrue);
      expect(ProValidation.emailValid('contact@agence'), isFalse);
      expect(ProValidation.postalCodeValid('94450'), isTrue);
      expect(ProValidation.postalCodeValid('9445'), isFalse);
      expect(ProValidation.formatNational('612345678'), '6 12 34 56 78');
      expect(ProValidation.formatSiren('732829320'), '732 829 320');
    });
  });

  group('ProApplication', () {
    Map<String, Object?> data(Map<String, Object?> body) =>
        body['data']! as Map<String, Object?>;

    test('lit une demande en cours telle que l’API la renvoie', () {
      final application = ProApplication.fromJson(data(proApplication()));
      expect(application.isPending, isTrue);
      expect(application.kind, ProKind.agency);
      expect(application.sector, ProSector.realEstate);
      expect(application.phone, '+33612345678');
      expect(application.postalCode, '94450');
      expect(application.documents, {ProDocument.identity, ProDocument.logo});
      expect(application.issues, isEmpty);
      expect(application.organizationId, isNull);
    });

    test('lit une demande rejetée avec ses points à corriger', () {
      final application = ProApplication.fromJson(
        data(proApplication(status: 'rejected', issues: rejectedIssues)),
      );
      expect(application.isRejected, isTrue);
      expect(application.issues.map((issue) => issue.title), [
        'Numéro SIREN non reconnu',
        'Document d’existence illisible',
      ]);
    });

    test(
      'un statut inconnu est une erreur de format, pas un état par défaut',
      () {
        expect(
          () =>
              ProApplication.fromJson(data(proApplication(status: 'archived'))),
          throwsFormatException,
        );
      },
    );
  });

  group('ProApplicationService.current', () {
    test('404 organization_application_not_found : aucune demande', () async {
      final service = ProApplicationService(
        FakeApiClient((_) => proProblems.notFound()),
      );
      expect(await service.current(), isNull);
    });

    test('un autre 404 ou une panne remonte au lieu de passer pour « aucune demande »', () async {
      final other = ProApplicationService(
        FakeApiClient((_) => problem(404, 'not_found', 'Introuvable.')),
      );
      await expectLater(other.current(), throwsA(isA<ApiException>()));
      final down = ProApplicationService(
        FakeApiClient((_) => problem(500, 'server_error', 'Panne.')),
      );
      await expectLater(down.current(), throwsA(isA<ApiException>()));
    });

    test('lit la demande renvoyée', () async {
      final service = ProApplicationService(
        FakeApiClient(
          (_) => proApplication(
            status: 'approved',
            organizationId: proOrganizationId,
          ),
        ),
      );
      final application = await service.current();
      expect(application!.isApproved, isTrue);
      expect(application.organizationId, proOrganizationId);
    });
  });

  group('WorkspaceLabels', () {
    const agency = AppProfile(
      id: 'org:1',
      kind: ProfileKind.agency,
      label: 'Agence Rhône Immo',
      organization: '1',
      role: 'manager',
      address: '12 rue de la République, 94450 Limeil-Brévannes',
    );

    test('ville tirée de l’adresse, rôle d’équipe en étiquette', () {
      expect(WorkspaceLabels.subtitle(agency), 'Limeil-Brévannes');
      expect(WorkspaceLabels.badge(agency), 'Gestionnaire');
      expect(
        WorkspaceLabels.city('94450 Limeil-Brévannes'),
        'Limeil-Brévannes',
      );
      expect(WorkspaceLabels.city(null), isNull);
      expect(WorkspaceLabels.city(''), isNull);
    });

    test(
      'locataire et propriétaire mandant : comptes de baux et de mandats',
      () {
        const tenant = AppProfile(
          id: 'tenant',
          kind: ProfileKind.tenant,
          label: 'Locataire',
          count: 2,
        );
        const owner = AppProfile(
          id: 'owner',
          kind: ProfileKind.owner,
          label: 'Propriétaire',
          count: 1,
        );
        expect(WorkspaceLabels.subtitle(tenant), '2 baux');
        expect(WorkspaceLabels.subtitle(owner), '1 mandat');
        expect(WorkspaceLabels.badge(tenant), 'Locataire');
      },
    );

    test('sans adresse ni compte : libellé générique', () {
      const bare = AppProfile(
        id: 'org:2',
        kind: ProfileKind.agency,
        label: 'X',
        organization: '2',
      );
      expect(WorkspaceLabels.subtitle(bare), 'Espace professionnel');
    });
  });
}
