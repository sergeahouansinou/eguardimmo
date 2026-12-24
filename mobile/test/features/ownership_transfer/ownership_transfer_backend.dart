import 'package:eguardimmo/core/services/api_exception.dart';

import '../../helpers/fakes.dart';

const transferId = '01a29fdc-ad88-7069-8a92-e520fae4123f';
const transferOrganizationId = '01a29fdc-ad01-7017-bf16-580ff4f09365';
final transferNow = DateTime.parse('2026-12-22T22:30:00+00:00');

/// Réponse réelle de `GET /me/ownership-transfers/{id}` (relevée sur le vrai
/// endpoint, heures en UTC), avec les variantes d'état que le serveur produit.
Map<String, Object?> transferJson({
  String status = 'pending',
  String viewer = 'recipient',
  bool? canRespond,
  String? reason,
  String? refusalReason,
  String? respondedAt,
}) => {
  'data': {
    'id': transferId,
    'status': status,
    'viewer': viewer,
    'can_respond': canRespond ?? (status == 'pending' && viewer == 'recipient'),
    'organization': {
      'id': transferOrganizationId,
      'name': 'Agence du Port',
      'logo': null,
      'stats': null,
    },
    'from': {'name': 'Awa Diallo', 'email': 'zoe60@example.org'},
    'to': {'name': 'Marc Chevalier', 'email': 'agnes.rossi@example.net'},
    'reason': reason,
    'refusal_reason': refusalReason,
    'initiated_at': '2026-12-22T22:26:09+00:00',
    'expires_at': '2026-12-29T22:26:09+00:00',
    'responded_at': respondedAt,
  },
};

const transferProblems = TransferProblems();

class const TransferProblems() {
  ApiException notFound() => problem(
    404,
    'ownership_transfer_not_found',
    'Ce transfert n’existe pas ou ne vous concerne pas.',
  );

  ApiException wrongPassword() => problem(
    422,
    'ownership_transfer_password_invalid',
    'Le mot de passe saisi est incorrect.',
  );

  ApiException expired() => problem(
    409,
    'ownership_transfer_expired',
    'Ce transfert a expiré : demandez au titulaire de le relancer.',
  );
}

/// Faux serveur des transferts : le transfert courant, les réponses
/// enregistrées, une panne programmable pour chaque écriture.
class OwnershipTransferBackend({var Map<String, Object?>? current}) {
  Object? acceptFailure;
  Object? refuseFailure;
  Object? readFailure;
  final List<RecordedCall> accepted = [];
  final List<RecordedCall> refused = [];
  final List<RecordedCall> reads = [];

  Object? handle(RecordedCall call) {
    switch ((call.method, call.path)) {
      case ('GET', '/me/ownership-transfers'):
        reads.add(call);
        if (readFailure != null) return readFailure;
        final item = current;
        return {
          'data': item == null ? <Object?>[] : [item['data']],
        };
      case ('GET', '/me/ownership-transfers/$transferId'):
        reads.add(call);
        if (readFailure != null) return readFailure;
        return current ?? transferProblems.notFound();
      case ('POST', '/me/ownership-transfers/$transferId/acceptance'):
        accepted.add(call);
        if (acceptFailure != null) return acceptFailure;
        return current = transferJson(
          status: 'accepted',
          respondedAt: '2026-12-22T22:30:00+00:00',
        );
      case ('POST', '/me/ownership-transfers/$transferId/refusal'):
        refused.add(call);
        if (refuseFailure != null) return refuseFailure;
        final body = call.body! as Map<String, Object?>;
        return current = transferJson(
          status: 'refused',
          refusalReason: body['reason'] as String?,
          respondedAt: '2026-12-22T22:30:00+00:00',
        );
    }
    return null;
  }
}
