<?php

declare(strict_types=1);

use App\Modules\Bookings\Enums\BookingSource;
use App\Modules\Bookings\Enums\BookingStatus;
use App\Modules\Bookings\Events\BookingCancelled;
use App\Modules\Bookings\Events\BookingConfirmed;
use App\Modules\Bookings\Events\BookingCreated;
use App\Modules\Bookings\Models\Booking;
use App\Modules\Listings\Enums\CancellationPolicy;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\AcrossOrganizations;
use Illuminate\Support\Facades\Event;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Bookings\BookingsContext as B;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->travelTo(B::AUJOURDHUI);
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org, ['price_minor' => 9000, 'capacity' => 4, 'min_nights' => 2, 'cancellation_policy' => CancellationPolicy::Moderate]);
    $this->titulaire = C::titulaire($this->org);
    $this->voyageur = M::voyageur();
    $this->actingAs($this->titulaire);
});

/**
 * @param  array<string, mixed>  $corps
 * @return array<string, mixed>
 */
function corpsAgence(array $corps = []): array
{
    return [
        'listing_ref' => test()->annonce->public_ref, 'check_in' => '2026-12-18', 'check_out' => '2026-12-21', 'guests' => 2,
        'first_name' => 'Aïcha', 'last_name' => 'Bamba', 'email' => 'Aicha.Bamba@exemple.fr', 'phone' => '06 12 34 56 78', 'notes' => "Arrivée vers 18 h.\nPrévoir un lit bébé.",
        ...$corps,
    ];
}

function saisir(array $corps = [], string $cle = 'cle-agence-0001'): TestResponse
{
    return test()->postJson(C::url(test()->org, '/bookings'), corpsAgence($corps), ['Idempotency-Key' => $cle]);
}

function enBase(string $id): Booking
{
    return AcrossOrganizations::query(Booking::class)->findOrFail($id);
}

it('exige un jeton, la bonne organisation et le rôle owner, admin ou manager sur chaque route de l\'agence', function (): void {
    $reservation = B::enAttente($this->org, $this->annonce, $this->voyageur->id);
    $id = $reservation->id;
    $routes = [
        ['get', C::url($this->org, "/bookings/{$id}"), []],
        ['post', C::url($this->org, '/bookings/quote'), corpsAgence()],
        ['post', C::url($this->org, '/bookings'), corpsAgence()],
        ['post', C::url($this->org, "/bookings/{$id}/cancel"), ['reason' => 'other']],
        ['post', C::url($this->org, "/bookings/{$id}/mark-paid"), []],
    ];

    auth()->forgetGuards();
    foreach ($routes as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps, ['Idempotency-Key' => 'cle-agence-0002'])->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($routes as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps, ['Idempotency-Key' => 'cle-agence-0002'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, $this->voyageur);
    foreach ($routes as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps, ['Idempotency-Key' => 'cle-agence-0002'])->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    expect(enBase($id)->status)->toBe(BookingStatus::PendingPayment);
});

it('ne laisse jamais lire, annuler ni encaisser la réservation d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $etrangere = B::enAttente($autre, M::annonce($autre), $this->voyageur->id);
    $base = C::url($this->org, "/bookings/{$etrangere->id}");

    $this->getJson($base)->assertNotFound()->assertJsonPath('code', 'booking_not_found');
    $this->postJson("{$base}/cancel", ['reason' => 'other'])->assertNotFound()->assertJsonPath('code', 'booking_not_found');
    $this->postJson("{$base}/mark-paid")->assertNotFound()->assertJsonPath('code', 'booking_not_found');
    $this->getJson(C::url($this->org, '/bookings/'.fake()->uuid()))->assertNotFound();
    $this->getJson(C::url($this->org, '/bookings/pas-un-uuid'))->assertNotFound();

    expect(enBase($etrangere->id)->status)->toBe(BookingStatus::PendingPayment);
});

