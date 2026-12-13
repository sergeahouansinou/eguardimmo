import 'package:flutter_stripe/flutter_stripe.dart';

import 'app_logger.dart';

class const PaymentSheetRequest({
  required final String clientSecret,
  required final String publishableKey,
  required final String account,
});

sealed class const PaymentSheetOutcome();

class const PaymentSheetCompleted() extends PaymentSheetOutcome;

class const PaymentSheetCanceled() extends PaymentSheetOutcome;

class const PaymentSheetFailed() extends PaymentSheetOutcome;

/// Fenêtre de paiement du prestataire : la carte ou l'IBAN sont saisis dans
/// le SDK Stripe, jamais dans l'application, sur le compte de l'organisation.
class const PaymentSheet({final AppLogger logger = const AppLogger()}) {
  static const merchantName = 'eGuardImmo';

  /// Doit rester égal au schéma déclaré dans ios/Runner/Info.plist.
  static const urlScheme = 'serge.ahouansinou.eguardimmo';
  static const returnUrl = '$urlScheme://stripe-redirect';

  Future<PaymentSheetOutcome> present(PaymentSheetRequest request) async {
    try {
      Stripe.publishableKey = request.publishableKey;
      Stripe.stripeAccountId = request.account;
      Stripe.urlScheme = urlScheme;
      await Stripe.instance.applySettings();
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: request.clientSecret,
          merchantDisplayName: merchantName,
          allowsDelayedPaymentMethods: true,
          returnURL: returnUrl,
        ),
      );
      await Stripe.instance.presentPaymentSheet();
      return const PaymentSheetCompleted();
    } on StripeException catch (error) {
      if (error.error.code == FailureCode.Canceled) {
        return const PaymentSheetCanceled();
      }
      logger.error(
        'Fenêtre de paiement en échec : ${error.error.code.name}',
        error: error.error.message,
      );
      return const PaymentSheetFailed();
    } on Exception catch (error, stack) {
      logger.error(
        'Fenêtre de paiement inutilisable',
        error: error,
        stack: stack,
      );
      return const PaymentSheetFailed();
    }
  }
}
