<?php

declare(strict_types=1);

namespace Tests\Feature\Payments;

use Illuminate\Support\Str;
use RuntimeException;
use Stripe\ApiRequestor;
use Stripe\HttpClient\ClientInterface;
use Stripe\Util\CaseInsensitiveArray;

/**
 * Stripe sans réseau : le SDK réel envoie ses requêtes à ce client, qui les enregistre et rend les réponses mises en file (objets de la
 * référence de l'API, tests/Fixtures/Stripe). Un appel non prévu fait échouer le test.
 */
final class StripeContext implements ClientInterface
{
    public const string SECRET = 'whsec_test_eguardimmo';

    public const string ACCOUNT = 'acct_1Nv0FGQ9RKHgCVdK';

    public const string INTENT = 'pi_3MtwBwLkdIwHu7ix28a3tqPa';

    /** @var list<array{method: string, path: string, headers: array<string, string>, params: array<string, mixed>}> */
    public array $requests = [];

    /** @var array<string, list<array{0: int, 1: array<string, mixed>}>> */
    private array $reponses = [];

    public static function install(): self
    {
        $client = new self;
        ApiRequestor::setHttpClient($client);
        config([
            'payments.gateway' => 'stripe',
            'payments.providers.stripe.secret_key' => 'sk_test_factice',
            'payments.providers.stripe.publishable_key' => 'pk_test_eguardimmo',
            'payments.providers.stripe.webhook_secret' => self::SECRET,
        ]);

        return $client;
    }

    public static function uninstall(): void
    {
        ApiRequestor::setHttpClient(null);
    }

    /**
     * @param  array<string, mixed>  $remplacements
     * @return array<string, mixed>
     */
    public static function fixture(string $nom, array $remplacements = []): array
    {
        $objet = json_decode((string) file_get_contents(base_path("tests/Fixtures/Stripe/{$nom}.json")), true, 512, JSON_THROW_ON_ERROR);

        return array_replace($objet, $remplacements);
    }

    /**
     * Intention réussie telle que la rend `retrieve` avec `expand[]=latest_charge.balance_transaction`.
     *
     * @return array<string, mixed>
     */
    public static function succeededIntent(int $montant = 65000): array
    {
        return self::fixture('payment_intent', [
            'status' => 'succeeded',
            'amount_received' => $montant,
            'client_secret' => null,
            'latest_charge' => self::fixture('charge', ['balance_transaction' => self::fixture('balance_transaction')]),
        ]);
    }

    /**
     * @param  array<string, mixed>  $objet
     * @return array<string, mixed>
     */
    public static function event(string $type, array $objet, ?string $compte = self::ACCOUNT): array
    {
        return [
            'id' => 'evt_'.Str::random(24),
            'object' => 'event',
            ...($compte === null ? [] : ['account' => $compte]),
            'api_version' => '2026-11-18.endive',
            'created' => time(),
            'data' => ['object' => $objet],
            'livemode' => false,
            'pending_webhooks' => 1,
            'request' => ['id' => null, 'idempotency_key' => null],
            'type' => $type,
        ];
    }

    public static function signature(string $corps, string $secret = self::SECRET, ?int $horodatage = null): string
    {
        $t = $horodatage ?? time();

        return "t={$t},v1=".hash_hmac('sha256', "{$t}.{$corps}", $secret);
    }

    /**
     * @param  array<string, mixed>  $corps
     */
    public function on(string $method, string $path, array $corps, int $statut = 200): self
    {
        $this->reponses[strtoupper($method).' '.$path][] = [$statut, $corps];

        return $this;
    }

    /**
     * @param  array<string, mixed>  $corps
     */
    public function only(string $method, string $path, array $corps, int $statut = 200): self
    {
        $this->reponses[strtoupper($method).' '.$path] = [[$statut, $corps]];

        return $this;
    }

    /**
     * @return list<array{method: string, path: string, headers: array<string, string>, params: array<string, mixed>}>
     */
    public function calls(string $method, string $path): array
    {
        return array_values(array_filter($this->requests, fn (array $r): bool => $r['method'] === strtoupper($method) && $r['path'] === $path));
    }

    /**
     * @param  string  $method
     * @param  string  $absUrl
     * @param  list<string>  $headers
     * @param  array<string, mixed>  $params
     * @param  bool  $hasFile
     * @param  'v1'|'v2'  $apiMode
     * @param  int|null  $maxNetworkRetries
     * @return array{0: string, 1: int, 2: CaseInsensitiveArray}
     */
    public function request($method, $absUrl, $headers, $params, $hasFile, $apiMode = 'v1', $maxNetworkRetries = null)
    {
        $chemin = (string) parse_url($absUrl, PHP_URL_PATH);
        $cle = strtoupper($method).' '.$chemin;
        $entetes = [];

        foreach ($headers as $ligne) {
            [$nom, $valeur] = array_map(trim(...), explode(':', $ligne, 2));
            $entetes[$nom] = $valeur;
        }

        $this->requests[] = ['method' => strtoupper($method), 'path' => $chemin, 'headers' => $entetes, 'params' => $params];
        $file = $this->reponses[$cle] ?? throw new RuntimeException("Appel Stripe inattendu : {$cle}");
        [$statut, $corps] = count($file) > 1 ? array_shift($this->reponses[$cle]) : $file[0];

        return [(string) json_encode($corps), $statut, new CaseInsensitiveArray(['request-id' => 'req_test'])];
    }
}
