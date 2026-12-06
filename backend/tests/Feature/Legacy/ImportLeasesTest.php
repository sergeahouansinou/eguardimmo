<?php

declare(strict_types=1);

use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Events\LeaseSigned;
use App\Modules\Leases\Events\LeaseTerminated;
use App\Modules\Leases\Models\Lease;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Queue;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyRentalDatabase as A;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse(A::AUJOURDHUI));
    A::prepare();
    $this->fr = A::agency();
});

function bailRepris(int $legacyId): Lease
{
    $id = DB::table('legacy_mappings')->where('source_table', 'user_announce')->where('source_id', (string) $legacyId)->value('target_id');

    return L::dans(test()->fr['org'], fn (): Lease => Lease::query()->with(['units', 'parties', 'terms'])->findOrFail($id));
}

function motifs(string $nature, int $legacyId): array
{
    return array_keys(array_filter(A::lastReport()[$nature]['user_announce'] ?? [], fn (array $ids): bool => in_array((string) $legacyId, $ids, true)));
}

it('reprend un bail occupé avec son lot, ses locataires, ses montants et son ancienne référence', function (): void {
    Event::fake([LeaseSigned::class, LeaseTerminated::class]);
    Notification::fake();
    Queue::fake();
    $colocataire = A::tenant($this->fr['org'], 11);
    A::lease(1, ['note' => 'Note d\'origine', 'reference_agency' => 'AG-0001']);
    Ancienne::insert('user_announce_cotenants', ['user_announce_id' => 1, 'tenant_id' => 11]);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    $bail = bailRepris(1);
    expect($bail->reference)->toBe('BL-2025-0001')
        ->and($bail->status)->toBe(LeaseStatus::Signed)
        ->and($bail->jurisdiction)->toBe('FR')
        ->and($bail->regime_key)->toBe('fr.residential.unfurnished')
        ->and($bail->starts_on->toDateString())->toBe('2026-09-01')
        ->and($bail->ends_on)->toBeNull()
        ->and($bail->tacit_renewal)->toBeTrue()
        ->and($bail->duration_months)->toBe(12)
        ->and($bail->due_day)->toBe(5)
        ->and($bail->currency)->toBe('EUR')
        ->and($bail->signed_on?->toDateString())->toBe('2025-08-20')
        ->and($bail->created_at?->toDateTimeString())->toBe('2025-08-20 09:00:00')
        ->and($bail->note)->toContain('BAIL-1')->toContain('AG-0001')->toContain('Note d\'origine')
        ->and($bail->units->sole()->unit_id)->toBe($this->fr['unit']->id)
        ->and($bail->units->sole()->is_main)->toBeTrue()
        ->and($bail->parties->pluck('party_id')->all())->toEqualCanonicalizing([$this->fr['party']->id, $colocataire->id])
        ->and($bail->terms->map(fn ($t): int => (int) $t->getRawOriginal('amount'))->sort()->values()->all())->toBe([5000, 65000, 65000])
        ->and(AuditLog::query()->where('action', 'leases.lease.imported')->sole()->metadata)->toBe(['legacy_id' => 1])
        ->and(DB::table('lease_sequences')->where('year', 2025)->value('last_value'))->toEqual(1);

    Event::assertNotDispatched(LeaseSigned::class);
    Notification::assertNothingSent();
    Queue::assertNothingPushed();
    $this->artisan('leases:verify')->assertSuccessful();
});

it('se lit par les routes de l\'organisation et du locataire', function (string $pays, string $devise, int $loyer): void {
    $agence = $pays === 'FR' ? $this->fr : A::agency($pays, 2);
    $legacy = $pays === 'FR' ? 1 : 2;
    A::lease(7, ['agency_id' => $legacy, 'announce_id' => $legacy * 10, 'announce_unit_id' => $legacy * 10, 'tenant_id' => $legacy * 10, 'rent' => $pays === 'FR' ? '650.00' : '65000.00', 'charges' => '0.00', 'security_deposit' => '0.00']);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    $id = DB::table('legacy_mappings')->where('source_table', 'user_announce')->value('target_id');
    $titulaire = L::titulaire($agence['org']);

    $this->actingAs($titulaire)->getJson("/api/v1/org/{$agence['org']->id}/leases/{$id}")
        ->assertOk()
        ->assertJsonPath('data.jurisdiction', $pays)
        ->assertJsonPath('data.currency', $devise);
    $this->actingAs($titulaire)->getJson("/api/v1/org/{$agence['org']->id}/leases")->assertOk()->assertJsonCount(1, 'data');

    auth()->forgetGuards();
    app()->forgetScopedInstances();
    app()->forgetInstance(CurrentOrganization::class);

    $this->actingAs($agence['tenant'])->getJson("/api/v1/tenant/leases/{$id}")
        ->assertOk()
        ->assertJsonPath('data.terms.0.amount', ['amount' => $loyer, 'currency' => $devise]);
})->with([
    'France' => ['FR', 'EUR', 65000],
    'Bénin' => ['BJ', 'XOF', 65000],
]);

