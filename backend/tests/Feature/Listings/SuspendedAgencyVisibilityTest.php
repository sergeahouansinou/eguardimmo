<?php

declare(strict_types=1);

use App\Modules\Bookings\Models\Booking;
use App\Modules\Listings\Models\ListingFavorite;
use App\Modules\Organizations\Enums\SuspensionReason;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Bookings\BookingsContext as B;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Listings\VideoContext as V;
use Tests\Feature\Properties\PropertiesContext as C;

const CARTE_SUSPENSION = 'south=45.6&west=4.7&north=45.9&east=5.0';

beforeEach(function (): void {
    $this->travelTo(B::AUJOURDHUI);
    M::semer();
    Storage::fake('listing_videos');
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
    $this->video = V::deposee($this->org, $this->annonce);
    $this->moi = M::voyageur();
    ListingFavorite::query()->create(['user_id' => $this->moi->id, 'listing_id' => $this->annonce->id]);
    $this->suspendre = fn () => $this->org->forceFill(['suspended_at' => now(), 'suspension_reason' => SuspensionReason::Security])->save();
});

it('retire les annonces et vidéos d\'une organisation suspendue des listes publiques, sans toucher les autres', function (): void {
    $autre = C::organisation();
    $visible = M::annonce($autre);
    $videoVisible = V::deposee($autre, $visible);
    ($this->suspendre)();

    expect($this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data.*.ref'))->toBe([$visible->public_ref])
        ->and($this->getJson('/api/v1/marketplace/listings/map?'.CARTE_SUSPENSION)->assertOk()->json('data.*.ref'))->toBe([$visible->public_ref])
        ->and($this->getJson('/api/v1/marketplace/videos')->assertOk()->json('data.*.ref'))->toBe([$videoVisible->public_ref]);

    $this->getJson('/api/v1/marketplace/listings/count')->assertOk()->assertJsonPath('data.count', 1);
    $this->actingAs($this->moi)->getJson('/api/v1/marketplace/favorites')->assertOk()->assertJsonPath('data', []);
});

it('répond 404 sur chaque lecture publique d\'une organisation suspendue', function (string $chemin): void {
    $url = '/api/v1/marketplace'.strtr($chemin, ['{annonce}' => $this->annonce->public_ref, '{video}' => $this->video->public_ref]);
    ($this->suspendre)();

    $this->getJson($url)->assertNotFound();
})->with([
    '/listings/{annonce}',
    '/listings/{annonce}/reviews',
    '/listings/{annonce}/photos/01950000-0000-7000-8000-000000000000',
    '/listings/{annonce}/availability?from=2026-12-01&to=2026-12-05',
    '/videos/{video}',
    '/videos/{video}/comments',
    '/videos/{video}/stream',
    '/videos/{video}/poster',
]);

it('refuse toute action d\'un voyageur sur une annonce ou une vidéo d\'une organisation suspendue', function (string $methode, string $chemin, array $corps): void {
    $url = '/api/v1/marketplace'.strtr($chemin, ['{annonce}' => $this->annonce->public_ref, '{video}' => $this->video->public_ref]);
    ($this->suspendre)();

    $this->actingAs($this->moi)->json($methode, $url, $corps)->assertNotFound();
})->with([
    'devis' => ['POST', '/listings/{annonce}/quote', ['check_in' => '2026-12-10', 'check_out' => '2026-12-13', 'guests' => 2]],
    'favori lu' => ['GET', '/favorites/{annonce}', []],
    'favori ajouté' => ['PUT', '/favorites/{annonce}', []],
    'mon avis' => ['GET', '/listings/{annonce}/reviews/mine', []],
    'avis' => ['POST', '/listings/{annonce}/reviews', ['rating' => 5]],
    'signalement' => ['POST', '/listings/{annonce}/reports', ['target' => 'listing', 'reason' => 'scam']],
    'visite' => ['POST', '/listings/{annonce}/visit-requests', ['requested_slot' => 'Samedi matin', 'message' => 'Bonjour']],
    'j\'aime' => ['PUT', '/videos/{video}/like', []],
    'enregistrement' => ['PUT', '/videos/{video}/save', []],
    'partage' => ['POST', '/videos/{video}/share', []],
    'commentaire' => ['POST', '/videos/{video}/comments', ['text' => 'Bonjour']],
    'signalement de vidéo' => ['POST', '/videos/{video}/reports', ['reason' => 'other']],
]);

it('ne crée aucune réservation sur une annonce d\'une organisation suspendue', function (): void {
    ($this->suspendre)();

    $this->actingAs($this->moi)->postJson('/api/v1/marketplace/bookings', B::corps($this->annonce), ['Idempotency-Key' => (string) Str::uuid()])
        ->assertNotFound()->assertJsonPath('code', 'listing_not_found');

    expect(Booking::query()->withoutGlobalScopes()->count())->toBe(0);
});

it('rend tout visible à la réactivation', function (): void {
    ($this->suspendre)();
    $this->org->forceFill(['suspended_at' => null, 'suspension_reason' => null])->save();

    $this->getJson("/api/v1/marketplace/listings/{$this->annonce->public_ref}")->assertOk();
    $this->getJson("/api/v1/marketplace/videos/{$this->video->public_ref}")->assertOk();
});
