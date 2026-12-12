<?php

declare(strict_types=1);

use App\Modules\Invoicing\Models\Invoice;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Recovery\Queries\Debtors;
use App\Modules\Recovery\Support\Receivables;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Route;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Recovery\RecoveryContext as X;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    X::preparer($this);
});

it('regroupe par locataire la dette échue des échéances et des factures, la plus forte d’abord', function (): void {
    $s = X::impayes($this);
    $facture = X::facturer($this, $s['org'], $s['bail'], $s['locataire']);
    X::basculer($this, $s['org']);
    I::regler($this, $s['org'], L::dans($s['org'], fn () => Invoice::query()->findOrFail($facture)), 2000, ['paid_on' => '2026-11-16'])->assertCreated();
    ['bail' => $autreBail, 'locataire' => $autre] = C::bail($s['org']);
    X::facturer($this, $s['org'], $autreBail, $autre, '2026-10-15');
    X::basculer($this, $s['org']);

    $this->getJson(X::url($s['org'], '/debtors'))
        ->assertOk()
        ->assertExactJson([
            'data' => [
                [
                    'party' => ['id' => $s['locataire']->id, 'name' => $s['locataire']->display_name],
                    'outstanding' => ['amount' => 220000, 'currency' => 'EUR'],
                    'items' => 4,
                    'oldest_due_date' => '2026-09-05',
                    'days_overdue' => 72,
                ],
                [
                    'party' => ['id' => $autre->id, 'name' => $autre->display_name],
                    'outstanding' => ['amount' => 12000, 'currency' => 'EUR'],
                    'items' => 1,
                    'oldest_due_date' => '2026-10-15',
                    'days_overdue' => 32,
                ],
            ],
            'meta' => [
                'as_of' => '2026-11-16',
                'total' => ['amount' => 232000, 'currency' => 'EUR'],
                'items' => 5,
                'buckets' => [
                    ['bucket' => '0_30', 'outstanding' => ['amount' => 70000, 'currency' => 'EUR'], 'items' => 1],
                    ['bucket' => '31_90', 'outstanding' => ['amount' => 162000, 'currency' => 'EUR'], 'items' => 4],
                    ['bucket' => 'over_90', 'outstanding' => ['amount' => 0, 'currency' => 'EUR'], 'items' => 0],
                ],
                'unassigned' => ['items' => 0, 'outstanding' => ['amount' => 0, 'currency' => 'EUR']],
            ],
        ]);
});

it('retire de la dette ce qui est encaissé', function (): void {
    $s = X::impayes($this);
    C::payer($this, $s['org'], $s['bail'], 70000)->assertCreated();
    X::basculer($this, $s['org']);

    $this->getJson(X::url($s['org'], '/debtors'))
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.outstanding.amount', 140000)
        ->assertJsonPath('data.0.items', 2);
});

it('interdit la mise en cache de la réponse nominative et limite son débit à part', function (): void {
    $s = X::impayes($this);
    X::basculer($this, $s['org']);

    expect($this->getJson(X::url($s['org'], '/debtors'))->assertOk()->headers->get('Cache-Control'))->toContain('no-store');
    expect(Route::getRoutes()->getByName('recovery.debtors.index')?->gatherMiddleware())->toContain('throttle:20,1,recovery-debtors');
});

it('lit toutes les créances quand elles tiennent sur plusieurs lots', function (): void {
    $s = X::impayes($this);
    X::facturer($this, $s['org'], $s['bail'], $s['locataire']);
    X::basculer($this, $s['org']);
    $this->app->instance(Debtors::class, new Debtors(app(Receivables::class), app(PartyDirectory::class), app(OrganizationDirectory::class), 1));

    $this->getJson(X::url($s['org'], '/debtors'))
        ->assertOk()
        ->assertJsonPath('meta.items', 4)
        ->assertJsonPath('meta.total.amount', 222000)
        ->assertJsonPath('data.0.items', 4);
});

it('rend une liste vide quand tout est soldé', function (): void {
    $org = C::organisation();
    X::basculer($this, $org);

    $this->getJson(X::url($org, '/debtors'))
        ->assertOk()
        ->assertExactJson(['data' => [], 'meta' => [
            'as_of' => '2026-11-16',
            'total' => ['amount' => 0, 'currency' => 'EUR'],
            'items' => 0,
            'buckets' => [
                ['bucket' => '0_30', 'outstanding' => ['amount' => 0, 'currency' => 'EUR'], 'items' => 0],
                ['bucket' => '31_90', 'outstanding' => ['amount' => 0, 'currency' => 'EUR'], 'items' => 0],
                ['bucket' => 'over_90', 'outstanding' => ['amount' => 0, 'currency' => 'EUR'], 'items' => 0],
            ],
            'unassigned' => ['items' => 0, 'outstanding' => ['amount' => 0, 'currency' => 'EUR']],
        ]]);
});

it('ouvre la lecture au comptable et ne montre jamais la dette d’une autre organisation', function (): void {
    $s = X::impayes($this);
    $etrangere = X::impayes($this, nom: 'Agence du Phare');
    X::basculer($this, $s['org']);

    $this->actingAs(L::membre($s['org'], MemberRole::Accountant))
        ->getJson(X::url($s['org'], '/debtors'))
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.party.id', $s['locataire']->id);

    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(X::url($etrangere['org'], '/debtors'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});

it('refuse la lecture sans session', function (): void {
    $s = X::impayes($this);
    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);

    $this->getJson(X::url($s['org'], '/debtors'))->assertUnauthorized();
});

it('range la créance à 30 jours dans la première tranche et celle à 90 jours dans la deuxième', function (): void {
    $s = X::impayes($this);
    X::basculer($this, $s['org']);
    $tranches = fn (): array => collect($this->getJson(X::url($s['org'], '/debtors'))->assertOk()->json('meta.buckets'))->pluck('items', 'bucket')->all();

    $this->travelTo(CarbonImmutable::parse('2026-12-04 10:00:00'));
    expect($tranches())->toBe(['0_30' => 1, '31_90' => 2, 'over_90' => 0]);

    $this->travelTo(CarbonImmutable::parse('2026-12-05 10:00:00'));
    expect($tranches())->toBe(['0_30' => 1, '31_90' => 1, 'over_90' => 1]);
});