describe('fiche', function (): void {
    it('rend la réservation avec ses montants, son origine, la ville et l\'aperçu d\'annulation', function (): void {
        $this->voyageur->forceFill(['name' => 'Mehdi Saïdi'])->save();
        $reservation = B::reservation($this->org, $this->annonce, $this->voyageur->id, [
            'check_in' => '2026-12-06', 'check_out' => '2026-12-09', 'nightly_minor' => 15000, 'subtotal_minor' => 45000, 'service_fee_minor' => 3600, 'total_minor' => 48600, 'service_fee_basis_points' => 800,
            'confirmed_at' => now()->subDay(),
        ]);

        $data = $this->getJson(C::url($this->org, "/bookings/{$reservation->id}"))->assertOk()->json('data');

        expect($data)->toMatchArray([
            'id' => $reservation->id, 'status' => 'confirmed', 'source' => 'traveler', 'nights' => 3, 'guests' => 2, 'cancellation_policy' => 'moderate', 'service_fee_rate' => 800,
            'nightly' => ['amount' => 15000, 'currency' => 'EUR'], 'subtotal' => ['amount' => 45000, 'currency' => 'EUR'], 'service_fee' => ['amount' => 3600, 'currency' => 'EUR'],
            'total' => ['amount' => 48600, 'currency' => 'EUR'], 'traveler' => ['first_name' => 'Mehdi'], 'cancelled_at' => null, 'refund' => null,
        ])
            ->and($data['listing']['ref'])->toBe($this->annonce->public_ref)->and($data['listing']['city'])->toBeString()
            ->and($data['confirmed_at'])->not->toBeNull()->and($data['created_at'])->not->toBeNull()
            ->and($data['cancellation'])->toBe([
                'policy' => 'moderate', 'rules' => [['min_days' => 5, 'percent' => 100]], 'cancellable' => true, 'days_until_arrival' => 15, 'refund_percent' => 100,
                'refund' => ['amount' => 48600, 'currency' => 'EUR'],
            ])
            ->and(json_encode($data))->not->toContain($this->voyageur->id)->not->toContain($this->voyageur->email)->not->toContain($this->org->id)->not->toContain('Saïdi');
    });

    it('n\'annonce aucun remboursement avant paiement et refuse l\'annulation d\'un séjour commencé', function (): void {
        $enAttente = B::enAttente($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-12-06', 'check_out' => '2026-12-09']);
        $commence = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-11-20', 'check_out' => '2026-11-24']);

        $this->getJson(C::url($this->org, "/bookings/{$enAttente->id}"))->assertOk()->assertJsonPath('data.cancellation.refund.amount', 0)->assertJsonPath('data.cancellation.cancellable', true)->assertJsonPath('data.expires_at', fn ($v): bool => $v !== null);
        $this->getJson(C::url($this->org, "/bookings/{$commence->id}"))->assertOk()->assertJsonPath('data.cancellation.cancellable', false);
    });

    it('sert la liste avec les mêmes champs, sans aperçu d\'annulation', function (): void {
        B::reservation($this->org, $this->annonce, $this->voyageur->id);

        $ligne = $this->getJson(C::url($this->org, '/bookings'))->assertOk()->json('data.0');

        expect($ligne)->toHaveKeys(['source', 'nightly', 'service_fee_rate', 'created_at', 'confirmed_at', 'expires_at', 'cancellation_policy'])->not->toHaveKey('cancellation');
    });
});

describe('devis', function (): void {
    it('tarife au prix de l\'annonce, avec le taux de frais, sans écrire', function (): void {
        config(['marketplace.service_fee_basis_points' => 800]);

        $devis = $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence())->assertOk()->json('data');

        expect($devis)->toBe([
            'nights' => 3, 'nightly' => ['amount' => 9000, 'currency' => 'EUR'], 'subtotal' => ['amount' => 27000, 'currency' => 'EUR'], 'service_fee' => ['amount' => 2160, 'currency' => 'EUR'],
            'total' => ['amount' => 29160, 'currency' => 'EUR'], 'cancellation_policy' => 'moderate', 'available' => true, 'service_fee_rate' => 800, 'conflict_reference' => null,
        ])->and(AcrossOrganizations::query(Booking::class)->count())->toBe(0);
    });

    it('applique le prix par nuit négocié et signale le séjour qui chevauche', function (): void {
        $existante = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-12-20', 'check_out' => '2026-12-23']);

        $devis = $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence(['nightly_price_minor' => 12050]))->assertOk()->json('data');

        expect($devis['nightly']['amount'])->toBe(12050)->and($devis['subtotal']['amount'])->toBe(36150)->and($devis['available'])->toBeFalse()->and($devis['conflict_reference'])->toBe($existante->reference);
    });

    it('refuse une annonce d\'une autre organisation ou non publiée, comme une annonce inconnue', function (): void {
        $autre = C::organisation();
        $brouillon = M::annonce($this->org, [], ListingStatus::Draft);

        $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence(['listing_ref' => M::annonce($autre)->public_ref]))->assertNotFound()->assertJsonPath('code', 'listing_not_found');
        $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence(['listing_ref' => $brouillon->public_ref]))->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    });

    it('valide la saisie en liste blanche', function (array $corps, string $champ): void {
        $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence($corps))->assertUnprocessable()->assertJsonValidationErrors([$champ]);
    })->with([
        'prix nul' => [['nightly_price_minor' => 0], 'nightly_price_minor'],
        'prix décimal' => [['nightly_price_minor' => 12.5], 'nightly_price_minor'],
        'prix démesuré' => [['nightly_price_minor' => 100_000_001], 'nightly_price_minor'],
        'arrivée passée' => [['check_in' => '2026-11-20'], 'check_in'],
        'départ avant l\'arrivée' => [['check_out' => '2026-12-18'], 'check_out'],
        'référence invalide' => [['listing_ref' => 'A/../B'], 'listing_ref'],
        'voyageurs nuls' => [['guests' => 0], 'guests'],
    ]);

    it('applique les règles de l\'annonce : capacité et nuits minimales', function (): void {
        $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence(['guests' => 5]))->assertUnprocessable()->assertJsonPath('code', 'guests_exceed_capacity');
        $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence(['check_out' => '2026-12-19']))->assertUnprocessable()->assertJsonPath('code', 'min_nights_not_met');
    });
});

