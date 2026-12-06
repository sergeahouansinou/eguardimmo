<?php

declare(strict_types=1);

use App\Modules\Identity\Enums\SuspensionReason;
use App\Modules\Identity\Models\User;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;

beforeEach(function (): void {
    Storage::fake('local');
    Ancienne::connect();
    Ancienne::users();
});

it('reprend un compte avec son mot de passe, qui permet de se connecter', function (): void {
    Ancienne::user(1, ['email' => ' Awa.Essai@Exemple.test ', 'telephone' => '+229 01 97 00 00 00', 'auth_code_used_at' => '2024-03-06 09:00:00']);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    $compte = User::query()->where('email', 'awa.essai@exemple.test')->sole();
    expect($compte->name)->toBe('Awa Essai')
        ->and($compte->phone)->toBe('+2290197000000')
        ->and($compte->created_at?->toDateTimeString())->toBe('2024-03-05 10:00:00')
        ->and($compte->email_verified_at?->toDateTimeString())->toBe('2024-03-06 09:00:00')
        ->and(Hash::check('ancien-mot-de-passe', (string) $compte->password))->toBeTrue()
        ->and(DB::table('legacy_mappings')->where('source_table', 'users')->where('source_id', '1')->value('target_id'))->toBe($compte->id)
        ->and(AuditLog::query()->where('action', 'identity.account.imported')->count())->toBe(1);

    $this->postJson('/auth/login', ['email' => 'awa.essai@exemple.test', 'password' => 'ancien-mot-de-passe'])->assertOk();
    $this->assertAuthenticatedAs($compte);
});

it('ne crée aucun doublon à la relance', function (): void {
    Ancienne::user(1);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();
    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    expect(User::query()->count())->toBe(1)
        ->and(DB::table('legacy_mappings')->count())->toBe(1);
});

it('reprend un compte supprimé comme supprimé, sans mot de passe ni connexion', function (): void {
    Ancienne::user(2, ['email' => 'parti@exemple.test-2-deleted', 'deleted_at' => '2025-01-10 00:00:00']);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    $compte = User::withTrashed()->sole();
    expect($compte->trashed())->toBeTrue()
        ->and($compte->password)->toBeNull()
        ->and($compte->email)->toContain(User::DELETED_MARKER);
    expect(User::query()->count())->toBe(0);
});

it('rejette un compte sans adresse exploitable et n\'écrase pas un compte déjà présent', function (): void {
    $present = User::factory()->create(['email' => 'deja@exemple.test']);
    Ancienne::user(1, ['email' => null]);
    Ancienne::user(2, ['email' => 'pas-une-adresse']);
    Ancienne::user(3, ['email' => 'DEJA@exemple.test']);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    expect(User::query()->pluck('id')->all())->toBe([$present->id])
        ->and($present->refresh()->password)->toBe($present->password)
        ->and(DB::table('legacy_mappings')->count())->toBe(0);
});

it('laisse l\'adresse à confirmer et le mot de passe à réinitialiser quand l\'ancienne donnée ne vaut pas preuve', function (): void {
    Ancienne::user(1, ['is_activated' => false, 'password' => 'en-clair', 'telephone' => '97000000']);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    $compte = User::query()->sole();
    expect($compte->email_verified_at)->toBeNull()
        ->and($compte->password)->toBeNull()
        ->and($compte->phone)->toBeNull();

    $rapport = Storage::disk('local')->allFiles('legacy-reports');
    expect($rapport)->toHaveCount(1)
        ->and(Storage::disk('local')->get($rapport[0]))
        ->toContain('mot de passe non repris')
        ->not->toContain('compte1@exemple.test');
});

it('reprend suspendu un compte suspendu ou banni, qui ne peut pas se connecter', function (string $statut): void {
    Ancienne::user(4, ['status' => $statut]);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    $compte = User::query()->sole();
    expect($compte->suspended_at?->toDateTimeString())->toBe('2024-04-01 08:00:00')
        ->and($compte->suspension_reason)->toBe(SuspensionReason::Security);

    $this->postJson('/auth/login', ['email' => 'compte4@exemple.test', 'password' => 'ancien-mot-de-passe'])
        ->assertForbidden()
        ->assertJsonPath('code', 'account_suspended');
    $this->assertGuest();

    $rapport = Storage::disk('local')->allFiles('legacy-reports');
    expect(Storage::disk('local')->get($rapport[0]))->toContain('compte suspendu ou banni');
})->with(['suspended', 'banned']);

it('ne suspend pas un compte resté « unverified », statut par défaut de l\'ancienne application', function (): void {
    Ancienne::user(5);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    $compte = User::query()->sole();
    expect($compte->suspended_at)->toBeNull()
        ->and($compte->email_verified_at)->not->toBeNull();
});

it('ne reprend pas une empreinte plus faible que celles de l\'ancienne application', function (): void {
    Ancienne::user(6, ['password' => password_hash('ancien-mot-de-passe', PASSWORD_BCRYPT, ['cost' => 4])]);

    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    expect(User::query()->sole()->password)->toBeNull();
});

it('refuse un module inconnu', function (): void {
    $this->artisan('legacy:import', ['module' => 'inconnu'])->assertFailed();
});

it('refuse de s\'exécuter sans ancienne base renseignée', function (): void {
    config()->set('database.connections.legacy.database', '');
    DB::purge('legacy');

    $this->artisan('legacy:import', ['module' => 'identity'])->assertFailed();
});
