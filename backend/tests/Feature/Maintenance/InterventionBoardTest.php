<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Maintenance\MaintenanceContext as C;

beforeEach(function (): void {
    C::preparer($this);
    $this->scene = C::agence();
    $this->url = C::url($this->scene['org'], '/interventions');
    $this->creer = function (string $titre, array $colonnes = []): string {
        Cache::flush();
        $id = (string) C::signaler($this, $this->scene, ['title' => $titre])->assertCreated()->json('data.id');

        if ($colonnes !== []) {
            DB::table('interventions')->where('id', $id)->update($colonnes);
        }

        return $id;
    };
    $this->titres = function (string $requete = ''): array {
        C::comme($this, $this->scene['owner']);

        return $this->getJson("{$this->url}?{$requete}")->assertOk()->json('data.*.title');
    };
});

function jeuDInterventions(object $test): void
{
    ($test->creer)('Robinet', ['priority' => 'low', 'due_on' => '2026-11-20']);
    ($test->creer)('Chaudière', ['priority' => 'urgent', 'due_on' => null]);
    ($test->creer)('Serrure', ['priority' => 'urgent', 'due_on' => '2026-11-25']);
    $test->travelTo(CarbonImmutable::parse('2026-10-04 10:00:00'));
    ($test->creer)('Peinture', ['status' => 'completed', 'completed_on' => '2026-10-10']);
    $test->travelTo(CarbonImmutable::parse('2026-10-18 10:00:00'));
    ($test->creer)('Volet', ['status' => 'closed', 'completed_on' => '2026-10-20']);
    $test->travelTo(CarbonImmutable::parse(C::AUJOURDHUI));
    ($test->creer)('Doublon', ['status' => 'cancelled']);
}

it('compte les onglets et les indicateurs, et sépare ouvertes, terminées et archivées', function (): void {
    jeuDInterventions($this);
    C::comme($this, $this->scene['owner']);

    $this->getJson("{$this->url}?per_page=1")->assertOk()
        ->assertJsonPath('meta.tabs', ['open' => 3, 'done' => 2, 'archived' => 1])
        ->assertJsonPath('meta.kpis.open', ['count' => 3, 'urgent' => 2])
        ->assertJsonPath('meta.kpis.completed_last_month', ['month' => '2026-10', 'count' => 2, 'average_days' => 4])
        ->assertJsonPath('meta.kpis.quotes_to_submit', ['count' => 0, 'first' => null]);

    expect(($this->titres)('tab=open'))->toEqualCanonicalizing(['Robinet', 'Chaudière', 'Serrure'])
        ->and(($this->titres)('tab=done'))->toEqualCanonicalizing(['Peinture', 'Volet'])
        ->and(($this->titres)('tab=archived'))->toBe(['Doublon']);
});

it('pagine par numéro, urgences en tête, et les onglets suivent les filtres', function (): void {
    jeuDInterventions($this);

    expect(($this->titres)('tab=open&page=1'))->toBe(['Serrure', 'Chaudière', 'Robinet'])
        ->and(($this->titres)('tab=open&sort=due'))->toBe(['Robinet', 'Serrure', 'Chaudière'])
        ->and(($this->titres)('tab=open&sort=recent'))->toBe(['Serrure', 'Chaudière', 'Robinet']);

    C::comme($this, $this->scene['owner']);
    $this->getJson("{$this->url}?tab=open&page=2&per_page=2")->assertOk()
        ->assertJsonPath('meta.page', 2)->assertJsonPath('meta.total', 3)->assertJsonPath('meta.last_page', 2)->assertJsonCount(1, 'data');
    $this->getJson("{$this->url}?priority=urgent&tab=done")->assertOk()
        ->assertJsonPath('data', [])->assertJsonPath('meta.tabs', ['open' => 2, 'done' => 0, 'archived' => 0]);
    $curseur = $this->getJson("{$this->url}?per_page=1")->assertOk()->json('meta.next_cursor');
    $this->getJson("{$this->url}?per_page=1&cursor={$curseur}")->assertOk()->assertJsonCount(1, 'data');
    $this->getJson("{$this->url}?page=1&cursor={$curseur}")->assertUnprocessable()->assertJsonValidationErrors('page');
});

it('cherche par sujet, bien ou intervenant, et filtre par bien ou bail', function (): void {
    $id = ($this->creer)('Fuite sous évier');
    DB::table('interventions')->where('id', $id)->update(['supplier_party_id' => $this->scene['supplier']->id]);
    $bien = L::dans($this->scene['org'], fn () => $this->scene['unit']->property()->firstOrFail());
    $intervenant = (string) $this->scene['supplier']->display_name;
    $q = fn (string $terme, string $dans = 'all'): array => ($this->titres)('search='.urlencode($terme)."&search_in={$dans}");

    expect($q('évier'))->toBe(['Fuite sous évier'])
        ->and($q($bien->name, 'property'))->toBe(['Fuite sous évier'])
        ->and($q($intervenant, 'supplier'))->toBe(['Fuite sous évier'])
        ->and($q($intervenant, 'subject'))->toBe([])
        ->and($q('évier', 'supplier'))->toBe([])
        ->and($q('introuvable'))->toBe([])
        ->and($q('%'))->toBe([])
        ->and(($this->titres)("property_id={$bien->id}"))->toBe(['Fuite sous évier'])
        ->and(($this->titres)("lease_id={$this->scene['lease']->id}"))->toBe(['Fuite sous évier'])
        ->and(($this->titres)('lease_id=0199f5d2-0000-7000-8000-000000000001'))->toBe([]);
});

