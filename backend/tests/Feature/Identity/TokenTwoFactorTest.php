<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\TwoFactorChangedNotification;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Laravel\Fortify\Fortify;

beforeEach(function (): void {
    Notification::fake();
    $this->compte = User::factory()->create();
    $this->jeton = $this->compte->createToken('iPhone', ['mobile']);
    $this->appeler = function (string $methode, string $url, array $corps = [], ?string $jeton = null) {
        app('auth')->forgetGuards();

        return $this->withToken($jeton ?? $this->jeton->plainTextToken)->json($methode, '/api/v1'.$url, $corps);
    };
    $this->prouver = fn (array $corps = ['password' => 'password'], ?string $jeton = null) => ($this->appeler)('POST', '/auth/reauthentication', $corps, $jeton)->assertOk();
    $this->demarrer = fn (?string $jeton = null): string => (string) ($this->appeler)('POST', '/me/two-factor', [], $jeton)->assertOk()->json('data.secret');
    $this->secretDuCompte = fn (): string => (string) Fortify::currentEncrypter()->decrypt((string) $this->compte->fresh()->two_factor_secret);
});

dataset('routes de gestion du second facteur par jeton', [
    'démarrage' => ['POST', '/me/two-factor'],
    'confirmation' => ['POST', '/me/two-factor/confirmation'],
    'désactivation' => ['DELETE', '/me/two-factor'],
    'codes de secours' => ['POST', '/me/two-factor/recovery-codes'],
]);

it('refuse sans jeton : 401', function (string $methode, string $url): void {
    $this->json($methode, '/api/v1'.$url)->assertUnauthorized();
})->with('routes de gestion du second facteur par jeton');

it('refuse un jeton opérateur sur chaque route', function (string $methode, string $url): void {
    activerDeuxFacteurs($this->compte);
    $operateur = $this->compte->createToken('console', ['operator'])->plainTextToken;

    ($this->appeler)($methode, $url, ['code' => '123456'], $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
})->with('routes de gestion du second facteur par jeton');

it('refuse à un opérateur actif, même avec un jeton mobile : son second facteur se gère sur le serveur', function (): void {
    $this->compte->operator()->create(['granted_at' => now()])->roles()->create(['role' => 'admin', 'granted_at' => now()]);
    ($this->prouver)();

    ($this->appeler)('POST', '/me/two-factor')->assertForbidden()->assertJsonPath('code', 'operator_two_factor_server_only');
    expect($this->compte->fresh()->two_factor_secret)->toBeNull();
});

it('exige une preuve de réauthentification pour démarrer l\'activation', function (): void {
    ($this->appeler)('POST', '/me/two-factor')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
});

it('démarre l\'activation : secret, URI otpauth, QR et fin de validité, sans rien écrire sur le compte', function (): void {
    ($this->prouver)();

    $reponse = ($this->appeler)('POST', '/me/two-factor')->assertOk()
        ->assertJsonStructure(['data' => ['secret', 'otpauth_uri', 'qr_svg', 'expires_at']]);

    expect($reponse->json('data.otpauth_uri'))->toStartWith('otpauth://totp/')->toContain($reponse->json('data.secret'))
        ->and($reponse->json('data.qr_svg'))->toContain('<svg')
        ->and(abs(now()->diffInSeconds($reponse->json('data.expires_at'), false) - 600))->toBeLessThan(5)
        ->and($this->compte->fresh()->two_factor_secret)->toBeNull()
        ->and(DB::table('audit_logs')->where('action', 'auth.two_factor.setup_started')->count())->toBe(1)
        ->and((string) DB::table('audit_logs')->where('action', 'auth.two_factor.setup_started')->value('metadata'))->not->toContain($reponse->json('data.secret'));

    ($this->appeler)('GET', '/me/security')->assertOk()->assertJsonPath('data.two_factor.pending', true)
        ->assertJsonPath('data.two_factor.pending_expires_at', $reponse->json('data.expires_at'));
});

it('active la double authentification : codes de secours une seule fois, autres jetons et sessions révoqués, jeton courant gardé et prouvé', function (): void {
    $autre = $this->compte->createToken('iPad', ['mobile']);
    DB::table('sessions')->insert(['id' => 'autre-session', 'user_id' => $this->compte->id, 'payload' => 'x', 'last_activity' => now()->getTimestamp()]);
    ($this->prouver)();
    $secret = ($this->demarrer)();

    $reponse = ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secret)])->assertOk()->assertJsonCount(8, 'data.recovery_codes');
    $codes = $reponse->json('data.recovery_codes');
    $compte = $this->compte->fresh();

    expect($compte->hasConfirmedTwoFactor())->toBeTrue()
        ->and($compte->recoveryCodes())->toBe($codes)
        ->and(($this->secretDuCompte)())->toBe($secret)
        ->and(DB::table('users')->where('id', $compte->id)->value('two_factor_recovery_codes'))->not->toContain($codes[0])
        ->and($compte->tokens()->pluck('id')->all())->toBe([$this->jeton->accessToken->id])
        ->and(DB::table('sessions')->where('id', 'autre-session')->exists())->toBeFalse();

    $audit = AuditLog::query()->where('action', 'auth.two_factor.enabled')->sole();
    expect($audit->actor_user_id)->toBe($compte->id)
        ->and($audit->metadata)->toMatchArray(['channel' => 'mobile', 'token_id' => $this->jeton->accessToken->id])
        ->and(json_encode($audit->metadata))->not->toContain($secret)->not->toContain($codes[0]);
    Notification::assertSentTo($compte, TwoFactorChangedNotification::class, fn (TwoFactorChangedNotification $n): bool => $n->enabled && ! $n->replaced);

    ($this->appeler)('GET', '/me')->assertOk();
    ($this->appeler)('GET', '/me', [], $autre->plainTextToken)->assertUnauthorized();
    ($this->appeler)('GET', '/me/security')->assertOk()
        ->assertJsonPath('data.two_factor.enabled', true)
        ->assertJsonPath('data.two_factor.pending', false)
        ->assertJsonPath('data.two_factor.backup_codes_remaining', 8)
        ->assertJsonPath('data.confirmed_with_code_until', fn ($fin): bool => is_string($fin));
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secret)])->assertConflict()->assertJsonPath('code', 'two_factor_setup_expired');
});

