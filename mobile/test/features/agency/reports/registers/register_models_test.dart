import 'package:eguardimmo/features/agency/reports/models/register_contact.dart';
import 'package:eguardimmo/features/agency/reports/models/register_document.dart';
import 'package:eguardimmo/features/agency/reports/models/register_insurance.dart';
import 'package:eguardimmo/features/agency/reports/models/register_notice.dart';
import 'package:eguardimmo/features/agency/reports/models/register_page.dart';
import 'package:flutter_test/flutter_test.dart';

import 'register_api.dart';

void main() {
  test('annuaire : contacts, catégories, caution et biens suivis', () {
    final page = RegisterPage.parse(
      registersFixture('contacts'),
      'contacts',
      RegisterContact.fromJson,
    );
    expect(page.items, hasLength(3));
    expect(page.meta.total, 3);
    expect(page.meta.hasMore, isFalse);
    final plumber = page.items.first;
    expect(plumber.kind, RegisterContactKind.company);
    expect(plumber.hasSemantic('craftsman'), isTrue);
    expect(plumber.propertiesText, 'Résidence des Palmiers');
    expect(page.items[1].categoriesText, 'Syndic · Autre');
    expect(page.items[1].propertiesText, '2 biens suivis');
    final guarantor = page.items.last;
    expect(guarantor.isGuarantor, isTrue);
    expect(guarantor.categoriesText, 'Caution');
    expect(guarantor.phone, '+22996000222');
    expect(guarantor.email, isNull);
    expect(guarantor.propertiesText, 'Aucun bien suivi');
  });

  test('assurances : états, locataires, adresse et rappels', () {
    final page = RegisterPage.parse(
      registersFixture('insurances'),
      'assurances',
      RegisterInsurance.fromJson,
    );
    expect(page.items.map((i) => i.state), [
      RegisterInsuranceState.conforming,
      RegisterInsuranceState.expiring,
      RegisterInsuranceState.missing,
    ]);
    final expiring = page.items[1];
    expect(expiring.tenantsText, 'Mariam Sanni, Yves Sanni');
    expect(expiring.pendingSubmission, isTrue);
    expect(expiring.endsOn, DateTime(2027, 1, 10));
    expect(expiring.remindAvailableOn, DateTime(2026, 12, 25));
    expect(expiring.lastRemindedAt, isNotNull);
    expect(
      expiring.address?.oneLine,
      '12 avenue de la Marina, Bâtiment B, 01 BP 100 Cotonou',
    );
    final missing = page.items.last;
    expect(missing.tenantsText, 'Aucun locataire');
    expect(missing.rejected, isTrue);
    expect(missing.endsOn, isNull);
    expect(missing.insurer, isNull);
  });

  test('synthèse des assurances', () {
    final summary = RegisterInsuranceSummary.fromJson(
      (registersObject('insurance_summary'))['data']! as Map<String, Object?>,
    );
    expect(summary.total, 4);
    expect(summary.conforming, 1);
    expect(summary.missing, 1);
    expect(summary.expiring, 1);
    expect(summary.toProcess, 3);
    expect(summary.pendingSubmissions, 1);
  });

  test('préavis : demande du locataire, préavis enregistré, bail sans lot', () {
    final page = RegisterPage.parse(
      registersFixture('notices'),
      'préavis',
      RegisterNotice.fromJson,
    );
    final current = page.items[0];
    expect(current.state, RegisterNoticeState.inProgress);
    expect(current.isRequest, isFalse);
    expect(current.mandant?.displayName, 'Société Immobilière Hounkpatin');
    expect(current.reasonText, 'Job transfer');
    expect(current.givenByText, 'Le locataire');
    expect(current.noticeMonths, 3);
    final request = page.items[1];
    expect(request.state, RegisterNoticeState.toValidate);
    expect(request.isRequest, isTrue);
    expect(request.submittedBy, 'Mariam Sanni');
    expect(request.mandant, isNull);
    final done = page.items[2];
    expect(done.unitReference, isNull);
    expect(done.address, isNull);
    expect(done.givenByText, 'Le bailleur');
    expect(done.reasonText, isNull);
    expect(done.exitInspection?.performedOn, DateTime(2026, 9));
    expect(done.exitInspection?.publishedOn, DateTime(2026, 9, 3));
  });

  test('documents : fichier, rattachement, partages et analyse', () {
    final page = RegisterPage.parse(
      registersFixture('documents'),
      'documents',
      RegisterDocument.fromJson,
    );
    final lease = page.items.first;
    expect(lease.kind, RegisterDocumentKind.lease);
    expect(lease.fileName, 'bail-a12.pdf');
    expect(lease.sizeBytes, 482133);
    expect(lease.scanStatus, RegisterScanStatus.clean);
    expect(lease.subjectText, 'Bail · BAIL-2026-001');
    expect(lease.sharing?.text, 'Mandant');
    expect(lease.archived, isFalse);
    final photo = page.items.last;
    expect(photo.subjectText, 'Aucun rattachement');
    expect(photo.sharing?.text, 'Interne');
    expect(photo.scanStatus, RegisterScanStatus.pending);
    expect(photo.description, isNull);
  });

  test('document sans partage lisible (rôle comptable) : sharing nul', () {
    final page = registersObject('documents');
    final first = {
      ...(page['data']! as List<Object?>).first! as Map<String, Object?>,
      'sharing': null,
    };
    expect(RegisterDocument.fromJson(first).sharing, isNull);
  });

  test('valeur d’énumération inconnue : échec visible, pas de défaut muet', () {
    final page = registersObject('insurances');
    final row = {
      ...(page['data']! as List<Object?>).first! as Map<String, Object?>,
      'state': 'inconnu',
    };
    expect(() => RegisterInsurance.fromJson(row), throwsFormatException);
  });
}
