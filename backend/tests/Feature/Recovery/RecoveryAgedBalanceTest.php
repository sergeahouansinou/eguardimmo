<?php

declare(strict_types=1);

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Leases\Models\LeaseUnit;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\Models\Unit;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Recovery\Models\RecoveryCase;
use App\Modules\Recovery\Queries\AgedBalance;
use App\Modules\Recovery\Support\Receivables;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Route;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Recovery\RecoveryContext as X;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    X::preparer($this);
});

function lotDuBail(array $s): Unit
{
    return L::dans($s['org'], fn () => Unit::query()->findOrFail(
        LeaseUnit::query()->where('lease_id', $s['bail']->id)->value('unit_id'),
    ));
}

it('répartit la dette de chaque bail en quatre tranches avec le lot, l’immeuble, le mandant, le dernier paiement et le suivi', function (): void {
    $s = X::impayes($this);
    $lot = lotDuBail($s);
    $mandant = L::partie($s['org']);
    M::actif($s['org'], $lot, $mandant);
    X::facturer($this, $s['org'], $s['bail'], $s['locataire']);
    X::basculer($this, $s['org']);
    C::payer($this, $s['org'], $s['bail'], 20000, ['received_on' => '2026-11-10'])->assertCreated();
    $dossier = X::ouvrir($this, $s['org'], $s['bail'], $s['locataire'], $s['ids'])->assertCreated()->json('data.id');
    $this->postJson(X::url($s['org'], "/cases/{$dossier}/acts"), ['type' => 'call', 'performed_on' => '2026-11-16', 'note' => 'Le locataire promet un virement'])->assertCreated();
    $immeuble = L::dans($s['org'], fn () => $lot->property()->firstOrFail());

    $this->getJson(X::url($s['org'], '/aged-balance'))
        ->assertOk()
        ->assertExactJson([
            'data' => [[
                'party' => ['id' => $s['locataire']->id, 'name' => $s['locataire']->display_name],
                'lease' => ['id' => $s['bail']->id, 'reference' => $s['bail']->reference],
                'unit' => ['id' => $lot->id, 'reference' => $lot->reference, 'property' => ['id' => $immeuble->id, 'name' => $immeuble->name]],
                'mandant' => ['party_id' => $mandant->id, 'name' => $mandant->display_name],
                'outstanding' => ['amount' => 202000, 'currency' => 'EUR'],
                'buckets' => [
                    '0_30' => ['amount' => 70000, 'currency' => 'EUR'],
                    '31_60' => ['amount' => 82000, 'currency' => 'EUR'],
                    '61_90' => ['amount' => 50000, 'currency' => 'EUR'],
                    'over_90' => ['amount' => 0, 'currency' => 'EUR'],
                ],
                'items' => 4,
                'oldest_due_date' => '2026-09-05',
                'days_overdue' => 72,
                'last_payment_on' => '2026-11-10',
                'case' => [
                    'id' => $dossier,
                    'number' => L::dans($s['org'], fn () => RecoveryCase::query()->findOrFail($dossier)->number),
                    'status' => 'open',
                    'last_act' => ['type' => 'call', 'performed_on' => '2026-11-16'],
                ],
            ]],
            'meta' => [
                'as_of' => '2026-11-16',
                'total' => ['amount' => 202000, 'currency' => 'EUR'],
                'items' => 4,
                'buckets' => [
                    ['bucket' => '0_30', 'outstanding' => ['amount' => 70000, 'currency' => 'EUR'], 'items' => 1],
                    ['bucket' => '31_60', 'outstanding' => ['amount' => 82000, 'currency' => 'EUR'], 'items' => 2],
                    ['bucket' => '61_90', 'outstanding' => ['amount' => 50000, 'currency' => 'EUR'], 'items' => 1],
                    ['bucket' => 'over_90', 'outstanding' => ['amount' => 0, 'currency' => 'EUR'], 'items' => 0],
                ],
                'unassigned' => ['items' => 0, 'outstanding' => ['amount' => 0, 'currency' => 'EUR']],
            ],
        ]);
});

it('ne compte pas un encaissement annulé comme dernier paiement et laisse vides le mandant et le suivi absents', function (): void {
    $s = X::impayes($this);
    $paiement = C::payer($this, $s['org'], $s['bail'], 20000, ['received_on' => '2026-11-10'])->assertCreated()->json('data.id');
    $this->postJson(C::url($s['org'], "/payments/{$paiement}/cancel"), ['reason' => 'Chèque rejeté'])->assertOk();

    $this->getJson(X::url($s['org'], '/aged-balance'))
        ->assertOk()
        ->assertJsonPath('data.0.outstanding.amount', 210000)
        ->assertJsonPath('data.0.last_payment_on', null)
        ->assertJsonPath('data.0.mandant', null)
        ->assertJsonPath('data.0.case', null);
});

it('range l’échéance à 60 jours dans la deuxième tranche et celle à 61 jours dans la troisième', function (): void {
    $s = X::impayes($this);
    $this->travelTo(CarbonImmutable::parse('2026-11-04'));

    $this->getJson(X::url($s['org'], '/aged-balance'))
        ->assertOk()
        ->assertJsonPath('data.0.buckets.31_60.amount', 70000)
        ->assertJsonPath('data.0.buckets.61_90.amount', 0);

    $this->travelTo(CarbonImmutable::parse('2026-11-05'));

    $this->getJson(X::url($s['org'], '/aged-balance'))
        ->assertOk()
        ->assertJsonPath('data.0.buckets.61_90.amount', 70000);
});