describe('création', function (): void {
    it('crée une réservation en attente de paiement, tarifée par le serveur et rattachée à l\'agence', function (): void {
        Event::fake([BookingCreated::class]);
        config(['marketplace.service_fee_basis_points' => 800]);

        $reponse = saisir(['nightly_price_minor' => 15000])->assertCreated();
        $data = $reponse->json('data');
        $base = enBase($data['id']);

        expect($data)->toMatchArray([
            'status' => 'pending_payment', 'source' => 'agency', 'nights' => 3, 'guests' => 2, 'reference' => 'SB-2026-000001', 'traveler' => ['first_name' => 'Aïcha'], 'service_fee_rate' => 800,
            'nightly' => ['amount' => 15000, 'currency' => 'EUR'], 'subtotal' => ['amount' => 45000, 'currency' => 'EUR'], 'service_fee' => ['amount' => 3600, 'currency' => 'EUR'],
            'total' => ['amount' => 48600, 'currency' => 'EUR'], 'cancellation_policy' => 'moderate',
        ])
            ->and(now()->addMinutes(1440)->equalTo($data['expires_at']))->toBeTrue()
            ->and($base->source)->toBe(BookingSource::Agency)->and($base->user_id)->toBe($this->titulaire->id)->and($base->organization_id)->toBe($this->org->id)
            ->and([$base->guest_first_name, $base->guest_last_name, $base->guest_email, $base->guest_phone, $base->guest_notes])->toBe(['Aïcha', 'Bamba', 'aicha.bamba@exemple.fr', '06 12 34 56 78', "Arrivée vers 18 h.\nPrévoir un lit bébé."])
            ->and($data['cancellation']['cancellable'])->toBeTrue();
        Event::assertDispatched(BookingCreated::class, fn (BookingCreated $e): bool => $e->bookingId === $data['id'] && $e->organizationId === $this->org->id);
    });

    it('tarife au prix de l\'annonce sans prix négocié et ne confirme jamais sans règlement', function (): void {
        $data = saisir()->assertCreated()->json('data');

        expect($data['nightly']['amount'])->toBe(9000)->and($data['total']['amount'])->toBe(27000)->and($data['status'])->toBe('pending_payment')
            ->and(AcrossOrganizations::query(Booking::class)->where('status', 'confirmed')->count())->toBe(0);
    });

    it('ignore tout champ serveur envoyé par le client', function (): void {
        $autre = C::organisation();

        $data = saisir([
            'status' => 'confirmed', 'total_minor' => 1, 'subtotal_minor' => 1, 'service_fee_minor' => 1, 'user_id' => $this->voyageur->id, 'organization_id' => $autre->id,
            'source' => 'traveler', 'refund_minor' => 5, 'expires_at' => '2030-01-01 00:00:00',
        ])->assertCreated()->json('data');
        $base = enBase($data['id']);

        expect($base->status)->toBe(BookingStatus::PendingPayment)->and($base->total_minor)->toBe(27000)->and($base->user_id)->toBe($this->titulaire->id)
            ->and($base->organization_id)->toBe($this->org->id)->and($base->source)->toBe(BookingSource::Agency)->and($base->refund_minor)->toBeNull();
    });

    it('rejoue la même clé sans doublon et refuse un autre contenu', function (): void {
        $premiere = saisir()->assertCreated()->json('data.id');
        $rejeu = saisir()->assertOk()->json('data.id');

        expect($rejeu)->toBe($premiere)->and(AcrossOrganizations::query(Booking::class)->count())->toBe(1);
        saisir(['guests' => 3])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
        saisir(['first_name' => 'Autre'])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
    });

    it('exige la clé d\'idempotence', function (): void {
        $this->postJson(C::url($this->org, '/bookings'), corpsAgence())->assertUnprocessable()->assertJsonPath('code', 'bookings_idempotency_key_required');
        $this->postJson(C::url($this->org, '/bookings'), corpsAgence(), ['Idempotency-Key' => 'court'])->assertUnprocessable()->assertJsonPath('code', 'bookings_idempotency_key_required');
    });

    it('refuse un séjour qui chevauche une réservation, en nommant sa référence', function (): void {
        $existante = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-12-20', 'check_out' => '2026-12-23']);

        saisir()->assertConflict()->assertJsonPath('code', 'dates_unavailable')->assertJsonPath('reference', $existante->reference)
            ->assertJsonPath('detail', "Ces dates chevauchent la réservation {$existante->reference} sur cet hébergement.");
        saisir(['check_in' => '2026-12-23', 'check_out' => '2026-12-26'], 'cle-agence-0003')->assertCreated();
        expect(AcrossOrganizations::query(Booking::class)->count())->toBe(2);
    });

    it('refuse l\'annonce d\'une autre organisation sans rien créer', function (): void {
        $autre = C::organisation();

        saisir(['listing_ref' => M::annonce($autre)->public_ref])->assertNotFound()->assertJsonPath('code', 'listing_not_found');
        expect(AcrossOrganizations::query(Booking::class)->count())->toBe(0);
    });

    it('valide le voyageur et le séjour', function (array $corps, string $champ): void {
        saisir($corps)->assertUnprocessable()->assertJsonValidationErrors([$champ]);
        expect(AcrossOrganizations::query(Booking::class)->count())->toBe(0);
    })->with([
        'prénom absent' => [['first_name' => ''], 'first_name'],
        'prénom balisé' => [['first_name' => '<b>Aïcha</b>'], 'first_name'],
        'nom trop long' => [['last_name' => str_repeat('a', 61)], 'last_name'],
        'e-mail invalide' => [['email' => 'pas-un-email'], 'email'],
        'téléphone invalide' => [['phone' => 'appelez-moi'], 'phone'],
        'notes balisées' => [['notes' => '<script>alert(1)</script>'], 'notes'],
        'notes trop longues' => [['notes' => str_repeat('a', 501)], 'notes'],
        'arrivée passée' => [['check_in' => '2026-11-20'], 'check_in'],
        'prix négocié nul' => [['nightly_price_minor' => 0], 'nightly_price_minor'],
    ]);

    it('autorise les noms composés et les champs facultatifs vides', function (): void {
        $data = saisir(['first_name' => 'Jean-Pierre', 'last_name' => "N'Diaye", 'phone' => null, 'notes' => null])->assertCreated()->json('data');
        $base = enBase($data['id']);

        expect($base->guest_phone)->toBeNull()->and($base->guest_notes)->toBeNull()->and($data['traveler']['first_name'])->toBe('Jean-Pierre');
    });

    it('ne compte pas dans les plafonds de réservations en attente d\'un voyageur', function (): void {
        foreach (['2026-12-18', '2026-12-22', '2026-12-26'] as $i => $debut) {
            saisir(['check_in' => $debut, 'check_out' => now()->parse($debut)->addDays(2)->toDateString()], "cle-agence-100{$i}")->assertCreated();
        }

        expect(AcrossOrganizations::query(Booking::class)->count())->toBe(3);
    });

    it('reste invisible du compte du membre côté voyageur', function (): void {
        $id = saisir()->assertCreated()->json('data.id');
        C::changerDeCompte($this, $this->titulaire);

        $this->getJson('/api/v1/marketplace/bookings')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson("/api/v1/marketplace/bookings/{$id}")->assertNotFound();
        $this->postJson("/api/v1/marketplace/bookings/{$id}/cancel")->assertNotFound();
        expect(enBase($id)->status)->toBe(BookingStatus::PendingPayment);
    });

    it('bloque les dates pour les voyageurs et masque les coordonnées dans le journal', function (): void {
        saisir()->assertCreated();

        C::changerDeCompte($this, $this->voyageur);
        $this->postJson('/api/v1/marketplace/bookings', ['listing_ref' => $this->annonce->public_ref, 'check_in' => '2026-12-19', 'check_out' => '2026-12-21', 'guests' => 1], ['Idempotency-Key' => str_repeat('v', 16)])
            ->assertConflict()->assertJsonPath('code', 'dates_unavailable')->assertJsonMissingPath('reference');

        $journal = C::dans($this->org, fn (): string => AuditLog::query()->where('subject_type', 'booking')->get()->toJson());
        expect($journal)->not->toContain('aicha.bamba@exemple.fr')->not->toContain('Bamba')->not->toContain('06 12 34 56 78');
    });

    it('limite les écritures de l\'agence par membre', function (): void {
        for ($i = 0; $i < 120; $i++) {
            $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence())->assertOk();
        }

        $this->postJson(C::url($this->org, '/bookings/quote'), corpsAgence())->assertStatus(429);
    });
});

