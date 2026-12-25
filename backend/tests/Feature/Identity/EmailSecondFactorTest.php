<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\SecondFactorEmailCodeNotification;
use App\Modules\Identity\Security\AbsoluteSession;
use App\Modules\Identity\Security\AccountLockout;
use App\Modules\Identity\Security\EmailSecondFactorCodes;
use App\Modules\Identity\Support\PendingWebChallenge;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;

beforeEach(function (): void {
    Notification::fake();
    $this->compte = User::factory()->create(['email' => 'jeanne@exemple.fr']);
    activerDeuxFacteurs($this->compte);

    // L'IP change à chaque appel : throttle:auth est testé à part, ici seules les limites du code comptent.
    $this->ip = 0;
    $this->poster = function (string $url, array $corps = []) {
        $this->ip++;

        return $this->withServerVariables(['REMOTE_ADDR' => "203.0.113.{$this->ip}"])->postJson($url, $corps);
    };
    $this->code = fn (): string => (string) Notification::sent($this->compte, SecondFactorEmailCodeNotification::class)->last()?->code;
    $this->faux = fn (): string => ($this->code)() === '000000' ? '111111' : '000000';
    $this->defi = fn (): string => (string) ($this->poster)('/api/v1/auth/token', ['email' => 'jeanne@exemple.fr', 'password' => 'password', 'device_name' => 'iPhone'])->json('data.challenge');
    $this->demanderMobile = fn (string $defi) => ($this->poster)('/api/v1/auth/token/two-factor/email', ['challenge' => $defi]);
    $this->validerMobile = fn (string $defi, string $code) => ($this->poster)('/api/v1/auth/token/two-factor', ['challenge' => $defi, 'email_code' => $code]);
    $this->rendreOperateur = fn () => $this->compte->operator()->create(['granted_at' => now()])->roles()->create(['role' => 'admin', 'granted_at' => now()]);
    $this->identifiants = ['email' => 'jeanne@exemple.fr', 'password' => 'password'];
    $this->journal = fn (string $action): int => AuditLog::query()->where('action', $action)->where('actor_user_id', $this->compte->id)->count();
});

it('mobile : envoie un code puis délivre le jeton, sans preuve de second facteur', function (): void {
    $defi = ($this->defi)();

    ($this->demanderMobile)($defi)->assertStatus(202)->assertExactJson(['data' => ['expires_in' => 600, 'resend_after' => 60]]);
    expect(($this->code)())->toMatch('/^\d{6}$/');

    $jeton = (string) ($this->validerMobile)($defi, ($this->code)())->assertCreated()->json('data.token');

    expect(($this->journal)('auth.two_factor.email_sent'))->toBe(1)
        ->and(($this->journal)('auth.two_factor.email_used'))->toBe(1)
        ->and((string) json_encode(DB::table('audit_logs')->pluck('metadata')))->not->toContain(($this->code)());

    app('auth')->forgetGuards();
    $this->withToken($jeton)->deleteJson('/api/v1/me/two-factor')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
});

it('mobile : le défi vit au moins aussi longtemps que le code', function (): void {
    $defi = ($this->defi)();
    $this->travel(4)->minutes();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $this->travel(9)->minutes();

    ($this->validerMobile)($defi, ($this->code)())->assertCreated();
});

it('refuse un code faux, expiré ou déjà utilisé', function (): void {
    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $code = ($this->code)();

    ($this->validerMobile)($defi, ($this->faux)())->assertUnprocessable()->assertJsonValidationErrorFor('code');
    expect(($this->journal)('auth.two_factor.failed'))->toBe(1);

    $this->travel(EmailSecondFactorCodes::DUREE_SECONDES + 1)->seconds();
    ($this->validerMobile)($defi, $code)->assertUnprocessable()->assertJsonValidationErrorFor('challenge');

    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $code = ($this->code)();
    ($this->validerMobile)($defi, $code)->assertCreated();
    ($this->validerMobile)($defi, $code)->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
});

