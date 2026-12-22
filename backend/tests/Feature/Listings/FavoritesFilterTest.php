<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\PriceUnit;
use App\Modules\Listings\Models\ListingFavorite;
use Illuminate\Support\Carbon;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Carbon::setTestNow('2026-12-22 09:00:00');
    $this->org = C::organisation();
    $this->court = M::annonce($this->org, ['title' => 'Court séjour']);
    $this->long = M::annonce($this->org, ['title' => 'Long terme', 'kind' => ListingKind::LongTerm, 'price_unit' => PriceUnit::Month]);
    $this->moi = M::voyageur();
    $this->actingAs($this->moi);
    $this->putJson("/api/v1/marketplace/favorites/{$this->court->public_ref}")->assertNoContent();
    Carbon::setTestNow('2026-12-22 10:30:00');
    $this->putJson("/api/v1/marketplace/favorites/{$this->long->public_ref}")->assertNoContent();
});

afterEach(fn () => Carbon::setTestNow());

it('porte la date d\'ajout aux favoris sur chaque carte, la plus récente en premier', function (): void {
    $reponse = $this->getJson('/api/v1/marketplace/favorites')->assertOk();

    expect($reponse->json('data.*.ref'))->toBe([$this->long->public_ref, $this->court->public_ref])
        ->and($reponse->json('data.*.favorited_at'))->toBe(['2026-12-22T10:30:00+00:00', '2026-12-22T09:00:00+00:00']);
});

it('filtre les favoris par genre', function (): void {
    expect($this->getJson('/api/v1/marketplace/favorites?kind=long_term')->assertOk()->json('data.*.ref'))->toBe([$this->long->public_ref])
        ->and($this->getJson('/api/v1/marketplace/favorites?kind=short_stay')->assertOk()->json('data.*.ref'))->toBe([$this->court->public_ref])
        ->and($this->getJson('/api/v1/marketplace/favorites?kind=')->assertOk()->json('data'))->toHaveCount(2);
});

it('pagine un favori filtré sans sauter ni répéter de ligne', function (): void {
    $autre = M::annonce($this->org, ['title' => 'Autre long', 'kind' => ListingKind::LongTerm, 'price_unit' => PriceUnit::Month]);
    Carbon::setTestNow('2026-12-22 11:00:00');
    $this->putJson("/api/v1/marketplace/favorites/{$autre->public_ref}")->assertNoContent();

    $page1 = $this->getJson('/api/v1/marketplace/favorites?kind=long_term&per_page=1')->assertOk();
    $page2 = $this->getJson('/api/v1/marketplace/favorites?kind=long_term&per_page=1&cursor='.$page1->json('meta.next_cursor'))->assertOk();

    expect($page1->json('data.*.ref'))->toBe([$autre->public_ref])->and($page1->json('meta.has_more'))->toBeTrue()
        ->and($page2->json('data.*.ref'))->toBe([$this->long->public_ref])->and($page2->json('meta.has_more'))->toBeFalse();
});

it('n\'affiche que les favoris du compte, filtre ou non', function (): void {
    $autre = M::voyageur();
    $this->actingAs($autre);
    $this->putJson("/api/v1/marketplace/favorites/{$this->court->public_ref}")->assertNoContent();

    expect($this->getJson('/api/v1/marketplace/favorites?kind=long_term')->assertOk()->json('data'))->toBe([])
        ->and($this->getJson('/api/v1/marketplace/favorites')->assertOk()->json('data.*.ref'))->toBe([$this->court->public_ref])
        ->and($this->getJson('/api/v1/marketplace/favorites')->json('data.0.favorited_at'))->toBe('2026-12-22T10:30:00+00:00');
});

it('ne montre plus un favori dont l\'annonce n\'est plus publiée', function (): void {
    C::dans($this->org, fn () => $this->long->forceFill(['status' => ListingStatus::Archived])->save());

    expect($this->getJson('/api/v1/marketplace/favorites?kind=long_term')->assertOk()->json('data'))->toBe([])
        ->and($this->getJson('/api/v1/marketplace/favorites')->assertOk()->json('data.*.ref'))->toBe([$this->court->public_ref])
        ->and(ListingFavorite::query()->count())->toBe(2);
});

it('renvoie favorited_at null hors des favoris', function (): void {
    expect($this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data.*.favorited_at'))->each->toBeNull();
});

it('refuse un filtre de genre invalide et exige toujours le compte', function (string $requete): void {
    $this->getJson("/api/v1/marketplace/favorites?{$requete}")->assertUnprocessable()->assertJsonValidationErrors('kind');
})->with(['kind=villa', 'kind[]=long_term', 'kind=LONG_TERM']);

it('refuse le filtre sans jeton', function (): void {
    auth()->forgetGuards();
    app('auth')->forgetGuards();

    $this->withHeaders([])->getJson('/api/v1/marketplace/favorites?kind=long_term')->assertUnauthorized();
});