it('refuse le rejeu du code de confirmation comme preuve dans les 150 secondes', function (): void {
    ($this->prouver)();
    $secret = ($this->demarrer)();
    $code = codeTotp($secret);
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => $code])->assertOk();

    $autre = $this->compte->createToken('iPad', ['mobile'])->plainTextToken;
    ($this->appeler)('POST', '/auth/reauthentication', ['code' => $code], $autre)->assertUnprocessable()->assertJsonPath('code', 'reauthentication_invalid');
});

it('refuse un code déjà consommé sur ce compte', function (): void {
    ($this->prouver)();
    $secret = ($this->demarrer)();
    $code = codeTotp($secret);
    Cache::put('identity:totp-utilise:'.$this->compte->id.':'.hash('sha256', $code), true, 150);

    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => $code])->assertUnprocessable()->assertJsonPath('code', 'two_factor_code_invalid');
    expect($this->compte->fresh()->hasConfirmedTwoFactor())->toBeFalse();
});

it('valide la forme du code et refuse un code faux sans activer', function (): void {
    ($this->prouver)();
    ($this->demarrer)();

    ($this->appeler)('POST', '/me/two-factor/confirmation', [])->assertUnprocessable()->assertJsonValidationErrors('code');
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => 'abcdef'])->assertUnprocessable()->assertJsonValidationErrors('code');
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => '000000'])->assertUnprocessable()->assertJsonPath('code', 'two_factor_code_invalid');

    expect($this->compte->fresh()->hasConfirmedTwoFactor())->toBeFalse()
        ->and(DB::table('audit_logs')->where('action', 'auth.two_factor.failed')->count())->toBe(1);
});