describe('annulation par l\'agence', function (): void {
    function annulerParAgence(string $id, string $motif = 'traveler_request'): TestResponse
    {
        return test()->postJson(C::url(test()->org, "/bookings/{$id}/cancel"), ['reason' => $motif]);
    }

    it('rembourse selon la politique figée et mémorise le motif', function (string $motif, string $attendu): void {
        Event::fake([BookingCancelled::class]);
        $reservation = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-12-06', 'check_out' => '2026-12-09', 'total_minor' => 48600, 'subtotal_minor' => 48600]);

        $data = annulerParAgence($reservation->id, $motif)->assertOk()->json('data');

        expect($data['status'])->toBe('cancelled')->and($data['cancel_reason'])->toBe($attendu)->and($data['refund'])->toBe(['amount' => 48600, 'currency' => 'EUR'])
            ->and($data['cancelled_at'])->not->toBeNull()->and($data['cancellation']['cancellable'])->toBeFalse();
        Event::assertDispatched(BookingCancelled::class, fn (BookingCancelled $e): bool => $e->bookingId === $reservation->id && $e->reason === $attendu && $e->refundMinor === 48600);
    })->with([
        'demande du voyageur' => ['traveler_request', 'agency_traveler_request'],
        'hébergement indisponible' => ['unit_unavailable', 'agency_unit_unavailable'],
        'autre motif' => ['other', 'agency_other'],
    ]);

    it('applique le palier de la politique et rien pour une réservation non payée', function (): void {
        $tardive = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-11-24', 'check_out' => '2026-11-26', 'total_minor' => 27000]);
        $enAttente = B::enAttente($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-12-10', 'check_out' => '2026-12-12']);

        annulerParAgence($tardive->id)->assertOk()->assertJsonPath('data.refund.amount', 0);
        annulerParAgence($enAttente->id)->assertOk()->assertJsonPath('data.refund.amount', 0)->assertJsonPath('data.status', 'cancelled');
    });

    it('autorise le jour de l\'arrivée et refuse un séjour commencé, terminé ou déjà annulé', function (): void {
        $aujourdhui = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['check_in' => '2026-11-21', 'check_out' => '2026-11-23']);
        annulerParAgence($aujourdhui->id)->assertOk()->assertJsonPath('data.refund.amount', 0);

        foreach ([[BookingStatus::Confirmed, '2026-11-20', '2026-11-24'], [BookingStatus::Completed, '2026-12-10', '2026-12-12'], [BookingStatus::Cancelled, '2026-12-14', '2026-12-16']] as $i => [$statut, $debut, $fin]) {
            $reservation = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['status' => $statut, 'check_in' => $debut, 'check_out' => $fin, 'cancelled_at' => $statut === BookingStatus::Cancelled ? now() : null]);

            annulerParAgence($reservation->id)->assertConflict()->assertJsonPath('code', 'booking_not_cancellable');
        }
    });

    it('exige un motif de la liste blanche', function (): void {
        $reservation = B::reservation($this->org, $this->annonce, $this->voyageur->id);

        $this->postJson(C::url($this->org, "/bookings/{$reservation->id}/cancel"), [])->assertUnprocessable()->assertJsonValidationErrors(['reason']);
        $this->postJson(C::url($this->org, "/bookings/{$reservation->id}/cancel"), ['reason' => 'traveler_cancelled'])->assertUnprocessable()->assertJsonValidationErrors(['reason']);
        expect(enBase($reservation->id)->status)->toBe(BookingStatus::Confirmed);
    });

    it('libère les dates', function (): void {
        $id = saisir()->assertCreated()->json('data.id');
        saisir([], 'cle-agence-0009')->assertStatus(409);

        annulerParAgence($id)->assertOk();

        saisir([], 'cle-agence-0010')->assertCreated();
    });
});

