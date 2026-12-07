<?php

declare(strict_types=1);

namespace App\Modules\Payments\Support;

use InvalidArgumentException;
use RuntimeException;

/**
 * Garde de démarrage du module : une valeur inconnue lève une exception, jamais un repli ; en production, ni passerelle simulée, ni secret
 * de webhook simulé, ni page de retour hors HTTPS.
 */
final class PaymentsBoot
{
    public const array PASSERELLES = ['none', 'fake', 'stripe'];

    public static function assertBootable(mixed $passerelle, bool $production, mixed $secretSimule, mixed $urlRetour): void
    {
        if (! is_string($passerelle) || ! in_array($passerelle, self::PASSERELLES, true)) {
            throw new InvalidArgumentException('PAYMENTS_GATEWAY doit valoir none, fake ou stripe.');
        }

        if (! $production) {
            return;
        }

        if ($passerelle === 'fake') {
            throw new RuntimeException('En production, PAYMENTS_GATEWAY ne peut pas valoir fake : le PSP simulé n\'encaisse rien.');
        }

        if (is_string($secretSimule) && $secretSimule !== '') {
            throw new RuntimeException('En production, PAYMENTS_FAKE_WEBHOOK_SECRET doit rester vide.');
        }

        if (! is_string($urlRetour) || ! str_starts_with($urlRetour, 'https://')) {
            throw new RuntimeException('En production, PAYMENTS_RETURN_URL doit commencer par https://.');
        }
    }

    /**
     * Passerelle Stripe : les trois clés présentes, au bon format et du même mode (test ou réel), jamais un mélange ; en production, clés
     * live et retours d'inscription en HTTPS.
     *
     * @param  array<string, mixed>  $stripe
     */
    public static function assertStripe(array $stripe, bool $production): void
    {
        $secrete = $stripe['secret_key'] ?? null;
        $publique = $stripe['publishable_key'] ?? null;
        $webhook = $stripe['webhook_secret'] ?? null;

        if (! is_string($secrete) || preg_match('/^(sk|rk)_(test|live)_[A-Za-z0-9]+$/', $secrete, $modeSecret) !== 1) {
            throw new RuntimeException('PAYMENTS_STRIPE_SECRET_KEY doit être une clé Stripe sk_test_, sk_live_, rk_test_ ou rk_live_.');
        }

        if (! is_string($publique) || preg_match('/^pk_(test|live)_[A-Za-z0-9]+$/', $publique, $modePublic) !== 1) {
            throw new RuntimeException('PAYMENTS_STRIPE_PUBLISHABLE_KEY doit être une clé Stripe pk_test_ ou pk_live_.');
        }

        if ($modeSecret[2] !== $modePublic[1]) {
            throw new RuntimeException('Les clés Stripe secrète et publiable doivent être du même mode (test ou réel).');
        }

        if ($production && $modeSecret[2] !== 'live') {
            throw new RuntimeException('En production, les clés Stripe doivent être des clés live : une clé de test n\'encaisse rien.');
        }

        if (! is_string($webhook) || ! str_starts_with($webhook, 'whsec_')) {
            throw new RuntimeException('PAYMENTS_STRIPE_WEBHOOK_SECRET doit être un secret de signature whsec_.');
        }

        foreach (['onboarding_return_url' => 'PAYMENTS_STRIPE_ONBOARDING_RETURN_URL', 'onboarding_refresh_url' => 'PAYMENTS_STRIPE_ONBOARDING_REFRESH_URL'] as $cle => $variable) {
            $url = $stripe[$cle] ?? null;

            if (! is_string($url) || ! str_starts_with($url, $production ? 'https://' : 'http')) {
                throw new RuntimeException($variable.($production ? ' doit commencer par https:// en production.' : ' doit être une adresse http(s).'));
            }
        }
    }
}
