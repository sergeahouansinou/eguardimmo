import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'campaigns_harness.dart';

const draftId = '0193f200-0000-7000-8000-000000000001';
const scheduledId = '0193f200-0000-7000-8000-000000000002';
const sentId = '0193f200-0000-7000-8000-000000000003';
const createdId = '0193f200-0000-7000-8000-000000000005';
const attachmentId = '0193f300-0000-7000-8000-000000000001';
const buildingId = '0193f100-0000-7000-8000-000000000001';

Map<String, Object?> _proof() => {
  'data': {
    'method': 'totp',
    'confirmed_at': '2026-11-15T12:00:00+00:00',
    'expires_at': '2026-11-15T12:10:00+00:00',
  },
};

/// Serveur de diffusions simulé : les drapeaux pilotent les refus, les
/// réponses sont les fixtures du contrat.
class CampaignsBackend({
  final String role = 'manager',
  final String audiences = 'campaigns/audiences',
}) {
  bool proven = false;
  bool plan = true;
  bool twoFactor = true;
  bool scheduleTooSoon = false;
  bool conflictOnce = false;
  bool withAttachment = false;
  Map<String, List<String>> createErrors = const {};
  String listFixture = 'campaigns/list';
  String detailFixture = 'campaigns/draft';
  final List<RecordedCall> log = [];

  Object? handle(RecordedCall call) {
    log.add(call);
    if (call.method == 'POST' && call.path == '/auth/reauthentication') {
      proven = true;
      return _proof();
    }
    final path = call.path;
    if (!path.startsWith(campaignsPath)) return null;
    final rest = path.substring(campaignsPath.length);
    final key = (call.method, rest);
    if (role == 'accountant') {
      return problem(
        403,
        'role_forbidden',
        'Votre rôle ne permet pas cette action.',
      );
    }
    switch (key) {
      case ('GET', ''):
        if (call.query?['cursor'] != null) {
          return apiFixture('campaigns/list_page2');
        }
        return switch (call.query?['status']) {
          'draft' => apiFixture('campaigns/list_drafts'),
          _ => apiFixture(listFixture),
        };
      case ('GET', '/audiences'):
        return apiFixture(audiences);
      case ('GET', '/$draftId'):
        return withAttachment
            ? apiFixture('campaigns/with_attachment')
            : apiFixture(detailFixture);
      case ('GET', '/$scheduledId'):
        return apiFixture('campaigns/scheduled');
      case ('GET', '/$sentId'):
        return apiFixture('campaigns/sent_detail');
      case ('GET', '/$createdId'):
        return apiFixture('campaigns/created');
      case ('POST', ''):
        if (!plan) return _notInPlan();
        if (createErrors.isNotEmpty) {
          return problem(
            422,
            'validation_failed',
            createErrors.values.first.first,
            fieldErrors: createErrors,
          );
        }
        return apiFixture('campaigns/created');
      case ('PATCH', '/$draftId'):
        if (conflictOnce) {
          conflictOnce = false;
          detailFixture = 'campaigns/updated';
          return problem(
            409,
            'campaign_version_conflict',
            'Cette diffusion a été modifiée par quelqu’un d’autre.',
          );
        }
        return apiFixture('campaigns/updated');
      case ('POST', '/test'):
        return apiFixture('campaigns/test_sent');
      case ('POST', '/$draftId/send'):
        return _guarded(() => apiFixture('campaigns/sending'));
      case ('POST', '/$draftId/schedule'):
        return _guarded(
          () => scheduleTooSoon
              ? problem(
                  422,
                  'campaign_schedule_invalid',
                  'La programmation doit être au moins 15 minutes dans le futur.',
                )
              : apiFixture('campaigns/scheduled_now'),
        );
      case ('POST', '/$scheduledId/cancel'):
        return apiFixture('campaigns/cancelled');
      case ('POST', '/$draftId/attachments'):
        withAttachment = true;
        return apiFixture('campaigns/attachment');
      case ('DELETE', '/$draftId/attachments/$attachmentId'):
        withAttachment = false;
        return null;
    }
    return null;
  }

  Object? _guarded(Object? Function() answer) {
    if (!twoFactor) {
      return problem(
        403,
        'two_factor_required',
        'La double authentification est requise.',
      );
    }
    if (!proven) {
      return problem(
        403,
        'reauthentication_required',
        'Confirmez votre identité pour continuer.',
      );
    }
    return answer();
  }

  Object? _notInPlan() => problem(
    403,
    'feature_not_in_plan',
    'Cette fonction n’est pas incluse dans votre formule.',
  );
}
