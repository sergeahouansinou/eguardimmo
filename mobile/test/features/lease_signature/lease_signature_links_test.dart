import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/deep_link_guard.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/notifications/notification_links.dart';
import 'package:flutter_test/flutter_test.dart';

import 'signature_backend.dart';

void main() {
  test('lien de notification avec identifiant : écran de signature ciblé', () {
    final target = NotificationLinks.resolve('/signature-bail/$signatureId');
    expect(target?.name, RouteName.leaseSignature);
    expect((target?.arguments as ResourceArgs?)?.id, signatureId);
  });

  test('lien de notification sans identifiant : plus ancien en attente', () {
    final target = NotificationLinks.resolve('/signature-bail');
    expect(target?.name, RouteName.leaseSignature);
    expect(target?.arguments, isNull);
  });

  test('lien profond avec identifiant valide accepté, invalide refusé', () {
    final ok = DeepLinkGuard.resolve(
      Uri(path: '${RouteName.leaseSignature}/$signatureId'),
    );
    expect(ok?.name, RouteName.leaseSignature);
    expect((ok?.arguments as ResourceArgs?)?.id, signatureId);
    expect(
      DeepLinkGuard.resolve(Uri(path: '${RouteName.leaseSignature}/../x')),
      isNull,
    );
  });
}
