<?php

declare(strict_types=1);

use App\Modules\Identity\Events\UserRegistered;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\AccountAlreadyExistsNotification;
use App\Modules\Identity\Notifications\VerifyEmailNotification;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Notification;

function inscriptionMobile(array $surcharges = []): array
{
    return array_merge([
        'name' => 'Jeanne Martin',
        'email' => 'Jeanne@Exemple.fr',
        'password' => 'motdepasse-solide',
        'password_confirmation' => 'motdepasse-solide',
        'intended_profile' => 'agency',
    ], $surcharges);
}

beforeEach(function (): void {
    Notification::fake();
});

it('inscrit un compte non vérifié, envoie la vérification et ne renvoie ni jeton ni cookie', function (): void {
    Event::fake([UserRegistered::class]);

    $reponse = $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile())
        ->assertCreated()
        ->assertExactJson(['data' => ['status' => 'registered']]);

    $user = User::query()->where('email', 'jeanne@exemple.fr')->sole();

    expect($user->email_verified_at)->toBeNull()
        ->and($user->tokens()->count())->toBe(0)
        ->and($reponse->headers->getCookies())->toBe([])
        ->and($user->intended_profile?->value)->toBe('agency');
    Notification::assertSentTo($user, VerifyEmailNotification::class);
    Event::assertDispatched(UserRegistered::class, fn (UserRegistered $e): bool => $e->userId === $user->id);
    $this->assertGuest('web');
});

it('journalise l\'inscription mobile sans e-mail en clair', function (): void {
    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile())->assertCreated();

    expect(AuditLog::query()->where('action', 'auth.register.succeeded')->count())->toBe(1)
        ->and(AuditLog::query()->get()->toJson())->not->toContain('jeanne@exemple.fr');
});

it('répond de la même façon quand l\'e-mail existe déjà et prévient le titulaire', function (): void {
    $existant = User::factory()->create(['email' => 'jeanne@exemple.fr']);

    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile())
        ->assertCreated()
        ->assertExactJson(['data' => ['status' => 'registered']]);

    expect(User::query()->where('email', 'jeanne@exemple.fr')->count())->toBe(1);
    Notification::assertSentTo($existant, AccountAlreadyExistsNotification::class);
    Notification::assertNotSentTo($existant, VerifyEmailNotification::class);
});

it('refuse le profil locataire, réservé aux invitations', function (): void {
    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['intended_profile' => 'tenant']))
        ->assertUnprocessable()
        ->assertJsonPath('errors.intended_profile.0', 'L\'inscription locataire se fait uniquement sur invitation.');

    expect(User::query()->count())->toBe(0);
});

it('accepte le profil voyageur', function (): void {
    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['intended_profile' => 'traveler']))->assertCreated();

    expect(User::query()->count())->toBe(1);
});

it('refuse les champs invalides sans créer de compte', function (array $surcharges, string $champ): void {
    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile($surcharges))
        ->assertUnprocessable()
        ->assertJsonValidationErrors($champ);

    expect(User::query()->count())->toBe(0);
})->with([
    'e-mail invalide' => [['email' => 'pas-un-email'], 'email'],
    'e-mail absent' => [['email' => ''], 'email'],
    'nom absent' => [['name' => ''], 'name'],
    'mot de passe de 5 caractères' => [['password' => '12345', 'password_confirmation' => '12345'], 'password'],
    'confirmation différente' => [['password_confirmation' => 'autre-chose-123'], 'password'],
    'profil absent' => [['intended_profile' => ''], 'intended_profile'],
    'profil inconnu' => [['intended_profile' => 'administrateur'], 'intended_profile'],
]);

it('ignore les champs sensibles envoyés par le client', function (): void {
    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile([
        'email_verified_at' => now()->toIso8601String(),
        'id' => 'forge',
        'role' => 'admin',
        'organization_id' => 'forge',
    ]))->assertCreated();

    $user = User::query()->sole();

    expect($user->id)->not->toBe('forge')
        ->and($user->email_verified_at)->toBeNull();
});

it('bloque la 4e tentative avec le même e-mail depuis la même IP', function (): void {
    for ($i = 0; $i < 3; $i++) {
        $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['email' => 'jeanne@exemple.fr']))->assertCreated();
    }

    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['email' => 'jeanne@exemple.fr']))->assertTooManyRequests();
});

it('limite l’inscription à trois par heure et par adresse, quelle que soit l’IP', function (): void {
    for ($i = 1; $i <= 3; $i++) {
        $this->withServerVariables(['REMOTE_ADDR' => '203.0.113.'.$i])
            ->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['email' => 'Victime@Exemple.fr']))->assertCreated();
    }

    $this->withServerVariables(['REMOTE_ADDR' => '203.0.113.4'])
        ->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['email' => 'victime@exemple.fr']))->assertTooManyRequests();
});

it('limite l’inscription à cinq par minute et par IP, adresses différentes', function (): void {
    for ($i = 1; $i <= 5; $i++) {
        $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['email' => "compte{$i}@exemple.fr"]))->assertCreated();
    }

    $this->postJson('/api/v1/auth/mobile/register', inscriptionMobile(['email' => 'compte6@exemple.fr']))->assertTooManyRequests();
});
