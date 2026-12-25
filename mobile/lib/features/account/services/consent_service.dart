import 'package:shared_preferences/shared_preferences.dart';

import '../../notifications/models/notification_preferences.dart';
import '../../notifications/services/notifications_service.dart';
import '../models/consents.dart';

/// Consentement marketing : réglage serveur `account.marketing` sur le canal
/// e-mail (audité côté API). Mesure d'audience et annonces personnalisées : le
/// serveur n'a pas encore de réglage, le choix reste sur l'appareil (clés
/// par compte, l'identifiant interne seul).
class const ConsentService(
  final NotificationsService _notifications, {
  required final String? Function() _accountId,
}) {
  static const marketingType = 'account.marketing';
  static const _audienceKey = 'consent.audience';
  static const _personalizedKey = 'consent.personalized';

  Future<Consents> read() async {
    final account = _accountId();
    final preferences = await _notifications.preferences();
    final store = await SharedPreferences.getInstance();
    bool? marketing;
    for (final type in preferences.types) {
      if (type.type == marketingType) {
        marketing = type.setting(NotificationChannel.email)?.enabled;
      }
    }
    return Consents(
      marketing: marketing,
      audience: _stored(store, _audienceKey, account),
      personalized: _stored(store, _personalizedKey, account),
    );
  }

  Future<void> save(ConsentKind kind, bool value) async {
    switch (kind) {
      case ConsentKind.marketing:
        await _notifications.savePreferences([
          PreferenceChange(
            type: marketingType,
            channel: NotificationChannel.email,
            enabled: value,
          ),
        ]);
      case ConsentKind.audience:
        await _store(_audienceKey, value);
      case ConsentKind.personalized:
        await _store(_personalizedKey, value);
    }
  }

  static bool _stored(SharedPreferences store, String key, String? account) =>
      account != null && (store.getBool('$key.$account') ?? false);

  Future<void> _store(String key, bool value) async {
    final account = _accountId();
    if (account == null) {
      throw StateError('Consentement sans compte connecté');
    }
    await (await SharedPreferences.getInstance()).setBool(
      '$key.$account',
      value,
    );
  }
}