it('termine un bail sorti au lendemain de la sortie, et au début du successeur en cas de renouvellement', function (): void {
    A::unit($this->fr['org'], 20);
    A::lease(1, ['is_in' => false, 'announce_id' => 20, 'announce_unit_id' => 20, 'go_out_date' => '2026-10-15 17:00:00', 'termination_reason' => 'tenant', 'notice_sent_date' => '2026-07-10', 'notice_due_date' => '2026-10-10']);
    A::lease(2, ['is_in' => false, 'start_date' => '2025-09-01 00:00:00', 'end_date' => '2026-09-01 00:00:00', 'go_out_date' => '2026-09-01 00:00:00']);
    A::lease(3, ['renewed_from_id' => 2, 'start_date' => '2026-09-01 00:00:00']);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    $sorti = bailRepris(1);
    expect($sorti->status)->toBe(LeaseStatus::Terminated)
        ->and($sorti->ends_on?->toDateString())->toBe('2026-10-16')
        ->and($sorti->notice_departure_on?->toDateString())->toBe('2026-10-16')
        ->and($sorti->notice_given_by?->value)->toBe('tenant')
        ->and($sorti->units->sole()->valid_to?->toDateString())->toBe('2026-10-16')
        ->and($sorti->parties->sole()->valid_to?->toDateString())->toBe('2026-10-16')
        ->and(bailRepris(2)->ends_on?->toDateString())->toBe('2026-09-01')
        ->and(motifs('anomalies', 3))->not->toContain('Lot occupé en même temps par un autre bail repris.');
});

it('reprend en annulé un bail quitté avant de commencer, et signale un lot occupé deux fois', function (): void {
    A::lease(1, ['is_in' => false, 'go_out_date' => '2026-08-01 10:00:00']);
    A::lease(2);
    A::lease(3);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    expect(bailRepris(1)->status)->toBe(LeaseStatus::Cancelled)
        ->and(bailRepris(1)->ends_on)->toBeNull()
        ->and(motifs('anomalies', 3))->toContain('Lot occupé en même temps par un autre bail repris.');
});

it('multiplie le loyer en colocation, arrondit les francs à décimales et signale les valeurs par défaut', function (): void {
    $bj = A::agency('BJ', 2);
    A::unit($bj['org'], 21, 'BJ', 3);
    A::lease(1, ['agency_id' => 2, 'announce_id' => 21, 'announce_unit_id' => 21, 'tenant_id' => 20, 'bedroom_number' => 3, 'rent' => '10000.50', 'charges' => '2000.00',
        'start_date' => null, 'enter_date' => '2026-02-10 08:00:00', 'end_date' => null, 'rent_paid_at' => 31, 'bail_type' => 'meuble']);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    $bail = L::dans($bj['org'], fn (): Lease => Lease::query()->with('terms')->sole());
    expect($bail->currency)->toBe('XOF')
        ->and($bail->regime_key)->toBe('bj.legacy')
        ->and($bail->starts_on->toDateString())->toBe('2026-02-10')
        ->and($bail->due_day)->toBe(28)
        ->and($bail->duration_months)->toBe(12)
        ->and($bail->terms->map(fn ($t): int => (int) $t->getRawOriginal('amount'))->sort()->values()->all())->toBe([650, 2000, 30003]);

    expect(motifs('anomalies', 1))->toContain('Date de début absente : la date d\'entrée est retenue.')
        ->toContain('Montant du bail à décimales arrondi à la précision de la devise.')
        ->toContain('Colocation : loyer repris multiplié par le nombre de chambres.')
        ->toContain('Jour d\'échéance après le 28 : ramené au 28.');
});

it('ne rattache jamais à un bail un lot ou un locataire d\'une autre organisation', function (): void {
    A::agency('FR', 2);
    A::lease(1, ['tenant_id' => 20]);
    A::lease(2, ['announce_id' => 20, 'announce_unit_id' => 20]);
    A::lease(3);
    Ancienne::insert('user_announce_cotenants', ['user_announce_id' => 3, 'tenant_id' => 20]);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    expect(motifs('rejections', 1))->toBe(['Locataire non repris dans cette organisation.'])
        ->and(motifs('rejections', 2))->toBe(['Lot non repris dans cette organisation.'])
        ->and(bailRepris(3)->parties->pluck('party_id')->all())->toBe([$this->fr['party']->id])
        ->and(DB::table('leases')->count())->toBe(1);
});

it('rejette ce qui ne peut pas être rattaché et ne crée aucun doublon à la relance', function (): void {
    A::lease(1);
    A::lease(2, ['start_date' => null, 'enter_date' => null]);
    A::lease(3, ['tenant_id' => 999]);
    A::lease(4, ['announce_unit_id' => 999]);
    A::lease(5, ['agency_id' => 999]);
    A::lease(6, ['is_in' => false, 'go_out_date' => null, 'end_date' => null]);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    expect(motifs('rejections', 2))->toBe(['Aucune date de début ni d\'entrée.'])
        ->and(motifs('rejections', 3))->toBe(['Locataire non repris dans cette organisation.'])
        ->and(motifs('rejections', 4))->toBe(['Lot non repris dans cette organisation.'])
        ->and(motifs('rejections', 5))->toBe(['Agence non reprise.'])
        ->and(motifs('rejections', 6))->toBe(['Bail sorti sans date de sortie ni date de fin.']);

    $this->artisan('legacy:import', ['module' => 'leases'])->assertSuccessful();

    expect(DB::table('leases')->count())->toBe(1)
        ->and(DB::table('lease_terms')->count())->toBe(3)
        ->and(DB::table('lease_sequences')->sum('last_value'))->toEqual(1);
});
