<?php

declare(strict_types=1);

use App\Modules\Geography\Models\Country;
use App\Modules\Identity\Models\User;

it('se relance sans doublon ni erreur', function (): void {
    $this->seed();
    $pays = Country::query()->count();

    $this->seed();

    expect(User::query()->where('email', 'test@example.com')->count())->toBe(1)
        ->and(Country::query()->count())->toBe($pays);
});
