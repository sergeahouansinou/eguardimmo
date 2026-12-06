<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use Carbon\CarbonInterval;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Sleep;

it('refuse un mot de passe faux avec un message traduit', function (string $langue, string $message): void {
    User::factory()->create(['email' => 'jean@exemple.fr']);

    $this->withHeader('Accept-Language', $langue)
        ->postJson('/api/v1/auth/token', ['email' => 'jean@exemple.fr', 'password' => 'faux', 'device_name' => 'iPhone'])
        ->assertUnprocessable()
        ->assertJsonPath('errors.email.0', $message);
})->with([
    ['fr', 'Adresse e-mail ou mot de passe incorrect.'],
    ['en', 'These credentials do not match our records.'],
]);

it('impose la même durée minimale à un échec, que le compte existe ou non', function (string $adresse): void {
    Sleep::fake();
    $ancien = User::factory()->create(['email' => 'ancien@exemple.fr']);
    DB::table('users')->where('id', $ancien->id)->update(['password' => password_hash('ancien-mot-de-passe', PASSWORD_BCRYPT, ['cost' => 10])]);

    $dormi = 0.0;
    Sleep::whenFakingSleep(function (CarbonInterval $duree) use (&$dormi): void {
        $dormi += $duree->totalMicroseconds;
    });
    $debut = microtime(true);

    $this->postJson('/api/v1/auth/token', ['email' => $adresse, 'password' => 'faux', 'device_name' => 'iPhone'])
        ->assertUnprocessable();

    expect((microtime(true) - $debut) * 1_000_000 + $dormi)->toBeGreaterThanOrEqual(350_000);
})->with(['ancien@exemple.fr', 'inconnu@exemple.fr']);

it('ne retarde pas une connexion réussie', function (): void {
    Sleep::fake();
    User::factory()->create(['email' => 'jean@exemple.fr']);

    $this->postJson('/api/v1/auth/token', ['email' => 'jean@exemple.fr', 'password' => 'password', 'device_name' => 'iPhone'])
        ->assertSuccessful();

    Sleep::assertNeverSlept();
});
