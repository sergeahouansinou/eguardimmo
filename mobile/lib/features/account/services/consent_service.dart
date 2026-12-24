import 'package:shared_preferences/shared_preferences.dart';

import '../../notifications/models/notification_preferences.dart';
import '../../notifications/services/notifications_service.dart';
import '../models/consents.dart';

/// Consentement marketing : réglage serveur `account.marketing` sur le canal
/// e-mail (audité côté API). Mesure d'audience et annonces personnalisées : le
/// serveur n'a pas encore de réglage, le choix reste sur l'appareil (clés
/// sans donnée personnelle).
class const ConsentService(final NotificationsService _notifications) {
  static const marketingType = 'account.marketing';
  static const _audienceKey = 'consent.audience';
  static const _personalizedKey = 'consent.personalized';

  Future<Consents> read() async {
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
      audience: store.getBool(_audienceKey) ?? false,
      personalized: store.getBool(_personalizedKey) ?? false,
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
        await (await SharedPreferences.getInstance()).setBool(
          _audienceKey,
          value,
        );
      case ConsentKind.personalized:
        await (await SharedPreferences.getInstance()).setBool(
          _personalizedKey,
          value,
        );
    }
  }
}
