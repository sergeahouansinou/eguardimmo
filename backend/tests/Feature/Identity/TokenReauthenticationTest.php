<?php

declare(strict_types=1);

use App\Modules\Identity\Actions\VerifyIdentityToken;
use App\Modules\Identity\Enums\SocialProvider;
use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication as Reauth;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Security\AccountLockout;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Route;

const URL_PREUVE_JETON = '/api/v1/auth/reauthentication';

beforeEach(function (): void {
    Route::middleware(['api', 'auth:sanctum', 'reauthenticated:two-factor'])->get('/_test/jeton-2fa', fn () => response()->noContent());
    Route::middleware(['api', 'auth:sanctum', 'reauthenticated'])->get('/_test/jeton-souple', fn () => response()->noContent());
    $this->compte = User::factory()->create();
    $this->secret = activerDeuxFacteurs($this->compte);
    $this->jeton = $this->compte->createToken('iPhone', ['mobile'])->plainTextToken;
    $this->prouver = function (array $corps, ?string $jeton = null) {
        app('auth')->forgetGuards();

        return $this->withToken($jeton ?? $this->jeton)->postJson(URL_PREUVE_JETON, $corps);
    };
    $this->appeler = function (string $url, ?string $jeton = null) {
        app('auth')->forgetGuards();

        return $this->withToken($jeton ?? $this->jeton)->getJson($url);
    };
});

it('exige un jeton : 401 sans authentification', function (): void {
    $this->postJson(URL_PREUVE_JETON, ['code' => '123456'])->assertUnauthorized();
});

it('refuse une requête de session : la preuve web passe par sa propre route', function (): void {
    $this->actingAs($this->compte, 'web')->postJson(URL_PREUVE_JETON, ['code' => codeTotp($this->secret)])
        ->assertUnprocessable()->assertJsonPath('code', 'reauthentication_token_required');
});

