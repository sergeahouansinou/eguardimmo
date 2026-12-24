import '../../../core/state/async_view_model.dart';
import '../models/received_invitation.dart';
import '../services/invitations_service.dart';

/// Maquette 33 : « Mes invitations ». Les écritures laissent remonter
/// l'ApiException ; l'écran dit la raison et recharge quand la liste est
/// périmée (404 : déjà traitée, 409 : expirée).
class InvitationsViewModel(final InvitationsService _service, {super.logger})
    extends AsyncViewModel<InvitationList> {
  final Set<String> _busy = {};

  bool isBusy(String id) => _busy.contains(id);

  @override
  Future<InvitationList> fetch() => _service.list();

  @override
  void resetForKeyChange() => _busy.clear();

  Future<AcceptedInvitation> accept(
    ReceivedInvitation invitation, {
    String? code,
  }) => _write(
    invitation.id,
    () => _service.accept(
      invitation.id,
      consent: invitation.kind != InvitationKind.team,
      code: code,
    ),
  );

  Future<void> refuse(ReceivedInvitation invitation) =>
      _write(invitation.id, () => _service.refuse(invitation.id));

  Future<void> dismiss(ReceivedInvitation invitation) =>
      _write(invitation.id, () => _service.dismiss(invitation.id));

  Future<T> _write<T>(String id, Future<T> Function() action) async {
    if (!_busy.add(id)) throw StateError('Écriture déjà en cours');
    notifySafely();
    try {
      final result = await action();
      final current = state.dataOrNull;
      if (current != null) replaceData(current.without(id));
      return result;
    } finally {
      _busy.remove(id);
      notifySafely();
    }
  }
}
