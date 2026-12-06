import 'package:eguardimmo/core/security/payment_redirect_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = PaymentRedirectPolicy({'pay.fake.invalid'});

  test('page du prestataire déclaré en HTTPS acceptée', () {
    expect(
      policy.allows(Uri.parse('https://pay.fake.invalid/checkout/1')),
      isTrue,
    );
    expect(policy.allows(Uri.parse('https://PAY.fake.invalid:443/c')), isTrue);
  });

  test('tout autre lien est refusé', () {
    for (final url in [
      'http://pay.fake.invalid/checkout/1',
      'https://evil.example/checkout/1',
      'https://pay.fake.invalid.evil.example/c',
      'https://pay.fake.invalid@evil.example/c',
      'https://user@pay.fake.invalid/c',
      'https://pay.fake.invalid:8443/c',
      'javascript:alert(1)',
    ]) {
      expect(policy.allows(Uri.parse(url)), isFalse, reason: url);
    }
  });

  test('aucun hôte déclaré : rien ne s’ouvre', () {
    expect(
      const PaymentRedirectPolicy({})
          .allows(Uri.parse('https://pay.fake.invalid/c')),
      isFalse,
    );
  });
}
