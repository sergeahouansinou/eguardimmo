import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/recovery/models/recovery_enums.dart';
import 'package:eguardimmo/features/agency/recovery/services/recovery_service.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenancy.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_input.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_party.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_rent.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_summary.dart';
import 'package:eguardimmo/features/agency/tenants/services/tenants_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/agency_people_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

void main() {
  late PeopleApi server;
  late FakeApiClient api;
  late RecoveryService recovery;
  late TenantsService tenants;

  setUp(() {
    server = PeopleApi();
    api = FakeApiClient(server.call);
    recovery = RecoveryService(api);
    tenants = TenantsService(api);
  });

  group('recouvrement', () {
    test('créances : lignes, onglets et tranches de retard', () async {
      final book = await recovery.debts(agencyOrgId, DebtTab.current);
      final row = book.rows.single;
      expect(row.partyName, 'Camille Hernandez');
      expect(row.leaseId, tenantLeaseId);
      expect(row.outstanding.minor, 35000);
      expect(row.daysOverdue, 16);
      expect(row.hasAccount, isTrue);
      expect(row.recoveryCase, isNull);
      expect(book.tabs[DebtTab.current], 1);
      expect(book.summary.total.minor, 35000);
      expect(book.summary.buckets, isNotEmpty);
    });

    test('compte débiteur : baux, créances et chronologie', () async {
      final account = await recovery.debtorAccount(agencyOrgId, tenantId);
      expect(account.inDebt, isTrue);
      expect(account.hasAccount, isTrue);
      final lease = account.leases.single;
      expect(lease.row.leaseReference, 'BL-2026-71891');
      expect(lease.receivables.single.itemId, peopleInstallmentId);
      expect(lease.receivables.single.outstanding.minor, 35000);
      expect(lease.receivables.single.isInvoice, isFalse);
    });

    test('balance âgée : total, tranches et baux', () async {
      final balance = await recovery.agedBalance(agencyOrgId);
      expect(balance.rows.single.partyName, 'Camille Hernandez');
      expect(balance.total.minor, 35000);
      expect(balance.buckets, isNotEmpty);
    });

    test('dossier avec envoi : créances ouvertes, pièces, liens', () async {
      server.caseDetail = apiFixture('agency/people/case_with_bundle');
      final detail = await recovery.recoveryCase(agencyOrgId, recoveryCaseId);
      expect(detail.number, 'RC-2026-0001');
      expect(detail.status, CaseStatus.inPlan);
      expect(detail.openItems, hasLength(1));
      final bundle = await recovery.bundle(agencyOrgId, recoveryBundleId);
      expect(bundle.number, 'EP-2026-0001');
      expect(bundle.pieces.map((p) => p.label), contains('Fiche du bail'));
      expect(bundle.transmissions.map((t) => t.state.name), [
        'active',
        'revoked',
      ]);
    });

    test('diligences : types connus, date et note', () async {
      final acts = await recovery.acts(agencyOrgId, recoveryCaseId);
      expect(acts.single.type, ActType.paymentPlan);
      expect(acts.single.note, isNotEmpty);
    });

    test('relance : clé d’idempotence et résultat par bail', () async {
      final results = await recovery.sendReminders(agencyOrgId, const [
        ReminderTarget(leaseId: tenantLeaseId, partyId: tenantId),
      ], idempotencyKey: 'cle-1');
      expect(results.single.outcome, ReminderOutcome.queued);
      expect(api.calls.last.headers!['Idempotency-Key'], 'cle-1');
    });

    test('transitions de statut : un dossier clos ne bouge plus', () {
      expect(CaseStatus.open.transitions, [
        CaseStatus.inPlan,
        CaseStatus.closed,
        CaseStatus.uncollectible,
      ]);
      expect(CaseStatus.inPlan.transitions, contains(CaseStatus.open));
      expect(CaseStatus.closed.transitions, isEmpty);
      expect(CaseStatus.uncollectible.transitions, isEmpty);
      expect(CaseStatus.closed.isActive, isFalse);
    });

    test('valeur inconnue du serveur : erreur explicite, pas de repli', () {
      expect(() => CaseStatus.parse('archived'), throwsFormatException);
      expect(() => ActType.parse('sms'), throwsFormatException);
      expect(() => ReminderOutcome.parse('sent'), throwsFormatException);
    });

    test(
      'types de diligence saisissables : sans transmission ni révocation',
      () {
        expect(ActType.manualTypes, isNot(contains(ActType.transmission)));
        expect(ActType.manualTypes, isNot(contains(ActType.revocation)));
        expect(ActType.manualTypes, contains(ActType.paymentPlan));
      },
    );

    test('ouverture d’un dossier : corps envoyé', () async {
      final created = await recovery.openCase(
        agencyOrgId,
        leaseId: tenantLeaseId,
        partyId: tenantId,
        selection: const ReceivableSelection(
          installmentIds: [peopleInstallmentId],
          invoiceIds: [],
        ),
      );
      expect(created.number, 'RC-2026-0001');
      expect(api.calls.last.body, {
        'lease_id': tenantLeaseId,
        'debtor_party_id': tenantId,
        'installment_ids': [peopleInstallmentId],
      });
    });
  });

  group('locataires', () {
    test('liste : locataire avec bail, contacts sans bail conservés', () async {
      final debts = await recovery.debtorsByParty(agencyOrgId);
      final list = await tenants.list(agencyOrgId, debts);
      expect(list.map((t) => t.name), contains('Camille Hernandez'));
      final camille = list.firstWhere((t) => t.id == tenantId);
      expect(camille.state, TenantState.running);
      expect(camille.inDebt, isTrue);
      expect(camille.debt!.minor, 35000);
      expect(camille.daysOverdue, 16);
      expect(
        list.where((t) => t.state == TenantState.noLease),
        hasLength(list.length - 1),
      );
    });

    test('catégories de contact : une requête par catégorie', () async {
      await tenants.list(agencyOrgId, const {});
      final categories = api.calls.where(
        (c) => c.path.endsWith('/parties') && c.query?['category'] != null,
      );
      expect(categories, hasLength(7));
    });

    test('fiche : coordonnées, pièces masquées, comptes', () async {
      final profile = await tenants.profile(agencyOrgId, tenantId);
      expect(profile.displayName, 'Camille Hernandez');
      expect(profile.kind, PartyKind.person);
      expect(profile.lockVersion, isA<int>());
      expect(profile.primary(ContactType.email)!.value, contains('@'));
    });

    test('baux : lignes, parties et solde', () async {
      final lines = await tenants.tenancies(agencyOrgId, tenantId);
      expect(lines.single.role, LeaseRole.tenant);
      expect(lines.single.isLive, isTrue);
      final parties = await tenants.leaseParties(agencyOrgId, tenantLeaseId);
      expect(parties.any((p) => p.partyId == tenantId), isTrue);
      final balance = await tenants.leaseBalance(agencyOrgId, tenantLeaseId);
      expect(balance.unpaidCount, isA<int>());
    });

    test('échéances, paiements et documents', () async {
      final installments = await tenants.installments(
        agencyOrgId,
        tenantLeaseId,
      );
      expect(installments.first.id, peopleInstallmentId);
      expect(installments.first.status, InstallmentStatus.partiallyPaid);
      expect(installments.first.isOverdue, isTrue);
      expect(
        tenants.noticePath(agencyOrgId, peopleInstallmentId),
        '/org/$agencyOrgId/rent/installments/$peopleInstallmentId/notice/download',
      );
      final payments = await tenants.payments(agencyOrgId, tenantLeaseId);
      expect(payments, isNotEmpty);
    });

    test('accès locataire : état lu tel que renvoyé', () async {
      final access = await tenants.access(agencyOrgId, tenantId);
      expect(access.status, TenantAccessStatus.linked);
    });

    test(
      'création : un seul envoi, pays de l’agence, doublon relayé',
      () async {
        server.script['POST /parties'] = [
          apiProblem('agency/people/problem_party_duplicate', status: 409),
        ];
        const input = TenantInput(
          kind: PartyKind.person,
          lastName: 'Hernandez',
          firstName: 'Camille',
          email: 'camille@example.test',
          addressLine1: '12 rue des Lilas',
          postalCode: '75011',
          city: 'Paris',
          idScheme: IdentifierScheme.nationalId,
          idNumber: '12AB34567',
        );
        await expectLater(
          tenants.create(agencyOrgId, input),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 409),
          ),
        );
        final id = await tenants.create(
          agencyOrgId,
          input,
          allowDuplicate: true,
        );
        expect(id, tenantId);
        final body = api.calls.last.body! as Map<String, Object?>;
        expect(body['allow_duplicate'], isTrue);
        expect((body['address']! as Map<String, Object?>)['country'], 'FR');
        expect(body['identifiers'], [
          {'scheme': 'national_id', 'country': 'FR', 'value': '12AB34567'},
        ]);
      },
    );

    test(
      'commissaires de justice : filtre par catégorie, e-mail requis',
      () async {
        final bailiffs = await tenants.bailiffs(agencyOrgId);
        expect(bailiffs.single.id, bailiffId);
        expect(bailiffs.single.email, isNotNull);
      },
    );

    test('archivage : appel dédié', () async {
      await tenants.setArchived(agencyOrgId, tenantId, archived: true);
      expect(api.calls.last.method, 'POST');
      expect(api.calls.last.path, endsWith('/parties/$tenantId/archive'));
      await tenants.setArchived(agencyOrgId, tenantId, archived: false);
      expect(api.calls.last.method, 'DELETE');
    });
  });
}
