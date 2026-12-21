<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\PasswordChangedNotification;
use App\Modules\Identity\Notifications\ResetPasswordNotification;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Password;

function reinitialisationMobile(User $user, array $surcharges = []): array
{
    return array_merge([
        'token' => Password::createToken($user),
        'email' => $user->email,
        'password' => 'nouveau-mot-de-passe',
        'password_confirmation' => 'nouveau-mot-de-passe',
    ], $surcharges);
}

beforeEach(function (): void {
    Notification::fake();
});

it('envoie le lien de réinitialisation sans cookie ni jeton', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $reponse = $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'Jeanne@Exemple.fr'])
        ->assertStatus(202)
        ->assertExactJson(['data' => ['status' => 'sent']]);

    Notification::assertSentTo($user, ResetPasswordNotification::class);
    Notification::assertCount(1);
    expect($reponse->headers->getCookies())->toBe([])
        ->and($user->tokens()->count())->toBe(0);
});

it('répond à l\'identique pour un e-mail inconnu, sans rien envoyer', function (): void {
    User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $connu = $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])->assertStatus(202);
    $inconnu = $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'inconnu@exemple.fr'])->assertStatus(202);

    expect($inconnu->getContent())->toBe($connu->getContent());
    Notification::assertCount(1);
});

it('répond à l\'identique quand un lien vient d\'être envoyé', function (): void {
    User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])->assertStatus(202);
    $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])
        ->assertStatus(202)
        ->assertExactJson(['data' => ['status' => 'sent']]);

    Notification::assertCount(1);
});

it('refuse un e-mail absent ou mal formé', function (array $corps): void {
    $this->postJson('/api/v1/auth/mobile/password-reset', $corps)->assertUnprocessable()->assertJsonValidationErrors('email');
})->with([
    'absent' => [[]],
    'invalide' => [['email' => 'pas-un-email']],
]);

it('limite la demande par adresse à dix par heure, quelle que soit l’IP', function (): void {
    User::factory()->create(['email' => 'jeanne@exemple.fr']);

    for ($i = 1; $i <= 10; $i++) {
        $this->withServerVariables(['REMOTE_ADDR' => '203.0.113.'.$i])
            ->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])->assertStatus(202);
    }

    $this->withServerVariables(['REMOTE_ADDR' => '203.0.113.11'])
        ->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])->assertTooManyRequests();
});

it('limite la demande à cinq par minute pour une même adresse depuis une même IP', function (): void {
    for ($i = 1; $i <= 5; $i++) {
        $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])->assertStatus(202);
    }

    $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'jeanne@exemple.fr'])->assertTooManyRequests();
});

it('limite la demande par IP même avec des adresses différentes', function (): void {
    for ($i = 1; $i <= 10; $i++) {
        $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => "compte{$i}@exemple.fr"])->assertStatus(202);
    }

    $this->postJson('/api/v1/auth/mobile/password-reset', ['email' => 'compte11@exemple.fr'])->assertTooManyRequests();
});

it('réinitialise le mot de passe, révoque jetons et sessions et prévient le titulaire', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);
    $jeton = $user->createToken('mobile', ['mobile'])->plainTextToken;
    DB::table('sessions')->insert(['id' => 'session-ancienne', 'user_id' => $user->id, 'payload' => '', 'last_activity' => time()]);
    $ancienRemember = $user->getRememberToken();

    $this->withToken($jeton)->getJson('/api/v1/me')->assertOk();
    auth()->forgetGuards();

    $reponse = $this->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user))
        ->assertOk()
        ->assertExactJson(['data' => ['status' => 'reset']]);

    auth()->forgetGuards();
    $this->withToken($jeton)->getJson('/api/v1/me')->assertUnauthorized();
    expect($user->tokens()->count())->toBe(0)
        ->and(DB::table('sessions')->where('user_id', $user->id)->count())->toBe(0)
        ->and($user->refresh()->getRememberToken())->not->toBe($ancienRemember)
        ->and(Hash::check('nouveau-mot-de-passe', (string) $user->password))->toBeTrue()
        ->and($reponse->headers->getCookies())->toBe([])
        ->and(AuditLog::query()->where('action', 'auth.password.reset')->count())->toBe(1);
    Notification::assertSentTo($user, PasswordChangedNotification::class);
});

it('permet ensuite de se connecter avec le nouveau mot de passe', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user))->assertOk();

    $this->postJson('/api/v1/auth/token', ['email' => 'jeanne@exemple.fr', 'password' => 'nouveau-mot-de-passe', 'device_name' => 'iPhone'])
        ->assertCreated();
});

it('refuse un jeton déjà utilisé', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);
    $corps = reinitialisationMobile($user);

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', $corps)->assertOk();
    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', array_merge($corps, ['password' => 'autre-mot-de-passe', 'password_confirmation' => 'autre-mot-de-passe']))
        ->assertUnprocessable();

    expect(Hash::check('nouveau-mot-de-passe', (string) $user->refresh()->password))->toBeTrue();
});

it('refuse un jeton expiré', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);
    $corps = reinitialisationMobile($user);

    $this->travel(config('auth.passwords.users.expire') + 1)->minutes();

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', $corps)->assertUnprocessable()->assertJsonValidationErrors('email');
    expect(Hash::check('password', (string) $user->refresh()->password))->toBeTrue();
});

it('répond le même 422 pour un jeton invalide et un compte inconnu', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $invalide = $this->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user, ['token' => 'faux']))->assertUnprocessable();
    $inconnu = $this->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user, ['email' => 'inconnu@exemple.fr']))->assertUnprocessable();

    expect($inconnu->json('errors'))->toBe($invalide->json('errors'))
        ->and($invalide->json('errors.email.0'))->toBe(__('passwords.token'));
    expect(Hash::check('password', (string) $user->refresh()->password))->toBeTrue();
});

it('refuse un mot de passe invalide sans consommer le jeton', function (array $surcharges): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);
    $corps = reinitialisationMobile($user);

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', array_merge($corps, $surcharges))
        ->assertUnprocessable()
        ->assertJsonValidationErrors('password');

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', $corps)->assertOk();
})->with([
    '5 caractères' => [['password' => 'azert', 'password_confirmation' => 'azert']],
    'confirmation différente' => [['password_confirmation' => 'autre-chose-123']],
    'absent' => [['password' => '', 'password_confirmation' => '']],
]);

it('refuse les champs manquants ou mal formés', function (array $retrait): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', array_merge(reinitialisationMobile($user), $retrait))->assertUnprocessable();
})->with([
    'jeton vide' => [['token' => '']],
    'e-mail invalide' => [['email' => 'pas-un-email']],
    'jeton tableau' => [['token' => ['a']]],
]);

it('limite la confirmation par couple adresse et IP', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    for ($i = 1; $i <= 5; $i++) {
        $this->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user, ['token' => 'faux']))->assertUnprocessable();
    }

    $this->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user, ['token' => 'faux']))->assertTooManyRequests();
});

it('ne laisse pas un tiers bloquer la confirmation du titulaire depuis une autre IP', function (): void {
    $user = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    for ($i = 1; $i <= 6; $i++) {
        $this->withServerVariables(['REMOTE_ADDR' => '198.51.100.7'])
            ->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user, ['token' => 'faux']));
    }

    $this->withServerVariables(['REMOTE_ADDR' => '203.0.113.50'])
        ->postJson('/api/v1/auth/mobile/password-reset/confirm', reinitialisationMobile($user))->assertOk();
});
