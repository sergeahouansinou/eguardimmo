import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/deep_link_guard.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/notifications/notification_links.dart';
import 'package:eguardimmo/features/ownership_transfer/models/ownership_transfer.dart';
import 'package:eguardimmo/features/ownership_transfer/utils/transfer_labels.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ownership_transfer_backend.dart';

OwnershipTransfer _parse(Map<String, Object?> json) =>
    OwnershipTransfer.fromJson(json['data']! as Map<String, Object?>);

void main() {
  group('liens', () {
    test('le lien de la notification porte l’identifiant du transfert', () {
      expect(
        NotificationLinks.resolve('/transfert-propriete/$transferId'),
        const AppLocation(
          RouteName.ownershipTransfer,
          ResourceArgs(transferId),
        ),
      );
      expect(
        NotificationLinks.resolve('/transfert-propriete'),
        const AppLocation(RouteName.ownershipTransfer),
      );
    });

    test('un identifiant mal formé n’ouvre rien', () {
      expect(NotificationLinks.resolve('/transfert-propriete/abc'), isNull);
      expect(
        DeepLinkGuard.resolve(Uri(path: '/compte/transfert-propriete/../x')),
        isNull,
      );
    });

    test('le lien profond accepte l’identifiant', () {
      expect(
        DeepLinkGuard.resolve(
          Uri(path: '${RouteName.ownershipTransfer}/$transferId'),
        ),
        const AppLocation(
          RouteName.ownershipTransfer,
          ResourceArgs(transferId),
        ),
      );
    });
  });

  group('lecture de la réponse du serveur', () {
    test('lit la réponse réelle', () {
      final transfer = _parse(transferJson(reason: 'Départ'));

      expect(transfer.id, transferId);
      expect(transfer.status, TransferStatus.pending);
      expect(transfer.viewer, TransferViewer.recipient);
      expect(transfer.canRespond, isTrue);
      expect(transfer.organizationName, 'Agence du Port');
      expect(transfer.to.email, 'agnes.rossi@example.net');
      expect(transfer.reason, 'Départ');
      expect(transfer.respondedAt, isNull);
    });

    test('un statut inconnu lève au lieu de passer pour « en attente »', () {
      expect(
        () => _parse(transferJson(status: 'archived')),
        throwsA(isA<FormatException>()),
      );
    });

    test('un champ manquant lève', () {
      final json = transferJson();
      (json['data']! as Map<String, Object?>).remove('expires_at');

      expect(() => _parse(json), throwsA(isA<FormatException>()));
    });
  });

  group('échéance', () {
    OwnershipTransfer at(String expiresAt, {String status = 'pending'}) {
      final json = transferJson(status: status);
      (json['data']! as Map<String, Object?>)['expires_at'] = expiresAt;
      return _parse(json);
    }

    test('en jours, en heures puis en dessous de l’heure', () {
      final now = DateTime.parse('2026-12-22T12:00:00+00:00');

      expect(
        TransferLabels.expiry(at('2026-12-27T12:00:00+00:00'), now: now),
        'dans 5 jours',
      );
      expect(
        TransferLabels.expiry(at('2026-12-23T11:00:00+00:00'), now: now),
        'dans 23 h',
      );
      expect(
        TransferLabels.expiry(at('2026-12-23T12:00:00+00:00'), now: now),
        'dans 1 jour',
      );
      expect(
        TransferLabels.expiry(at('2026-12-22T12:30:00+00:00'), now: now),
        'dans moins d’une heure',
      );
    });

    test('traité ou expiré : plus de compte à rebours', () {
      final now = DateTime.parse('2026-12-22T12:00:00+00:00');

      expect(
        TransferLabels.expiry(
          at('2026-12-27T12:00:00+00:00', status: 'accepted'),
          now: now,
        ),
        'Traité',
      );
      expect(
        TransferLabels.expiry(
          at('2026-12-21T12:00:00+00:00', status: 'expired'),
          now: now,
        ),
        'Expiré',
      );
    });
  });
}