describe('encaissement par l\'agence', function (): void {
    it('confirme une réservation en attente et prévient par événement', function (): void {
        Event::fake([BookingConfirmed::class]);
        $reservation = B::enAttente($this->org, $this->annonce, $this->voyageur->id, ['source' => BookingSource::Agency, 'check_in' => '2026-12-06', 'check_out' => '2026-12-09']);

        $data = $this->postJson(C::url($this->org, "/bookings/{$reservation->id}/mark-paid"))->assertOk()->json('data');

        expect($data['status'])->toBe('confirmed')->and($data['confirmed_at'])->not->toBeNull()->and($data['expires_at'])->toBeNull();
        Event::assertDispatched(BookingConfirmed::class, fn (BookingConfirmed $e): bool => $e->bookingId === $reservation->id);
    });

    it('refuse de confirmer une réservation voyageur, qui n\'attend que son paiement', function (): void {
        $reservation = B::enAttente($this->org, $this->annonce, $this->voyageur->id, ['source' => BookingSource::Traveler]);

        $this->postJson(C::url($this->org, "/bookings/{$reservation->id}/mark-paid"))->assertConflict()->assertJsonPath('code', 'booking_not_confirmable');
        expect(enBase($reservation->id)->status)->toBe(BookingStatus::PendingPayment);
    });

    it('est rejouable', function (): void {
        $reservation = B::enAttente($this->org, $this->annonce, $this->voyageur->id, ['source' => BookingSource::Agency]);

        $this->postJson(C::url($this->org, "/bookings/{$reservation->id}/mark-paid"))->assertOk();
        $this->postJson(C::url($this->org, "/bookings/{$reservation->id}/mark-paid"))->assertOk()->assertJsonPath('data.status', 'confirmed');
    });

    it('refuse une réservation expirée ou annulée', function (): void {
        $perimee = B::enAttente($this->org, $this->annonce, $this->voyageur->id, ['source' => BookingSource::Agency, 'expires_at' => now()->subMinute(), 'check_in' => '2026-12-01', 'check_out' => '2026-12-03']);
        $annulee = B::reservation($this->org, $this->annonce, $this->voyageur->id, ['source' => BookingSource::Agency, 'status' => BookingStatus::Cancelled, 'cancelled_at' => now(), 'check_in' => '2026-12-14', 'check_out' => '2026-12-16']);

        $this->postJson(C::url($this->org, "/bookings/{$perimee->id}/mark-paid"))->assertConflict()->assertJsonPath('code', 'booking_not_confirmable');
        $this->postJson(C::url($this->org, "/bookings/{$annulee->id}/mark-paid"))->assertConflict()->assertJsonPath('code', 'booking_not_confirmable');
    });

    it('accompagne le parcours complet : saisie, encaissement puis annulation remboursée', function (): void {
        $id = saisir(['check_in' => '2026-12-18', 'check_out' => '2026-12-21'])->assertCreated()->json('data.id');

        $this->postJson(C::url($this->org, "/bookings/{$id}/mark-paid"))->assertOk()->assertJsonPath('data.status', 'confirmed');
        $this->postJson(C::url($this->org, "/bookings/{$id}/cancel"), ['reason' => 'traveler_request'])->assertOk()->assertJsonPath('data.refund.amount', 27000);
    });
});