it('signale le devis à soumettre sur la ligne, dans les indicateurs et sur la fiche', function (): void {
    $id = C::enDevis($this, $this->scene);
    C::devis($this, $this->scene, $id)->assertCreated();
    C::comme($this, $this->scene['owner']);
    $intervenant = (string) $this->scene['supplier']->display_name;

    $liste = $this->getJson("{$this->url}?tab=open&page=1")->assertOk()
        ->assertJsonPath('data.0.pending_quote.total_gross', ['amount' => 24000, 'currency' => 'EUR'])
        ->assertJsonPath('data.0.pending_quote.supplier_name', $intervenant)
        ->assertJsonPath('meta.kpis.quotes_to_submit.count', 1)
        ->assertJsonPath('meta.kpis.quotes_to_submit.first.intervention_id', $id)
        ->assertJsonPath('meta.kpis.quotes_to_submit.first.amount', ['amount' => 24000, 'currency' => 'EUR']);
    expect($liste->json('data.0.property.id'))->not->toBeNull();

    $this->getJson("{$this->url}/{$id}")->assertOk()
        ->assertJsonPath('data.mandate', ['id' => $this->scene['mandate']->id, 'reference' => $this->scene['mandate']->reference])
        ->assertJsonPath('data.tenants.0.id', $this->scene['tenantParty']->id)
        ->assertJsonPath('data.supplier_contact.name', $intervenant)
        ->assertJsonPath('data.quotes.0.supplier_name', $intervenant)
        ->assertJsonPath('data.pending_quote.supplier_name', $intervenant)
        ->assertJsonPath('data.files.0.mime_type', 'application/pdf')
        ->assertJsonStructure(['data' => ['address' => ['line1', 'city'], 'files' => [['name', 'size_bytes']], 'tenants' => [['id', 'name', 'phone', 'email', 'lease_id']]]]);
});

it('annonce le mandant, le plafond et le locataire d\'un lot avant la saisie', function (): void {
    $url = "{$this->url}/context?unit_id={$this->scene['unit']->id}";

    foreach ([MemberRole::Manager, MemberRole::Accountant] as $role) {
        $compte = L::membre($this->scene['org'], $role);
        activerDeuxFacteurs($compte);
        C::comme($this, $compte);
        $this->getJson($url)->assertOk()
            ->assertJsonPath('data.unit.id', $this->scene['unit']->id)
            ->assertJsonPath('data.mandate.id', $this->scene['mandate']->id)
            ->assertJsonPath('data.mandant.id', $this->scene['mandant']->id)
            ->assertJsonPath('data.works_limit', ['amount' => 50000, 'currency' => 'EUR'])
            ->assertJsonPath('data.lease.id', $this->scene['lease']->id)
            ->assertJsonPath('data.tenants.0.id', $this->scene['tenantParty']->id);
    }

    $autre = C::agence();
    C::comme($this, $autre['owner']);
    $this->getJson(C::url($autre['org'], "/interventions/context?unit_id={$this->scene['unit']->id}"))->assertNotFound();
    $this->getJson($url)->assertNotFound();
    C::comme($this, $this->scene['tenant']);
    $this->getJson($url)->assertNotFound();
    C::comme($this, null);
    $this->getJson($url)->assertUnauthorized();
});

it('refuse un onglet, un tri, une cible ou un lot hors format', function (string $requete, string $champ): void {
    C::comme($this, $this->scene['owner']);
    $this->getJson("{$this->url}{$requete}")->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    ['?tab=toutes', 'tab'],
    ['?sort=title', 'sort'],
    ['?search_in=notes', 'search_in'],
    ['?property_id=abc', 'property_id'],
    ['?lease_id=abc', 'lease_id'],
    ['/context', 'unit_id'],
    ['/context?unit_id=abc', 'unit_id'],
]);

it('lit la liste enrichie en un nombre de requêtes constant', function (string $requete): void {
    $mesurer = function () use ($requete): int {
        C::comme($this, $this->scene['owner']);
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson("{$this->url}?{$requete}")->assertOk();
        $total = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $total;
    };
    ($this->creer)('Une', ['supplier_party_id' => $this->scene['supplier']->id]);
    $mesurer();
    $avant = $mesurer();

    foreach (range(1, 4) as $i) {
        ($this->creer)("Plus {$i}", ['supplier_party_id' => $this->scene['supplier']->id]);
    }

    expect($mesurer())->toBe($avant);
})->with(['curseur' => '', 'page' => 'page=1&tab=open', 'recherche' => 'search=une&search_in=all']);
