<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserDevice;
use App\Shared\Audit\RecordAudit;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Date;

beforeEach(function (): void {
    Date::setTestNow(CarbonImmutable::parse('2026-12-14 10:00:00'));
    $this->user = User::factory()->create(['email' => 'jeanne@exemple.fr']);
});

function appareil(User $user, string $empreinte): UserDevice
{
    return UserDevice::query()->create(['user_id' => $user->id, 'fingerprint' => hash('sha256', $empreinte), 'last_seen_at' => now()]);
}

it('refuse le résumé sans authentification', function (): void {
    $this->getJson('/api/v1/me/sign-in-activity')->assertUnauthorized();
});

it('répond vide pour un compte sans histoire', function (): void {
    appareil($this->user, 'premier');

    $this->actingAs($this->user)->getJson('/api/v1/me/sign-in-activity')->assertOk()
        ->assertExactJson(['data' => ['failed_attempts' => 0, 'last_new_device_at' => null, 'password_changed_at' => null]]);
});

it('compte les seuls échecs du compte sur 30 jours, et date le dernier nouvel appareil et le mot de passe', function (): void {
    $autre = User::factory()->create(['email' => 'paul@exemple.fr']);
    $journal = app(RecordAudit::class);
    $echec = fn (string $email) => $journal->handle('auth.login.failed', null, ['channel' => 'web', 'email_hmac' => $journal->fingerprint($email)]);

    Date::setTestNow(CarbonImmutable::parse('2026-10-01 09:00:00'));
    $echec($this->user->email);
    appareil($this->user, 'premier');
    Date::setTestNow(CarbonImmutable::parse('2026-12-02 08:30:00'));
    $echec($this->user->email);
    $echec($autre->email);
    $journal->handle('auth.two_factor.failed', $this->user->id);
    $journal->handle('auth.two_factor.failed', $autre->id);
    $journal->handle('auth.password.updated', $this->user->id);
    $journal->handle('auth.password.reset', $autre->id);
    appareil($this->user, 'second');
    Date::setTestNow(CarbonImmutable::parse('2026-12-14 10:00:00'));

    $this->actingAs($this->user)->getJson('/api/v1/me/sign-in-activity')->assertOk()->assertExactJson(['data' => [
        'failed_attempts' => 2,
        'last_new_device_at' => '2026-12-02T08:30:00+00:00',
        'password_changed_at' => '2026-12-02T08:30:00+00:00',
    ]]);
});

function echecDeConnexion(User $user): void
{
    $journal = app(RecordAudit::class);
    $journal->handle('auth.login.failed', null, ['channel' => 'web', 'email_hmac' => $journal->fingerprint($user->email)]);
}

it('garde le comptage des mots de passe refusés 5 minutes par compte, sans adresse dans la clé', function (): void {
    $lire = fn (): int => $this->actingAs($this->user)->getJson('/api/v1/me/sign-in-activity')->assertOk()->json('data.failed_attempts');
    echecDeConnexion($this->user);

    expect($lire())->toBe(1)
        ->and(Cache::get('identity:sign-in-failures:'.$this->user->id))->toBe(1);

    echecDeConnexion($this->user);
    Date::setTestNow(CarbonImmutable::parse('2026-12-14 10:04:59'));
    expect($lire())->toBe(1);

    Date::setTestNow(CarbonImmutable::parse('2026-12-14 10:05:01'));
    expect($lire())->toBe(2);
});

it('ne met pas en cache un comptage en panne', function (): void {
    echecDeConnexion($this->user);
    $cle = config('audit.hmac_key');
    config(['audit.hmac_key' => '']);

    $this->actingAs($this->user)->getJson('/api/v1/me/sign-in-activity')->assertServerError();
    expect(Cache::has('identity:sign-in-failures:'.$this->user->id))->toBeFalse();

    config(['audit.hmac_key' => $cle]);
    $this->actingAs($this->user)->getJson('/api/v1/me/sign-in-activity')->assertOk()->assertJsonPath('data.failed_attempts', 1);
});