it('refuse un jeton opérateur', function (): void {
    $operateur = $this->compte->createToken('console', ['operator'])->plainTextToken;

    ($this->prouver)(['code' => codeTotp($this->secret)], $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});

it('refuse l\'écriture sans preuve, l\'accepte après un code TOTP, et rend la fin de la preuve', function (): void {
    ($this->appeler)('/_test/jeton-2fa')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');

    $reponse = ($this->prouver)(['code' => codeTotp($this->secret)])->assertOk()
        ->assertJsonPath('data.method', 'totp')
        ->assertJsonStructure(['data' => ['method', 'confirmed_at', 'expires_at']]);

    expect(CarbonImmutable::parse($reponse->json('data.expires_at'))->diffInSeconds(now(), true))->toBeBetween(595, 605);
    ($this->appeler)('/_test/jeton-2fa')->assertNoContent();
    ($this->appeler)('/_test/jeton-souple')->assertNoContent();
    ($this->appeler)('/api/v1/me/security')->assertOk()->assertJsonPath('data.confirmed_with_code_until', $reponse->json('data.expires_at'));
});

it('accepte un code de secours une seule fois', function (): void {
    ($this->prouver)(['recovery_code' => 'code-secours-1'])->assertOk()->assertJsonPath('data.method', 'recovery_code');
    ($this->appeler)('/_test/jeton-2fa')->assertNoContent();

    ($this->prouver)(['recovery_code' => 'code-secours-1'])->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
});

it('refuse le rejeu d\'un code TOTP déjà consommé', function (): void {
    $code = codeTotp($this->secret);

    ($this->prouver)(['code' => $code])->assertOk();
    ($this->prouver)(['code' => $code])->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
});

it('refuse un code faux sans accorder de preuve', function (): void {
    ($this->prouver)(['code' => '000000'])->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
    ($this->appeler)('/_test/jeton-2fa')->assertForbidden();
});

it('refuse le mot de passe seul quand la double authentification est active', function (): void {
    ($this->prouver)(['password' => 'password'])->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
    ($this->appeler)('/_test/jeton-souple')->assertForbidden();
});

it('valide la forme du corps : champ trop long ou fournisseur sans jeton', function (): void {
    ($this->prouver)(['code' => str_repeat('1', 11)])->assertUnprocessable()->assertJsonValidationErrors('code');
    ($this->prouver)(['provider' => 'google'])->assertUnprocessable()->assertJsonValidationErrors('id_token');
    ($this->prouver)(['provider' => 'inconnu', 'id_token' => 'x', 'nonce' => str_repeat('n', 16)])->assertUnprocessable()->assertJsonValidationErrors('provider');
});

it('expire la preuve après dix minutes : acceptée à 9 min 59, refusée à 10 min 01', function (): void {
    ($this->prouver)(['code' => codeTotp($this->secret)])->assertOk();

    $this->travel(9)->minutes();
    $this->travel(59)->seconds();
    ($this->appeler)('/_test/jeton-2fa')->assertNoContent();

    $this->travel(2)->seconds();
    ($this->appeler)('/_test/jeton-2fa')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
});

it('lie la preuve au jeton : un autre jeton du même compte n\'en profite pas', function (): void {
    $autre = $this->compte->createToken('iPad', ['mobile'])->plainTextToken;
    ($this->prouver)(['code' => codeTotp($this->secret)])->assertOk();

    ($this->appeler)('/_test/jeton-2fa', $autre)->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
});

it('ne reprend pas la preuve d\'une session portée par la même requête', function (): void {
    $this->withSession([Reauth::CLE_2FA => now()->getTimestamp()])
        ->withToken($this->jeton)->getJson('/_test/jeton-2fa')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
});

it('perd la preuve avec le jeton révoqué', function (): void {
    ($this->prouver)(['code' => codeTotp($this->secret)])->assertOk();
    $this->compte->tokens()->delete();

    ($this->appeler)('/_test/jeton-2fa')->assertUnauthorized();
});

it('journalise la preuve avec le jeton et la méthode, sans le code', function (): void {
    $code = codeTotp($this->secret);
    ($this->prouver)(['code' => $code])->assertOk();

    $ligne = AuditLog::query()->where('action', 'auth.reauthentication.succeeded')->sole();
    expect($ligne->actor_user_id)->toBe($this->compte->id)
        ->and($ligne->metadata)->toMatchArray(['channel' => 'mobile', 'method' => 'totp'])
        ->and($ligne->metadata['token_id'])->toBe($this->compte->tokens()->sole()->id)
        ->and(json_encode($ligne->metadata))->not->toContain($code);
});

it('limite le débit par compte : six essais en une minute, le sixième est refusé', function (): void {
    foreach (range(1, 5) as $essai) {
        ($this->prouver)(['code' => '000000'])->assertUnprocessable();
    }

    ($this->prouver)(['code' => codeTotp($this->secret)])->assertTooManyRequests();
});

it('verrouille le compte après des preuves fausses répétées, sans bloquer sa connexion', function (): void {
    foreach (range(1, AccountLockout::ECHECS_MAX_PAR_HEURE) as $essai) {
        if ($essai % 4 === 0) {
            $this->travel(61)->seconds();
        }
        ($this->prouver)(['code' => '000000'])->assertUnprocessable();
    }

    $this->travel(61)->seconds();
    ($this->prouver)(['code' => codeTotp($this->secret)])->assertTooManyRequests();

    app(AccountLockout::class)->ensureNotLocked($this->compte->email);
    expect(true)->toBeTrue();
});

it('accepte le mot de passe d\'un compte sans double authentification, pour la variante souple seulement', function (): void {
    $simple = User::factory()->create();
    $jeton = $simple->createToken('Pixel', ['mobile'])->plainTextToken;

    ($this->prouver)(['password' => 'mauvais'], $jeton)->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
    ($this->prouver)(['password' => 'password'], $jeton)->assertOk()->assertJsonPath('data.method', 'password');

    ($this->appeler)('/_test/jeton-souple', $jeton)->assertNoContent();
    ($this->appeler)('/_test/jeton-2fa', $jeton)->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    expect(TokenReauthenticationProof::METHODE_MOT_DE_PASSE)->toBe('password');
});

it('ne laisse jamais une preuve en cache sans expiration', function (): void {
    ($this->prouver)(['code' => codeTotp($this->secret)])->assertOk();
    $cle = 'identity:token-reauthentication:'.$this->compte->tokens()->sole()->id;

    expect(Cache::get($cle))->toMatchArray(['method' => 'totp']);
    $this->travel(11)->minutes();
    expect(Cache::get($cle))->toBeNull();
});

it('accepte l\'id_token d\'un fournisseur lié pour un compte sans double authentification, une seule fois', function (): void {
    $cle = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
    config(['services.google.mobile_client_ids' => [AUD_GOOGLE]]);
    Http::fake([VerifyIdentityToken::JWKS_GOOGLE => Http::response(jwks($cle))]);
    $simple = User::factory()->create(['password' => null]);
    $simple->socialIdentities()->create(['provider' => SocialProvider::Google, 'subject' => 'g-123']);
    $jeton = $simple->createToken('Pixel', ['mobile'])->plainTextToken;
    $corps = ['provider' => 'google', 'id_token' => idTokenGoogle($cle), 'nonce' => NONCE_MOBILE];

    ($this->prouver)($corps, $jeton)->assertOk()->assertJsonPath('data.method', 'provider');
    ($this->appeler)('/_test/jeton-souple', $jeton)->assertNoContent();
    ($this->appeler)('/_test/jeton-2fa', $jeton)->assertForbidden();
    ($this->prouver)($corps, $jeton)->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
});

it('refuse l\'id_token d\'un fournisseur lié quand la double authentification est active', function (): void {
    $cle = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
    config(['services.google.mobile_client_ids' => [AUD_GOOGLE]]);
    Http::fake([VerifyIdentityToken::JWKS_GOOGLE => Http::response(jwks($cle))]);
    $this->compte->socialIdentities()->create(['provider' => SocialProvider::Google, 'subject' => 'g-123']);

    ($this->prouver)(['provider' => 'google', 'id_token' => idTokenGoogle($cle), 'nonce' => NONCE_MOBILE])
        ->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
    ($this->appeler)('/_test/jeton-souple')->assertForbidden();
});

it('ne laisse pas un jeton volé verrouiller la connexion du titulaire par des mots de passe faux', function (): void {
    $simple = User::factory()->create(['email' => 'titulaire@exemple.fr']);
    $jeton = $simple->createToken('Pixel', ['mobile'])->plainTextToken;

    foreach (range(1, AccountLockout::ECHECS_MAX_PAR_HEURE) as $essai) {
        if ($essai % 4 === 0) {
            $this->travel(61)->seconds();
        }
        ($this->prouver)(['password' => 'mauvais'], $jeton)->assertUnprocessable();
    }

    $this->travel(61)->seconds();
    ($this->prouver)(['password' => 'password'], $jeton)->assertTooManyRequests();

    app(AccountLockout::class)->ensureNotLocked('titulaire@exemple.fr');
    $this->postJson('/api/v1/auth/token', ['email' => 'titulaire@exemple.fr', 'password' => 'password', 'device_name' => 'iPhone'])->assertCreated();
});
