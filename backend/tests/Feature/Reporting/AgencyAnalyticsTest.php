<?php

declare(strict_types=1);

use App\Modules\Accounting\Data\EntryData;
use App\Modules\Accounting\Data\LineData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\Ledger;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Money\Money;
use Tests\Feature\Charges\ChargesContext as Ch;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as B;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\AgencyMandatesContext as A;
use Tests\Feature\Reporting\ReportingContext as R;
use Tests\Feature\Tax\TaxContext as T;

const PERIODE = '?from=2025-12-01&to=2026-11-30';

/**
 * @param  array{org: mixed, bail: mixed, lot: mixed, mandant: mixed}  $scene
 */
function depenseMandant(array $scene, int $centimes, string $jour): void
{
    L::dans($scene['org'], fn () => app(Ledger::class)->post(new EntryData(
        Journal::Purchases,
        CarbonImmutable::parse($jour),
        'Facture fournisseur',
        SourceType::SupplierAllocation,
        (string) Str::uuid7(),
        'test:depense:'.$jour.':'.$centimes,
        [
            LineData::debit(AccountRole::OwnerPayable, Money::EUR($centimes), partyId: $scene['mandant']->id, unitId: $scene['lot']->id),
            LineData::credit(AccountRole::Bank, Money::EUR($centimes)),
        ],
    )));
}

it('agence : loyers encaissés, recouvrement, dû, occupation et lignes par mandant', function (): void {
    $scene = A::agence($this);
    depenseMandant($scene, 10000, '2026-11-10');

    $r = $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE))->assertOk();

    $r->assertJsonPath('data.currency', 'EUR')
        ->assertJsonPath('data.kpis.rent_collected', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('data.kpis.rent_collected_change_bp', null)
        ->assertJsonPath('data.kpis.expenses.amount', 10000)
        ->assertJsonPath('data.kpis.expense_ratio_bp', 2500)
        ->assertJsonPath('data.kpis.collection_rate_bp', 5714)
        ->assertJsonPath('data.kpis.outstanding.amount', 30000)
        ->assertJsonPath('data.kpis.reletting', ['average_days' => null, 'count' => 0])
        ->assertJsonPath('data.months.11.month', '2026-11')
        ->assertJsonPath('data.months.11.rent_collected.amount', 40000)
        ->assertJsonPath('data.months.11.expenses.amount', 10000)
        ->assertJsonPath('data.months.10.rent_collected.amount', 0)
        ->assertJsonPath('data.occupancy', ['on' => '2026-11-16', 'units' => 1, 'occupied' => 1, 'notice' => 0, 'vacant' => 0, 'rate_bp' => 10000])
        ->assertJsonPath('data.mandants.0.mandant_id', $scene['mandant']->id)
        ->assertJsonPath('data.mandants.0.name', 'Marc Chevalier')
        ->assertJsonPath('data.mandants.0.unit_count', 1)
        ->assertJsonPath('data.mandants.0.revenue.amount', 40000)
        ->assertJsonPath('data.mandants.0.expenses.amount', 10000)
        ->assertJsonPath('data.mandants.0.net.amount', 30000)
        ->assertJsonPath('data.facets.mandants.0.name', 'Marc Chevalier')
        ->assertJsonCount(1, 'data.facets.properties');

    expect($r->json('data.months'))->toHaveCount(12);
});

it('agence : le délai de relocation compte les jours entre deux baux d\'un même lot', function (): void {
    $scene = A::agence($this);
    $ancien = B::bailSigne($scene['org'], ['starts_on' => '2025-01-01', 'ends_on' => '2026-10-20', 'signed_on' => '2024-12-01']);
    B::occuper($scene['org'], $ancien, $scene['lot'], ['valid_from' => '2025-01-01']);

    $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE))->assertOk()
        ->assertJsonPath('data.kpis.reletting', ['average_days' => 12, 'count' => 1]);
});