it('détruit le secret en attente après cinq codes faux : il faut en demander un neuf', function (): void {
    ($this->prouver)();
    $secret = ($this->demarrer)();

    foreach (range(1, 5) as $essai) {
        ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => '000000'])->assertUnprocessable();
    }

    $this->travel(61)->seconds();
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secret)])->assertConflict()->assertJsonPath('code', 'two_factor_setup_expired');
    ($this->appeler)('GET', '/me/security')->assertJsonPath('data.two_factor.pending', false);
});

it('limite le débit de la confirmation : six essais en une minute, le sixième est refusé', function (): void {
    ($this->prouver)();
    ($this->demarrer)();

    foreach (range(1, 5) as $essai) {
        ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => '000000'])->assertUnprocessable();
    }

    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => '000000'])->assertTooManyRequests();
});

it('expire le secret en attente au bout de dix minutes', function (): void {
    ($this->prouver)();
    $secret = ($this->demarrer)();

    $this->travel(11)->minutes();
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secret)])->assertConflict()->assertJsonPath('code', 'two_factor_setup_expired');
});

it('rappeler le démarrage régénère un secret neuf pour ce jeton : l\'ancien ne confirme plus', function (): void {
    ($this->prouver)();
    $premier = ($this->demarrer)();
    $second = ($this->demarrer)();

    expect($second)->not->toBe($premier);
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($premier)])->assertUnprocessable()->assertJsonPath('code', 'two_factor_code_invalid');
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($second)])->assertOk();
});

it('ne réutilise ni ne divulgue le secret en attente d\'un autre jeton', function (): void {
    $autre = $this->compte->createToken('iPad', ['mobile'])->plainTextToken;
    ($this->prouver)();
    ($this->prouver)(['password' => 'password'], $autre);
    $secretIphone = ($this->demarrer)();

    ($this->appeler)('GET', '/me/security', [], $autre)->assertJsonPath('data.two_factor.pending', false)->assertJsonMissingPath('data.two_factor.secret');
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secretIphone)], $autre)->assertConflict()->assertJsonPath('code', 'two_factor_setup_expired');

    $secretIpad = ($this->demarrer)($autre);
    expect($secretIpad)->not->toBe($secretIphone);

    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secretIphone)], $autre)->assertUnprocessable()->assertJsonPath('code', 'two_factor_code_invalid');
    ($this->appeler)('GET', '/me/security')->assertJsonPath('data.two_factor.pending', true);
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secretIphone)])->assertOk();
    expect(($this->secretDuCompte)())->toBe($secretIphone);
});

it('ne remplace pas une 2FA confirmée entre-temps ailleurs : 409 et secret intact', function (): void {
    ($this->prouver)();
    $secret = ($this->demarrer)();
    $concurrent = activerDeuxFacteurs(User::query()->findOrFail($this->compte->id));
    $avant = $this->compte->fresh()->two_factor_recovery_codes;

    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secret)])->assertConflict()->assertJsonPath('code', 'two_factor_already_enabled');

    expect(($this->secretDuCompte)())->toBe($concurrent)
        ->and($this->compte->fresh()->two_factor_recovery_codes)->toBe($avant)
        ->and(AuditLog::query()->where('action', 'auth.two_factor.enabled')->count())->toBe(0);
    Notification::assertNothingSent();
});

it('refuse de démarrer l\'activation quand la 2FA est déjà confirmée', function (): void {
    $secret = activerDeuxFacteurs($this->compte);
    ($this->prouver)(['code' => codeTotp($secret)]);

    ($this->appeler)('POST', '/me/two-factor')->assertConflict()->assertJsonPath('code', 'two_factor_already_enabled');
    expect(($this->secretDuCompte)())->toBe($secret);
});