it('console : un code expiré est refusé', function (): void {
    ($this->rendreOperateur)();
    ($this->poster)('/api/v1/console/auth/email-code', $this->identifiants)->assertStatus(202);
    $this->travel(EmailSecondFactorCodes::DUREE_SECONDES + 1)->seconds();

    ($this->poster)('/api/v1/console/auth/token', [...$this->identifiants, 'email_code' => ($this->code)()])
        ->assertUnprocessable()->assertJsonValidationErrorFor('email');
});

it('détruit le code au cinquième essai', function (): void {
    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $faux = ($this->faux)();

    foreach (range(1, EmailSecondFactorCodes::ESSAIS_MAX) as $essai) {
        ($this->validerMobile)($defi, $faux)->assertUnprocessable();
    }

    ($this->validerMobile)($defi, ($this->code)())->assertUnprocessable();
    expect(($this->journal)('auth.two_factor.email_used'))->toBe(0);
});

it('compte les échecs dans le verrou du compte', function (): void {
    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $faux = ($this->faux)();

    foreach (range(1, AccountLockout::ECHECS_MAX_PAR_HEURE) as $essai) {
        ($this->validerMobile)($defi, $faux)->assertUnprocessable();
    }

    ($this->validerMobile)($defi, $faux)->assertTooManyRequests()->assertHeader('Retry-After');
});

it('limite les envois à un par minute et cinq par heure et par compte', function (): void {
    ($this->rendreOperateur)();
    $envoyer = fn () => ($this->poster)('/api/v1/console/auth/email-code', $this->identifiants);

    $envoyer()->assertStatus(202);
    $envoyer()->assertTooManyRequests()->assertHeader('Retry-After');
    ($this->demanderMobile)(($this->defi)())->assertTooManyRequests();

    foreach (range(2, EmailSecondFactorCodes::ENVOIS_MAX_PAR_HEURE) as $envoi) {
        $this->travel(61)->seconds();
        $envoyer()->assertStatus(202);
    }

    $this->travel(61)->seconds();
    $envoyer()->assertTooManyRequests()->assertHeader('Retry-After');
    Notification::assertSentToTimes($this->compte, SecondFactorEmailCodeNotification::class, 5);
});

it('garde les routes sous throttle:auth', function (): void {
    foreach (range(1, 5) as $essai) {
        $this->postJson('/auth/two-factor-challenge/email')->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
    }

    $this->postJson('/auth/two-factor-challenge/email')->assertTooManyRequests();
});

it('refuse un compte sans second facteur confirmé, sur le web et le mobile', function (): void {
    $defi = ($this->defi)();
    ($this->poster)('/auth/login', $this->identifiants)->assertOk();
    $this->compte->forceFill(['two_factor_confirmed_at' => null])->save();

    ($this->demanderMobile)($defi)->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
    ($this->poster)('/auth/two-factor-challenge/email')->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
    Notification::assertNothingSentTo($this->compte, SecondFactorEmailCodeNotification::class);
});

it('console : répond comme à un mot de passe faux pour un compte non éligible', function (string $cas): void {
    if ($cas !== 'non opérateur') {
        ($this->rendreOperateur)();
    }

    if ($cas === 'sans second facteur') {
        $this->compte->forceFill(['two_factor_confirmed_at' => null])->save();
    }

    $faux = ($this->poster)('/api/v1/console/auth/email-code', ['email' => 'inconnu@exemple.fr', 'password' => 'faux'])->assertUnprocessable();
    $refus = ($this->poster)('/api/v1/console/auth/email-code', $this->identifiants)->assertUnprocessable();

    expect($refus->json('errors'))->toBe($faux->json('errors'));
    Notification::assertNothingSentTo($this->compte, SecondFactorEmailCodeNotification::class);
})->with(['non opérateur', 'sans second facteur']);

it('console : envoie le code à l\'opérateur puis délivre le jeton', function (): void {
    ($this->rendreOperateur)();

    ($this->poster)('/api/v1/console/auth/email-code', $this->identifiants)->assertStatus(202)
        ->assertExactJson(['data' => ['expires_in' => 600, 'resend_after' => 60]]);
    $corps = [...$this->identifiants, 'email_code' => ($this->code)()];

    ($this->poster)('/api/v1/console/auth/token', $corps)->assertCreated()->assertJsonStructure(['data' => ['token']]);
    ($this->poster)('/api/v1/console/auth/token', $corps)->assertUnprocessable();
});