it('agence : filtres par mandant et par immeuble, un identifiant inconnu ne renvoie rien', function (): void {
    $scene = A::agence($this);
    $immeuble = $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE))->json('data.facets.properties.0.id');

    $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE."&mandant={$scene['mandant']->id}&property={$immeuble}"))->assertOk()
        ->assertJsonPath('data.kpis.rent_collected.amount', 40000);

    foreach (['mandant', 'property'] as $filtre) {
        $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE."&{$filtre}=".Str::uuid7()))->assertOk()
            ->assertJsonPath('data.kpis.rent_collected.amount', 0)
            ->assertJsonPath('data.kpis.outstanding.amount', 0)
            ->assertJsonPath('data.occupancy.units', 0)
            ->assertJsonPath('data.mandants', []);
    }
});

it('agence : une dépense payée par le mandant compte dans les dépenses sans écriture', function (): void {
    Ch::preparer($this);
    $scene = Ch::agence();
    $this->travelTo(CarbonImmutable::parse('2026-04-01 10:00:00'));
    Ch::comme($this, $scene['owner']);
    Ch::depense($this, $scene, ['settlement' => 'paid_by_owner', 'recoverable_amount' => 0, 'recoverable_rubric' => null, 'category_term_id' => Ch::categorie('property_tax'), 'total_gross' => 30000, 'tax_amount' => 0])->assertCreated();

    $this->getJson(R::url($scene['org'], '/agency-analytics?from=2026-01-01&to=2026-06-30'))->assertOk()
        ->assertJsonPath('data.kpis.expenses.amount', 30000)
        ->assertJsonPath('data.months.2.expenses.amount', 30000);
});

it('agence : la période et les filtres sont validés', function (): void {
    $scene = A::agence($this);

    foreach (['', '?from=2026-01-01', '?from=2026-02-01&to=2026-01-01', '?from=2020-01-01&to=2026-01-01', '?from=2026-01-01&to=2026-02-01&mandant=abc'] as $requete) {
        $this->getJson(A::url($scene['org'], '/agency-analytics'.$requete))->assertUnprocessable();
    }
});

it('agence : export CSV par mandant, journalisé, refusé au gestionnaire', function (): void {
    $scene = A::agence($this);

    $reponse = $this->get(A::url($scene['org'], '/agency-analytics/export'.PERIODE))->assertOk();

    expect($reponse->getContent())->toContain('"mandant";"lots";"revenus_minor"')->toContain('"Marc Chevalier";1;40000;0;40000;"EUR"')
        ->and($reponse->headers->get('Cache-Control'))->toContain('no-store')
        ->and(AuditLog::query()->where('action', 'reporting.export.generated')->count())->toBe(1);

    T::comme($this, T::membre($scene['org'], MemberRole::Manager));

    $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE))->assertOk();
    $this->getJson(A::url($scene['org'], '/agency-analytics/export'.PERIODE))->assertForbidden()->assertJsonPath('code', 'role_forbidden');
});

it('agence : 401 sans session, 404 pour une autre organisation, refus pour un bailleur autonome', function (): void {
    $scene = A::agence($this);
    $chemins = ['/agency-analytics'.PERIODE, '/agency-analytics/export'.PERIODE];
    $autre = C::organisation(OrganizationKind::Agency, 'Autre agence');
    T::comme($this, T::membre($autre, MemberRole::Owner));

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($scene['org'], $chemin))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    $bailleur = C::organisation(OrganizationKind::Individual, 'Bailleur');
    T::comme($this, T::membre($bailleur, MemberRole::Owner));

    foreach ($chemins as $chemin) {
        expect($this->getJson(A::url($bailleur, $chemin))->status())->toBeIn([403, 404]);
    }

    $this->flushHeaders();
    auth()->forgetGuards();

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($scene['org'], $chemin))->assertUnauthorized();
    }
});

it('agence : une avance du locataire, sans lot au grand livre, est rattachée au lot principal du bail', function (): void {
    $scene = A::agence($this);
    C::payer($this, $scene['org'], $scene['bail'], 40000)->assertCreated();

    $this->getJson(A::url($scene['org'], '/agency-analytics'.PERIODE))->assertOk()
        ->assertJsonPath('data.kpis.rent_collected.amount', 80000)
        ->assertJsonPath('data.mandants.0.revenue.amount', 80000)
        ->assertJsonPath('data.kpis.outstanding.amount', 0);
});
