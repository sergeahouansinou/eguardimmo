<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\PasswordChangedNotification;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;

beforeEach(function (): void {
    Notification::fake();
    $this->compte = User::factory()->create();
    $this->jeton = $this->compte->createToken('iPhone', ['mobile']);
    $this->appeler = function (string $methode, string $url, array $corps = [], ?string $jeton = null) {
        app('auth')->forgetGuards();

        return $this->withToken($jeton ?? $this->jeton->plainTextToken)->json($methode, '/api/v1'.$url, $corps);
    };
    $this->prouver = fn (array $corps = ['password' => 'password'], ?string $jeton = null) => ($this->appeler)('POST', '/auth/reauthentication', $corps, $jeton)->assertOk();
    $this->corps = ['current_password' => 'password', 'password' => 'nouveau-secret', 'password_confirmation' => 'nouveau-secret'];
});

it('refuse sans jeton : 401 sur le mot de passe et sur la déconnexion des autres appareils', function (): void {
    $this->putJson('/api/v1/me/password', $this->corps)->assertUnauthorized();
    $this->deleteJson('/api/v1/me/devices')->assertUnauthorized();
});

it('refuse un jeton opérateur sur le mot de passe et sur la déconnexion des autres appareils', function (): void {
    $operateur = $this->compte->createToken('console', ['operator'])->plainTextToken;

    ($this->appeler)('PUT', '/me/password', $this->corps, $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    ($this->appeler)('DELETE', '/me/devices', [], $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});

it('exige une preuve de réauthentification pour changer le mot de passe', function (): void {
    ($this->appeler)('PUT', '/me/password', $this->corps)->assertForbidden()->assertJsonPath('code', 'reauthentication_required');

    expect(Hash::check('password', (string) $this->compte->fresh()->password))->toBeTrue();
});

it('change le mot de passe : autres jetons et sessions révoqués, jeton courant gardé, audit et notification', function (): void {
    $autre = $this->compte->createToken('iPad', ['mobile']);
    DB::table('sessions')->insert(['id' => 'autre-session', 'user_id' => $this->compte->id, 'payload' => 'x', 'last_activity' => now()->getTimestamp()]);
    ($this->prouver)();

    ($this->appeler)('PUT', '/me/password', $this->corps)->assertNoContent();

    $compte = $this->compte->fresh();
    expect(Hash::check('nouveau-secret', (string) $compte->password))->toBeTrue()
        ->and($compte->tokens()->pluck('id')->all())->toBe([$this->jeton->accessToken->id])
        ->and(DB::table('sessions')->where('id', 'autre-session')->exists())->toBeFalse()
        ->and(AuditLog::query()->where('action', 'auth.password.updated')->where('actor_user_id', $compte->id)->count())->toBe(1);
    Notification::assertSentTo($compte, PasswordChangedNotification::class);
    ($this->appeler)('GET', '/me')->assertOk();
    ($this->appeler)('GET', '/me', [], $autre->plainTextToken)->assertUnauthorized();
    $this->postJson('/api/v1/auth/token', ['email' => $compte->email, 'password' => 'nouveau-secret', 'device_name' => 'Pixel'])->assertCreated();
});

it('refuse un mot de passe actuel faux sans rien changer, en le journalisant', function (): void {
    ($this->prouver)();

    ($this->appeler)('PUT', '/me/password', [...$this->corps, 'current_password' => 'mauvais'])->assertUnprocessable()->assertJsonValidationErrors('current_password');

    expect(Hash::check('password', (string) $this->compte->fresh()->password))->toBeTrue()
        ->and(AuditLog::query()->where('action', 'auth.reauthentication.failed')->count())->toBe(1);
    Notification::assertNothingSent();
});

it('valide le corps : mot de passe actuel requis, confirmation identique, six caractères au moins', function (): void {
    ($this->prouver)();

    ($this->appeler)('PUT', '/me/password', ['password' => 'nouveau-secret', 'password_confirmation' => 'nouveau-secret'])->assertUnprocessable()->assertJsonValidationErrors('current_password');
    ($this->appeler)('PUT', '/me/password', [...$this->corps, 'password_confirmation' => 'autre-chose'])->assertUnprocessable()->assertJsonValidationErrors('password');
    ($this->appeler)('PUT', '/me/password', [...$this->corps, 'password' => 'court', 'password_confirmation' => 'court'])->assertUnprocessable()->assertJsonValidationErrors('password');
    ($this->appeler)('PUT', '/me/password', [])->assertUnprocessable()->assertJsonValidationErrors(['current_password', 'password']);
});

it('définit un mot de passe sur un compte qui n\'en a pas, avec la seule preuve de réauthentification', function (): void {
    $social = User::factory()->create(['password' => null]);
    $jeton = $social->createToken('Pixel', ['mobile']);
    TokenReauthenticationProof::record($jeton->accessToken, TokenReauthenticationProof::METHODE_FOURNISSEUR);

    ($this->appeler)('PUT', '/me/password', ['password' => 'nouveau-secret', 'password_confirmation' => 'nouveau-secret'], $jeton->plainTextToken)->assertNoContent();

    expect(Hash::check('nouveau-secret', (string) $social->fresh()->password))->toBeTrue();
});

it('exige un code de la 2FA pour changer le mot de passe d\'un compte protégé', function (): void {
    $secret = activerDeuxFacteurs($this->compte);

    ($this->appeler)('PUT', '/me/password', $this->corps)->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    ($this->prouver)(['code' => codeTotp($secret)]);
    ($this->appeler)('PUT', '/me/password', $this->corps)->assertNoContent();

    expect(Hash::check('nouveau-secret', (string) $this->compte->fresh()->password))->toBeTrue();
});

it('limite le débit du changement de mot de passe : six essais en une minute, le sixième est refusé', function (): void {
    ($this->prouver)();

    foreach (range(1, 5) as $essai) {
        ($this->appeler)('PUT', '/me/password', [...$this->corps, 'current_password' => 'mauvais'])->assertUnprocessable();
    }

    ($this->appeler)('PUT', '/me/password', $this->corps)->assertTooManyRequests();
    expect(Hash::check('password', (string) $this->compte->fresh()->password))->toBeTrue();
});

it('déconnecte tous les autres appareils mobiles : jeton courant gardé, jeton console et autres comptes intacts', function (): void {
    $this->compte->createToken('iPad', ['mobile']);
    $this->compte->createToken('Pixel', ['mobile']);
    $console = $this->compte->createToken('console', ['operator']);
    $voisin = User::factory()->create()->createToken('autre', ['mobile']);

    ($this->appeler)('DELETE', '/me/devices')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
    expect($this->compte->tokens()->count())->toBe(4);

    ($this->prouver)();
    ($this->appeler)('DELETE', '/me/devices')->assertOk()->assertExactJson(['data' => ['revoked' => 2]]);

    expect($this->compte->tokens()->pluck('id')->sort()->values()->all())->toBe(collect([$this->jeton->accessToken->id, $console->accessToken->id])->sort()->values()->all())
        ->and($voisin->accessToken->fresh())->not->toBeNull();
    $audit = AuditLog::query()->where('action', 'auth.token.revoked_others')->sole();
    expect($audit->actor_user_id)->toBe($this->compte->id)->and($audit->metadata)->toMatchArray(['revoked' => 2, 'kept_token_id' => $this->jeton->accessToken->id]);
    ($this->appeler)('GET', '/me/security')->assertOk()->assertJsonCount(1, 'data.devices');
    ($this->appeler)('DELETE', '/me/devices')->assertOk()->assertExactJson(['data' => ['revoked' => 0]]);
});