it('lit toutes les créances quand elles tiennent sur plusieurs lots', function (): void {
    $s = X::impayes($this);
    X::basculer($this, $s['org']);
    $this->app->instance(AgedBalance::class, new AgedBalance(app(Receivables::class), app(PartyDirectory::class), app(LeaseDirectory::class), app(UnitDirectory::class), app(MandateDirectory::class), app(LedgerReader::class), app(OrganizationDirectory::class), 1));

    $this->getJson(X::url($s['org'], '/aged-balance'))
        ->assertOk()
        ->assertJsonPath('meta.items', 3)
        ->assertJsonPath('data.0.items', 3)
        ->assertJsonPath('data.0.outstanding.amount', 210000);
});

it('interdit la mise en cache et limite son débit à part', function (): void {
    $s = X::impayes($this);

    expect($this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()->headers->get('Cache-Control'))->toContain('no-store');
    expect(Route::getRoutes()->getByName('recovery.agedBalance.show')?->gatherMiddleware())->toContain('throttle:20,1,recovery-aged-balance');
});

it('ouvre la lecture au comptable et ne montre jamais la dette d’une autre organisation', function (): void {
    $s = X::impayes($this);
    $etrangere = X::impayes($this, nom: 'Agence du Phare');
    X::basculer($this, $s['org']);

    $this->actingAs(L::membre($s['org'], MemberRole::Accountant))
        ->getJson(X::url($s['org'], '/aged-balance'))
        ->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.party.id', $s['locataire']->id);

    X::basculer($this, $s['org']);
    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(X::url($etrangere['org'], '/aged-balance'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});

it('n’affiche jamais le mandant d’une autre organisation', function (): void {
    $s = X::impayes($this);
    $etrangere = X::impayes($this, nom: 'Agence du Phare');
    $mandantEtranger = L::partie($etrangere['org']);
    M::actif($etrangere['org'], lotDuBail($etrangere), $mandantEtranger);
    X::basculer($this, $s['org']);
    app()->forgetInstance(CurrentOrganization::class);

    $reponse = $this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()->assertJsonPath('data.0.mandant', null);

    expect($reponse->getContent())->not->toContain($mandantEtranger->id)->not->toContain($mandantEtranger->display_name);
});

it('refuse la lecture sans session', function (): void {
    $s = X::impayes($this);
    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);

    $this->getJson(X::url($s['org'], '/aged-balance'))->assertUnauthorized();
});

it('sépare les baux d’un même locataire en deux lignes, chacune avec son dernier paiement', function (): void {
    $s = X::impayes($this);
    $bail = R::bailSigne($s['org'], ['starts_on' => '2026-01-01', 'ends_on' => '2029-01-01', 'signed_on' => '2025-12-15']);
    R::occuper($s['org'], $bail, L::lot($s['org']), ['valid_from' => '2026-01-01']);
    R::lier($s['org'], $bail, $s['locataire'], ['valid_from' => '2026-01-01']);
    R::terme($s['org'], $bail, 'rent', ['amount' => Money\Money::EUR(30000), 'valid_from' => '2026-01-01']);
    C::emises($s['org'], $bail, $this, '2026-11-16');
    X::basculer($this, $s['org']);
    C::payer($this, $s['org'], $s['bail'], 10000, ['received_on' => '2026-11-10'])->assertCreated();
    C::payer($this, $s['org'], $bail, 5000, ['received_on' => '2026-11-12'])->assertCreated();

    $reponse = $this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()->assertJsonCount(2, 'data');

    expect(array_map(fn (array $ligne): string => $ligne['lease']['id'], $reponse->json('data')))->toBe([$s['bail']->id, $bail->id])
        ->and(array_map(fn (array $ligne): string => $ligne['party']['id'], $reponse->json('data')))->toBe([$s['locataire']->id, $s['locataire']->id])
        ->and(array_map(fn (array $ligne): ?string => $ligne['last_payment_on'], $reponse->json('data')))->toBe(['2026-11-10', '2026-11-12']);
});

it('ne montre que le dossier non clos d’un bail, jamais un dossier clos', function (): void {
    $s = X::impayes($this);
    $clos = X::ouvrir($this, $s['org'], $s['bail'], $s['locataire'], [$s['ids'][0]])->assertCreated()->json('data.id');
    $this->postJson(X::url($s['org'], "/cases/{$clos}/status"), ['status' => 'closed'])->assertOk();

    $this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()->assertJsonPath('data.0.case', null);

    $nouveau = X::ouvrir($this, $s['org'], $s['bail'], $s['locataire'], [$s['ids'][1]])->assertCreated()->json('data.id');

    $this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()->assertJsonPath('data.0.case.id', $nouveau);
});

it('donne la date du dernier encaissement parmi plusieurs et ignore un avoir', function (): void {
    $s = X::impayes($this);
    $facture = X::facturer($this, $s['org'], $s['bail'], $s['locataire']);
    X::basculer($this, $s['org']);
    C::payer($this, $s['org'], $s['bail'], 20000, ['received_on' => '2026-11-12'])->assertCreated();
    C::payer($this, $s['org'], $s['bail'], 10000, ['received_on' => '2026-11-10'])->assertCreated();
    $this->postJson(I::url($s['org'], "/{$facture}/credit-notes"), ['reason' => 'Geste commercial', 'full' => true, 'idempotency_key' => 'avoir-balance'])->assertCreated();

    $this->getJson(X::url($s['org'], '/aged-balance'))->assertOk()->assertJsonPath('data.0.last_payment_on', '2026-11-12');
});
