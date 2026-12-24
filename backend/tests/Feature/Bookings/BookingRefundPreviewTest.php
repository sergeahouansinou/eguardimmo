<?php

declare(strict_types=1);

use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Listings\Enums\CancellationPolicy;
use Tests\Feature\Bookings\BookingsContext as B;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->travelTo(B::AUJOURDHUI);
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
    $this->moi = M::voyageur();
    $this->actingAs($this->moi);
});

it('annonce avant l\'annulation le remboursement que l\'annulation donnerait', function (CancellationPolicy $politique, int $jours, int $pourcent, int $estime): void {
    $arrivee = now()->startOfDay()->addDays($jours);
    $reservation = B::reservation($this->org, $this->annonce, $this->moi->id, [
        'cancellation_policy' => $politique, 'check_in' => $arrivee->toDateString(), 'check_out' => $arrivee->addDays(3)->toDateString(), 'total_minor' => 27000, 'subtotal_minor' => 27000,
    ]);

    $apercu = $this->getJson("/api/v1/marketplace/bookings/{$reservation->id}")->assertOk();
    $annulation = $this->postJson("/api/v1/marketplace/bookings/{$reservation->id}/cancel")->assertOk();

    expect($apercu->json('data.refund_percent'))->toBe($pourcent)
        ->and($apercu->json('data.refund_estimate'))->toBe(['amount' => $estime, 'currency' => 'EUR'])
        ->and($annulation->json('data.refund'))->toBe($apercu->json('data.refund_estimate'))
        ->and($annulation->json('data.refund_percent'))->toBeNull()
        ->and($annulation->json('data.refund_estimate'))->toBeNull();
})->with([
    'flexible, 2 jours' => [CancellationPolicy::Flexible, 2, 100, 27000],
    'modérée, 5 jours' => [CancellationPolicy::Moderate, 5, 100, 27000],
    'modérée, 4 jours' => [CancellationPolicy::Moderate, 4, 0, 0],
    'stricte, 7 jours' => [CancellationPolicy::Strict, 7, 50, 13500],
    'stricte, 6 jours' => [CancellationPolicy::Strict, 6, 0, 0],
]);

it('ne promet rien pour une réservation jamais payée, même si la politique rembourserait', function (): void {
    $reservation = B::enAttente($this->org, $this->annonce, $this->moi->id, ['cancellation_policy' => CancellationPolicy::Flexible, 'check_in' => '2026-12-20', 'check_out' => '2026-12-23']);

    $this->getJson("/api/v1/marketplace/bookings/{$reservation->id}")->assertOk()
        ->assertJsonPath('data.refund_percent', 100)
        ->assertJsonPath('data.refund_estimate.amount', 0);
});

it('n\'annonce aucun aperçu quand l\'annulation est impossible', function (BookingStatus $statut, string $arrivee, string $depart): void {
    $reservation = B::reservation($this->org, $this->annonce, $this->moi->id, ['status' => $statut, 'check_in' => $arrivee, 'check_out' => $depart]);

    $this->getJson('/api/v1/marketplace/bookings')->assertOk()
        ->assertJsonPath('data.0.id', $reservation->id)
        ->assertJsonPath('data.0.refund_percent', null)
        ->assertJsonPath('data.0.refund_estimate', null);
})->with([
    'arrivée aujourd\'hui' => [BookingStatus::Confirmed, '2026-11-21', '2026-11-24'],
    'terminée' => [BookingStatus::Completed, '2026-11-01', '2026-11-04'],
    'annulée' => [BookingStatus::Cancelled, '2026-12-20', '2026-12-23'],
]);
