<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\OrganizationKind;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Invoicing\InvoicingContext as C;
use Tests\Feature\Leases\LeasesContext as L;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    $this->client = C::destinataire($this->org);
});

it('rend les factures avec KPI, onglets exclusifs, objet et destinataire', function (): void {
    $this->actingAs(L::titulaire($this->org));
    $reglee = C::emettre($this, $this->org, $this->client, [C::ligne(10000, ['description' => 'Honoraires de location'])]);
    C::regler($this, $this->org, $reglee, (int) $reglee->total_gross->getAmount())->assertCreated();
    $ouverte = C::emettre($this, $this->org, $this->client, [C::ligne(20000, ['description' => 'État des lieux'])]);
    $this->postJson(C::url($this->org), C::brouillon($this->client, [C::ligne(5000)]))->assertCreated();

    $reponse = $this->getJson(C::url($this->org, '/overview'))->assertOk();

    expect($reponse->headers->get('Cache-Control'))->toContain('no-store')
        ->and($reponse->json('meta.tabs'))->toBe(['all' => 3, 'draft' => 1, 'sent' => 1, 'overdue' => 0, 'paid' => 1])
        ->and($reponse->json('meta.kpis.invoiced.count'))->toBe(2)
        ->and($reponse->json('meta.kpis.invoiced.amount.amount'))->toBe((int) $reglee->total_gross->getAmount() + (int) $ouverte->total_gross->getAmount())
        ->and($reponse->json('meta.kpis.receivable'))->toBe(['amount' => ['amount' => (int) $ouverte->total_gross->getAmount(), 'currency' => 'EUR'], 'count' => 1])
        ->and($reponse->json('meta.kpis.drafts.count'))->toBe(1)
        ->and($reponse->json('meta.choices.recipients'))->toHaveCount(1);

    $this->getJson(C::url($this->org, '/overview?tab=sent'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.subject', 'État des lieux')
        ->assertJsonPath('data.0.recipient.id', $this->client->id)
        ->assertJsonPath('data.0.recipient.is_mandant', false)
        ->assertJsonPath('data.0.outstanding.amount', (int) $ouverte->total_gross->getAmount());
    $this->getJson(C::url($this->org, '/overview?q=etat%20des&in=subject'))->assertOk()->assertJsonCount(1, 'data');
    $this->getJson(C::url($this->org, '/overview?q='.$reglee->number))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.state', 'paid');

    $this->travel(90)->days();
    $this->getJson(C::url($this->org, '/overview?tab=overdue'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('meta.kpis.overdue.count', 1);
});

it('refuse un bailleur autonome', function (): void {
    $bailleur = C::organisation(OrganizationKind::Individual, nom: 'Jean Bailleur');
    $this->actingAs(L::titulaire($bailleur));
    $this->getJson(C::url($bailleur, '/overview'))->assertForbidden();
});

it('refuse l’anonyme, une autre organisation et les paramètres hors liste', function (): void {
    $this->getJson(C::url($this->org, '/overview'))->assertUnauthorized();
    $autre = C::organisation(nom: 'Agence voisine');
    $this->actingAs(L::titulaire($autre));
    $this->getJson(C::url($this->org, '/overview'))->assertNotFound();
    $this->actingAs(L::titulaire($this->org));

    foreach (['tab=cancelled', 'sort=id', 'from=2026', 'party=abc'] as $requete) {
        $this->getJson(C::url($this->org, "/overview?{$requete}"))->assertUnprocessable();
    }
});

it('lit les factures en un nombre de requêtes indépendant du nombre de lignes', function (): void {
    $compter = function (): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(C::url($this->org, '/overview?per_page=100'))->assertOk();
        $total = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $total;
    };
    $this->actingAs(L::titulaire($this->org));
    C::emettre($this, $this->org, $this->client);
    $peu = $compter();

    foreach (range(1, 4) as $i) {
        C::emettre($this, $this->org, C::destinataire($this->org, "c{$i}@example.test"));
    }

    $this->actingAs(L::titulaire($this->org));
    expect($compter())->toBe($peu);
});
