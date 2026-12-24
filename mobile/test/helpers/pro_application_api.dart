import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';

import 'fakes.dart';

const proApplicationId = '01a29f99-f7c9-72b8-9a48-7b2e9d479ebd';
const proOrganizationId = '0193d2a0-0000-7000-8000-0000000000aa';

/// Réponse réelle de `GET /organization-applications/current` (relevée sur le
/// vrai endpoint, heures en UTC).
Map<String, Object?> proApplication({
  String status = 'pending',
  String kind = 'agency',
  List<Map<String, String>> issues = const [],
  String? reviewedAt,
  String? organizationId,
  String? trialEndsAt,
  Map<String, bool>? documents,
}) => {
  'data': {
    'id': proApplicationId,
    'status': status,
    'kind': kind,
    'first_name': 'Koffi',
    'last_name': 'Adjovi',
    'name': 'Agence Mandat Sud',
    'email': 'contact@mandat-sud.test',
    'sector': 'real_estate',
    'sector_other': null,
    'country': 'FR',
    'siren': '732829320',
    'siret': '73282932000074',
    'phone': '+33612345678',
    'address': {
      'line1': '12 rue de la République',
      'postal_code': '94450',
      'city': 'Limeil-Brévannes',
    },
    'professional_card_number': null,
    'vat_regime': 'normal',
    'documents':
        documents ??
        {
          'identity_document': true,
          'identity_photo': false,
          'logo': true,
          'registration_document': false,
        },
    'issues': issues,
    'submitted_at': '2026-11-22T12:41:17+00:00',
    'reviewed_at': reviewedAt,
    'organization_id': organizationId,
    'trial_ends_at': trialEndsAt,
  },
};

const rejectedIssues = [
  {
    'title': 'Numéro SIREN non reconnu',
    'detail': 'Le SIREN saisi ne correspond pas au nom de l’agence.',
  },
  {
    'title': 'Document d’existence illisible',
    'detail': 'Renvoyez un Kbis ou des statuts nets (image ou PDF).',
  },
];

const proProblems = ProProblems();

class const ProProblems() {
  Object notFound() => problem(
    404,
    'organization_application_not_found',
    'Vous n’avez aucune demande d’espace professionnel correspondante.',
  );

  Object alreadyOpen() => problem(
    409,
    'organization_application_already_open',
    'Une demande d’espace professionnel est déjà en cours ou à corriger sur votre compte.',
  );

  Object invalid(Map<String, List<String>> fieldErrors) => problem(
    422,
    'validation_failed',
    'Certaines informations sont invalides.',
    fieldErrors: fieldErrors,
  );
}

/// Faux serveur des demandes Pro : la demande courante, les dépôts et renvois
/// enregistrés, une panne d'envoi programmable.
class ProApplicationBackend({var Map<String, Object?>? current}) {
  Object? submitFailure;
  final List<RecordedCall> submissions = [];
  final List<RecordedCall> resubmissions = [];

  FormData form(RecordedCall call) => call.body! as FormData;

  Map<String, String> fields(RecordedCall call) => {
    for (final field in form(call).fields) field.key: field.value,
  };

  Object? handle(RecordedCall call) {
    switch ((call.method, call.path)) {
      case ('GET', '/organization-applications/current'):
        return current ?? proProblems.notFound();
      case ('POST', '/organization-applications'):
        submissions.add(call);
        if (submitFailure != null) return submitFailure;
        return current = proApplication();
      case (
        'POST',
        '/organization-applications/$proApplicationId/resubmission',
      ):
        resubmissions.add(call);
        if (submitFailure != null) return submitFailure;
        return current = proApplication();
    }
    return null;
  }
}

PickedAttachment pdfPiece([String name = 'cni.pdf']) => (
  bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]),
  name: name,
  mimeType: 'application/pdf',
);

PickedAttachment tooBigPiece() => (
  bytes: Uint8List(5 * 1024 * 1024 + 1),
  name: 'scan.pdf',
  mimeType: 'application/pdf',
);
