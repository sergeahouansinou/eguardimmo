import 'package:eguardimmo/core/services/api_exception.dart';

import '../../helpers/fakes.dart';

const teamId = '0199aaaa-0001-7ccc-8ddd-eeeeeeeeee01';
const ownerId = '0199aaaa-0002-7ccc-8ddd-eeeeeeeeee02';
const tenantId = '0199aaaa-0003-7ccc-8ddd-eeeeeeeeee03';

final pumpNow = DateTime.utc(2026, 11, 15, 12);

/// Réponse réelle de `GET /api/v1/me/invitations` (ReceivedInvitationResource
/// et meta de ListReceivedInvitationsController).
Map<String, Object?> invitation({
  required String id,
  required String kind,
  String organization = 'Agence Mandat Sud',
  String? invitedBy = 'Cédric Kirk',
  String? role,
  String scope = 'Tous les biens',
  String? message,
  String expiresAt = '2026-11-21T12:00:00+00:00',
  bool expired = false,
  bool requiresTwoFactor = false,
}) => {
  'id': id,
  'kind': kind,
  'organization': {'name': organization},
  'invited_by': invitedBy,
  'role': role,
  'scope': scope,
  'message': message,
  'expires_at': expiresAt,
  'expired': expired,
  'requires_two_factor': requiresTwoFactor,
};

Map<String, Object?> teamInvitation({bool requiresTwoFactor = false}) =>
    invitation(
      id: teamId,
      kind: 'team',
      role: 'manager',
      message: 'Bienvenue, vous gérez le secteur Boissy-Saint-Léger.',
      requiresTwoFactor: requiresTwoFactor,
    );

Map<String, Object?> ownerInvitation() => invitation(
  id: ownerId,
  kind: 'owner',
  organization: 'Bois Fleuri',
  invitedBy: 'Ariane Euri',
  role: 'holder',
  scope: 'Les biens de votre mandat',
  expiresAt: '2026-11-17T12:00:00+00:00',
);

Map<String, Object?> tenantInvitation({bool expired = true}) => invitation(
  id: tenantId,
  kind: 'tenant',
  organization: 'UNS Immobilier',
  invitedBy: 'Célestin Houdo',
  scope: 'Votre dossier de location',
  expiresAt: expired
      ? '2026-11-10T12:00:00+00:00'
      : '2026-11-18T12:00:00+00:00',
  expired: expired,
);

Map<String, Object?> invitationList(
  List<Map<String, Object?>> items, {
  bool twoFactorEnabled = false,
}) => {
  'data': items,
  'meta': {'two_factor_enabled': twoFactorEnabled},
};

/// Faux serveur des invitations reçues : liste modifiable, écritures
/// enregistrées, échec programmable par action.
class InvitationsBackend(
  List<Map<String, Object?>> items, {
  var bool twoFactor = false,
}) {
  final List<Map<String, Object?>> _items = [...items];
  final List<RecordedCall> writes = [];
  final Map<String, ApiException> failures = {};
  int reads = 0;

  static final _action = RegExp(r'^/me/invitations/([^/]+)/(\w+)$');

  Object? handle(RecordedCall call) {
    if (call.method == 'GET' && call.path == '/me/invitations') {
      reads++;
      final failure = failures['list'];
      if (failure != null) return failure;
      return invitationList(_items, twoFactorEnabled: twoFactor);
    }
    final match = _action.firstMatch(call.path);
    if (call.method != 'POST' || match == null) return null;
    writes.add(call);
    final id = match.group(1)!;
    final action = match.group(2)!;
    final failure = failures[action];
    if (failure != null) {
      failures.remove(action);
      return failure;
    }
    final item = _items.firstWhere((entry) => entry['id'] == id);
    _items.remove(item);
    if (action == 'acceptance') {
      return {
        'data': {
          'kind': item['kind'],
          'organization_id': '0199bbbb-0000-7000-8000-0000000000aa',
          'role': item['role'],
        },
      };
    }
    return null;
  }
}
