<?php

declare(strict_types=1);

use App\Modules\Geography\Models\Country as GeoCountry;
use App\Modules\Geography\PublicApi\GeographyCatalog;
use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Support\OrganizationCurrency;
use App\Modules\Organizations\Support\OrganizationTimezone;
use App\Modules\Parties\Support\PhoneVariants;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Support\PlanGrid;
use App\Shared\Countries\Country;
use App\Shared\Countries\CountryRegistry;
use App\Shared\Tenancy\AcrossOrganizations;
use Money\Currencies\ISOCurrencies;
use Money\Currency;

it('donne à chaque pays accepté une devise ISO, un fuseau valide et ses deux libellés', function (Country $pays): void {
    expect((new ISOCurrencies)->contains(new Currency($pays->currency)))->toBeTrue()
        ->and(OrganizationTimezone::isValid($pays->timezone))->toBeTrue()
        ->and(OrganizationCurrency::of($pays->code)->getCode())->toBe($pays->currency)
        ->and(OrganizationTimezone::defaultFor($pays->code))->toBe($pays->timezone)
        ->and($pays->nameFr)->not->toBe('')
        ->and($pays->nameEn)->not->toBe('')
        ->and($pays->dialingCode)->toMatch('/^\d{1,3}$/');
})->with(fn (): array => CountryRegistry::all());

it('couvre les pays de l\'ancienne application', function (): void {
    expect(CountryRegistry::codes())->toHaveCount(31)
        ->toContain('FR', 'BE', 'LU', 'CA', 'BJ', 'CI', 'SN', 'CM', 'DZ', 'GA', 'TN', 'VU');
});

it('refuse un pays inconnu sans repli', function (): void {
    OrganizationCurrency::of('US');
})->throws(LogicException::class);

it('crée une organisation dans un pays nouvellement accepté, abonnée en euros faute de tarif local', function (string $pays, string $devise, string $fuseau): void {
    app(PlanGrid::class)->seed();

    $reponse = $this->actingAs(User::factory()->create())->postJson('/api/v1/organizations', [
        'kind' => 'agency', 'name' => 'Agence du Golfe', 'country' => $pays, 'first_name' => 'Awa', 'last_name' => 'Diallo',
    ])->assertCreated()->assertJsonPath('data.country', $pays)->assertJsonPath('data.currency', $devise)->assertJsonPath('data.timezone', $fuseau);

    $abonnement = AcrossOrganizations::query(Subscription::class)->where('organization_id', $reponse->json('data.id'))->firstOrFail();

    expect($abonnement->currency)->toBe('EUR');
})->with([
    ['BJ', 'XOF', 'Africa/Porto-Novo'],
    ['CM', 'XAF', 'Africa/Douala'],
    ['TN', 'TND', 'Africa/Tunis'],
]);

it('sème chaque pays avec ses libellés français et anglais, sans doublon', function (): void {
    app(GeographyCatalog::class)->seed();
    app(GeographyCatalog::class)->seed();

    expect(GeoCountry::query()->count())->toBe(count(CountryRegistry::codes()))
        ->and(GeoCountry::query()->where('code', 'BJ')->firstOrFail()->labels)->toBe(['fr' => 'Bénin', 'en' => 'Benin']);
});

it('reconnaît la forme nationale et internationale d\'un numéro des pays acceptés', function (string $pays, string $saisi, string $attendu): void {
    expect(PhoneVariants::of($saisi, $pays))->toContain($saisi, $attendu);
})->with([
    ['BJ', '+22901020304', '01020304'],
    ['SN', '771234567', '+221771234567'],
    ['DZ', '0551234567', '+213551234567'],
]);
