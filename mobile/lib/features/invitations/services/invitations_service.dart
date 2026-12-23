import '../../../core/services/api_client.dart';
import '../../../core/utils/path_ids.dart';
import '../models/received_invitation.dart';

class const InvitationsService(final ApiClient _api) {
  static const _path = '/me/invitations';

  Future<InvitationList> list() async =>
      InvitationList.fromBody(await _api.get(_path));

  /// Le consentement n'est envoyé que pour les invitations locataire et
  /// propriétaire ; le code d'appariement, seulement pour la seconde.
  Future<AcceptedInvitation> accept(
    String id, {
    bool consent = false,
    String? code,
  }) async => AcceptedInvitation.fromBody(
    await _api.post(
      '$_path/${PathIds.uuid(id)}/acceptance',
      body: {if (consent) 'consent': true, 'code': ?code},
    ),
  );

  Future<void> refuse(String id) async {
    await _api.post('$_path/${PathIds.uuid(id)}/refusal');
  }

  Future<void> dismiss(String id) async {
    await _api.post('$_path/${PathIds.uuid(id)}/dismissal');
  }
}