it('désactive la 2FA après une preuve par code : jamais le mot de passe seul', function (): void {
    $secret = activerDeuxFacteurs($this->compte);
    $autre = $this->compte->createToken('iPad', ['mobile']);

    ($this->appeler)('DELETE', '/me/two-factor')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    ($this->appeler)('POST', '/auth/reauthentication', ['password' => 'password'])->assertUnprocessable();
    ($this->appeler)('DELETE', '/me/two-factor')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');

    ($this->prouver)(['code' => codeTotp($secret)]);
    ($this->appeler)('DELETE', '/me/two-factor')->assertNoContent();

    $compte = $this->compte->fresh();
    expect($compte->two_factor_secret)->toBeNull()->and($compte->two_factor_recovery_codes)->toBeNull()->and($compte->two_factor_confirmed_at)->toBeNull()
        ->and($compte->tokens()->pluck('id')->all())->toBe([$this->jeton->accessToken->id]);
    $audit = AuditLog::query()->where('action', 'auth.two_factor.disabled')->sole();
    expect($audit->metadata)->toMatchArray(['channel' => 'mobile', 'token_id' => $this->jeton->accessToken->id]);
    Notification::assertSentTo($compte, TwoFactorChangedNotification::class, fn (TwoFactorChangedNotification $n): bool => ! $n->enabled);
    ($this->appeler)('GET', '/me', [], $autre->plainTextToken)->assertUnauthorized();
});

it('refuse de désactiver une 2FA absente : le garde two-factor répond avant tout', function (): void {
    ($this->prouver)();

    ($this->appeler)('DELETE', '/me/two-factor')->assertForbidden()->assertJsonPath('code', 'two_factor_required');
});

it('accepte la désactivation avec un code de secours comme preuve', function (): void {
    activerDeuxFacteurs($this->compte);
    ($this->prouver)(['recovery_code' => 'code-secours-1']);

    ($this->appeler)('DELETE', '/me/two-factor')->assertNoContent();
    expect($this->compte->fresh()->hasConfirmedTwoFactor())->toBeFalse();
});

it('régénère les codes de secours : huit codes rendus une seule fois, anciens invalidés, audit', function (): void {
    $secret = activerDeuxFacteurs($this->compte);
    $avant = $this->compte->fresh()->recoveryCodes();

    ($this->appeler)('POST', '/me/two-factor/recovery-codes')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    ($this->prouver)(['code' => codeTotp($secret)]);
    $reponse = ($this->appeler)('POST', '/me/two-factor/recovery-codes')->assertOk()->assertJsonCount(8, 'data.recovery_codes');
    $codes = $reponse->json('data.recovery_codes');

    expect($codes)->toBe($this->compte->fresh()->recoveryCodes())->and(array_intersect($codes, $avant))->toBe([])->and(array_unique($codes))->toHaveCount(8);
    ($this->appeler)('POST', '/auth/reauthentication', ['recovery_code' => $avant[0]])->assertUnprocessable();
    expect(AuditLog::query()->where('action', 'auth.two_factor.recovery_regenerated')->sole()->metadata)->toMatchArray(['channel' => 'mobile'])
        ->and(json_encode(AuditLog::query()->where('action', 'auth.two_factor.recovery_regenerated')->sole()->metadata))->not->toContain($codes[0]);
    ($this->appeler)('GET', '/me/security')->assertJsonPath('data.two_factor.backup_codes_remaining', 8);
});

it('enchaîne activation puis désactivation avec la preuve inscrite à la confirmation, sans nouvelle preuve', function (): void {
    ($this->prouver)();
    $secret = ($this->demarrer)();
    ($this->appeler)('POST', '/me/two-factor/confirmation', ['code' => codeTotp($secret)])->assertOk();

    ($this->appeler)('POST', '/me/two-factor/recovery-codes')->assertOk();
    ($this->appeler)('DELETE', '/me/two-factor')->assertNoContent();
    expect($this->compte->fresh()->hasConfirmedTwoFactor())->toBeFalse();
});

it('refuse une preuve par mot de passe, même fraîche, pour désactiver ou régénérer les codes d\'un compte à 2FA', function (string $methode, string $url): void {
    activerDeuxFacteurs($this->compte);
    TokenReauthenticationProof::record($this->jeton->accessToken, TokenReauthenticationProof::METHODE_MOT_DE_PASSE);

    ($this->appeler)($methode, $url)->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    expect($this->compte->fresh()->hasConfirmedTwoFactor())->toBeTrue();
})->with([['DELETE', '/me/two-factor'], ['POST', '/me/two-factor/recovery-codes']]);
