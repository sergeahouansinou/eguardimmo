import 'package:flutter/widgets.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../../tenant/models/online_payment.dart';

extension PaymentStatusStyle on OnlinePaymentStatus {
  String get shortLabel => switch (this) {
    OnlinePaymentStatus.succeeded => 'Réussi',
    OnlinePaymentStatus.processing => 'En cours',
    OnlinePaymentStatus.pending => 'En attente',
    OnlinePaymentStatus.failed => 'Échoué',
    OnlinePaymentStatus.cancelled => 'Annulé',
    OnlinePaymentStatus.expired => 'Expiré',
  };

  PlancheTone get tone => switch (this) {
    OnlinePaymentStatus.succeeded => PlancheTone.ok,
    OnlinePaymentStatus.processing => PlancheTone.info,
    OnlinePaymentStatus.pending => PlancheTone.warning,
    OnlinePaymentStatus.failed => PlancheTone.danger,
    OnlinePaymentStatus.cancelled ||
    OnlinePaymentStatus.expired => PlancheTone.neutral,
  };

  IconData get icon => switch (this) {
    OnlinePaymentStatus.succeeded => PlancheIcons.checkmarkCircle,
    OnlinePaymentStatus.processing => PlancheIcons.arrow2Circlepath,
    OnlinePaymentStatus.pending ||
    OnlinePaymentStatus.expired => PlancheIcons.clock,
    OnlinePaymentStatus.failed => PlancheIcons.exclamationmarkCircle,
    OnlinePaymentStatus.cancelled => PlancheIcons.xmarkCircle,
  };
}
