<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;

it('répond de la même façon que le compte existe ou non quand le lien est invalide', function (): void {
    User::factory()->create(['email' => 'jean@exemple.fr']);

    $tentative = fn (string $adresse): array => $this->postJson('/auth/reset-password', [
        'email' => $adresse,
        'token' => 'jeton-invalide',
        'password' => 'nouveau-mot-de-passe',
        'password_confirmation' => 'nouveau-mot-de-passe',
    ])->assertUnprocessable()->json(['errors']);

    expect($tentative('inconnu@exemple.fr'))->toBe($tentative('jean@exemple.fr'));
});