it('web : ouvre la session comme un défi réussi, sans preuve de second facteur', function (): void {
    ($this->poster)('/auth/login', $this->identifiants)->assertOk()->assertJsonPath('two_factor', true);
    ($this->poster)('/auth/two-factor-challenge/email')->assertStatus(202);
    ($this->poster)('/auth/two-factor-challenge/email/verify', ['email_code' => ($this->faux)()])
        ->assertUnprocessable()->assertJsonValidationErrorFor('email_code');
    $this->assertGuest('web');
    $avant = session()->getId();

    ($this->poster)('/auth/two-factor-challenge/email/verify', ['email_code' => ($this->code)()])->assertNoContent();

    $this->assertAuthenticatedAs($this->compte, 'web');
    expect(session()->getId())->not->toBe($avant)
        ->and(session(AbsoluteSession::CLE))->toBeInt()
        ->and(session()->has('login.id'))->toBeFalse()
        ->and(session()->has('auth.reauthenticated_at'))->toBeFalse()
        ->and(session()->has('auth.password_confirmed_at'))->toBeFalse()
        ->and(($this->journal)('auth.login.succeeded'))->toBe(1);

    $this->deleteJson('/api/v1/me/two-factor')->assertForbidden();
    ($this->poster)('/auth/user/confirm-password', ['password' => 'password'])->assertCreated();
    $this->deleteJson('/auth/user/two-factor-authentication')->assertForbidden()->assertJsonPath('code', 'reauthentication_required');
});

it('web : sans connexion en attente, rien n\'est envoyé ni accepté', function (): void {
    ($this->poster)('/auth/two-factor-challenge/email')->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
    ($this->poster)('/auth/two-factor-challenge/email/verify', ['email_code' => '123456'])->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
});

it('refuse sur un canal le code demandé sur un autre', function (): void {
    ($this->rendreOperateur)();
    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $code = ($this->code)();

    ($this->poster)('/api/v1/console/auth/token', [...$this->identifiants, 'email_code' => $code])->assertUnprocessable();
    ($this->validerMobile)(($this->defi)(), $code)->assertUnprocessable();
    ($this->poster)('/auth/login', $this->identifiants)->assertOk();
    ($this->poster)('/auth/two-factor-challenge/email/verify', ['email_code' => $code])->assertUnprocessable();
    $this->assertGuest('web');
});

it('ne garde que l\'empreinte du code', function (): void {
    ($this->rendreOperateur)();
    ($this->poster)('/api/v1/console/auth/email-code', $this->identifiants)->assertStatus(202);

    $stocke = Cache::get('identity:email-code:console:'.hash('sha256', $this->compte->id));

    expect($stocke['empreinte'])->toHaveLength(64)
        ->and($stocke)->not->toContain(($this->code)());
});

dataset('second facteur', ['e-mail', 'totp', 'secours']);

/**
 * @return array<string, string>
 */
function preuveSecondFacteur(string $methode, string $secret, string $codeParEmail, string $champTotp = 'code'): array
{
    return match ($methode) {
        'e-mail' => ['email_code' => $codeParEmail],
        'totp' => [$champTotp => codeTotp($secret)],
        default => ['recovery_code' => 'code-secours-1'],
    };
}

it('mobile : un compte suspendu après le mot de passe n\'obtient ni code ni jeton', function (string $methode): void {
    $secret = activerDeuxFacteurs($this->compte);
    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $preuve = preuveSecondFacteur($methode, $secret, ($this->code)());
    $this->compte->forceFill(['suspended_at' => now()])->save();

    $this->travel(61)->seconds();
    ($this->poster)('/api/v1/auth/token/two-factor', ['challenge' => $defi, ...$preuve])->assertForbidden()->assertJsonPath('code', 'account_suspended');
    expect(DB::table('personal_access_tokens')->count())->toBe(0);
    Notification::assertSentToTimes($this->compte, SecondFactorEmailCodeNotification::class, 1);
})->with('second facteur');

it('mobile : la demande de code d\'un compte suspendu est refusée', function (): void {
    $defi = ($this->defi)();
    $this->compte->forceFill(['suspended_at' => now()])->save();

    ($this->demanderMobile)($defi)->assertForbidden()->assertJsonPath('code', 'account_suspended');
    Notification::assertNothingSentTo($this->compte, SecondFactorEmailCodeNotification::class);
});

it('mobile : un changement de mot de passe annule le défi en attente', function (string $methode): void {
    $secret = activerDeuxFacteurs($this->compte);
    $defi = ($this->defi)();
    ($this->demanderMobile)($defi)->assertStatus(202);
    $preuve = preuveSecondFacteur($methode, $secret, ($this->code)());
    $this->compte->forceFill(['password' => 'Un-autre-mot-de-passe-9'])->save();

    ($this->poster)('/api/v1/auth/token/two-factor', ['challenge' => $defi, ...$preuve])->assertUnprocessable();
    ($this->demanderMobile)($defi)->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
    expect(DB::table('personal_access_tokens')->count())->toBe(0);
})->with('second facteur');

it('mobile : le défi ne dépasse jamais 30 minutes', function (): void {
    ($this->rendreOperateur)();
    $defi = ($this->defi)();

    foreach (range(1, 4) as $envoi) {
        ($this->demanderMobile)($defi)->assertStatus(202);
        $this->travel(7)->minutes();
    }

    ($this->demanderMobile)($defi)->assertStatus(202);
    $this->travel(2)->minutes();
    $this->travel(1)->seconds();

    ($this->validerMobile)($defi, ($this->code)())->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
});

it('web : un compte suspendu après le mot de passe n\'ouvre pas de session', function (string $methode): void {
    $secret = activerDeuxFacteurs($this->compte);
    ($this->poster)('/auth/login', $this->identifiants)->assertOk();
    ($this->poster)('/auth/two-factor-challenge/email')->assertStatus(202);
    $preuve = preuveSecondFacteur($methode, $secret, ($this->code)());
    $url = $methode === 'e-mail' ? '/auth/two-factor-challenge/email/verify' : '/auth/two-factor-challenge';
    $this->compte->forceFill(['suspended_at' => now()])->save();

    ($this->poster)($url, $preuve)->assertForbidden()->assertJsonPath('code', 'account_suspended');
    $this->assertGuest('web');
})->with('second facteur');

it('web : la demande de code d\'un compte suspendu est refusée', function (): void {
    ($this->poster)('/auth/login', $this->identifiants)->assertOk();
    $this->compte->forceFill(['suspended_at' => now()])->save();

    ($this->poster)('/auth/two-factor-challenge/email')->assertForbidden();
    Notification::assertNothingSentTo($this->compte, SecondFactorEmailCodeNotification::class);
});

it('web : un changement de mot de passe ou l\'échéance annule la connexion en attente', function (string $methode, string $cause): void {
    $secret = activerDeuxFacteurs($this->compte);
    ($this->poster)('/auth/login', $this->identifiants)->assertOk();
    ($this->poster)('/auth/two-factor-challenge/email')->assertStatus(202);
    $url = $methode === 'e-mail' ? '/auth/two-factor-challenge/email/verify' : '/auth/two-factor-challenge';
    $code = ($this->code)();

    $cause === 'mot de passe'
        ? $this->compte->forceFill(['password' => 'Un-autre-mot-de-passe-9'])->save()
        : $this->travel(PendingWebChallenge::DUREE_MAX_SECONDES)->seconds();

    ($this->poster)($url, preuveSecondFacteur($methode, $secret, $code))->assertUnprocessable()->assertJsonValidationErrorFor('challenge');
    $this->assertGuest('web');
    expect(session()->has('login.id'))->toBeFalse();
})->with('second facteur')->with(['mot de passe', 'échéance']);

it('web : le TOTP et le code de secours ouvrent toujours la session', function (string $methode): void {
    $secret = activerDeuxFacteurs($this->compte);
    ($this->poster)('/auth/login', $this->identifiants)->assertOk();

    ($this->poster)('/auth/two-factor-challenge', preuveSecondFacteur($methode, $secret, ''))->assertNoContent();
    $this->assertAuthenticatedAs($this->compte, 'web');
})->with(['totp', 'secours']);
