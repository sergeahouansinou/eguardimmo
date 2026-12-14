<?php

declare(strict_types=1);

use App\Modules\Invoicing\Models\Invoice;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Models\Organization;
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

it('fige compteurs, totaux, lignes et ordre avec et sans dates', function (): void {
    $this->actingAs(L::titulaire($this->org));
    $alice = C::destinataire($this->org, 'alice@example.test');
    $zoe = C::destinataire($this->org, 'zoe@example.test');
    L::dans($this->org, function () use ($alice, $zoe): void {
        $alice->forceFill(['display_name' => 'Alice Martin'])->save();
        $zoe->forceFill(['display_name' => 'Zoé Bernard'])->save();
    });
    $emettre = function (string $jour, $client, int $prix, string $objet) {
        $this->travelTo("{$jour} 10:00:00");

        return C::emettre($this, $this->org, $client, [C::ligne($prix, ['description' => $objet])]);
    };
    $reglee = $emettre('2026-09-15', $zoe, 10000, 'Honoraires de location');
    $this->travelTo(C::AUJOURDHUI);
    C::regler($this, $this->org, $reglee, 12000)->assertCreated();
    $retard = $emettre('2026-10-01', $alice, 20000, 'État des lieux');
    $this->travelTo(C::AUJOURDHUI);
    C::regler($this, $this->org, $retard, 4000)->assertCreated();
    $annulee = $emettre('2026-11-05', $alice, 5000, 'Frais de dossier');
    $avoir = (string) $this->postJson(C::url($this->org, "/{$annulee->id}/credit-notes"), ['reason' => 'Erreur', 'full' => true, 'idempotency_key' => 'avoir-fige-1'])->assertCreated()->json('data.id');
    $envoyee = $emettre('2026-11-18', $zoe, 30000, 'Rédaction de bail');
    $brouillon = (string) $this->postJson(C::url($this->org), C::brouillon($alice, [C::ligne(7000, ['description' => 'Visite conseil'])]))->assertCreated()->json('data.id');

    $lire = fn (string $requete = '') => $this->getJson(C::url($this->org, "/overview{$requete}"))->assertOk();
    $ids = fn (string $requete) => array_column($lire($requete)->json('data'), 'id');
    $eur = fn (int $montant): array => ['amount' => $montant, 'currency' => 'EUR'];
    $onglets = ['all' => 6, 'draft' => 1, 'sent' => 1, 'overdue' => 1, 'paid' => 1];
    $kpis = [
        'invoiced' => ['month' => '2026-11', 'amount' => $eur(36000), 'count' => 1],
        'receivable' => ['amount' => $eur(56000), 'count' => 2],
        'overdue' => ['amount' => $eur(20000), 'count' => 1],
        'drafts' => ['amount' => $eur(8400), 'count' => 1],
    ];
    $choix = ['recipients' => [['id' => $alice->id, 'label' => 'Alice Martin'], ['id' => $zoe->id, 'label' => 'Zoé Bernard']]];
    $tout = $lire();

    expect($tout->json('meta.tabs'))->toBe($onglets)
        ->and($tout->json('meta.kpis'))->toBe($kpis)
        ->and($tout->json('meta.choices'))->toBe($choix)
        ->and($tout->json('meta.total'))->toBe(6)
        ->and($tout->json('meta.totals'))->toBe(['total_net' => $eur(77000), 'total_gross' => $eur(92400)])
        ->and(array_column($tout->json('data'), 'id'))->toBe([$envoyee->id, $avoir, $annulee->id, $retard->id, $reglee->id, $brouillon])
        ->and(array_column($tout->json('data'), 'state'))->toBe(['sent', 'credit_note', 'cancelled', 'overdue', 'paid', 'draft'])
        ->and($tout->json('data.3.outstanding'))->toBe($eur(20000))
        ->and($tout->json('data.4.outstanding'))->toBe($eur(0))
        ->and($tout->json('data.1.outstanding'))->toBeNull()
        ->and($tout->json('data.5.subject'))->toBe('Visite conseil');

    $periode = $lire('?from=2026-10-01&to=2026-11-05');

    expect($periode->json('meta.tabs'))->toBe($onglets)
        ->and($periode->json('meta.kpis'))->toBe($kpis)
        ->and($periode->json('meta.choices'))->toBe($choix)
        ->and($periode->json('meta.total'))->toBe(3)
        ->and($periode->json('meta.totals'))->toBe(['total_net' => $eur(30000), 'total_gross' => $eur(36000)])
        ->and(array_column($periode->json('data'), 'id'))->toBe([$avoir, $annulee->id, $retard->id])
        ->and($ids('?from=2026-10-01&to=2026-10-01'))->toBe([$retard->id])
        ->and($ids('?tab=sent&from=2026-11-01'))->toBe([$envoyee->id])
        ->and($ids('?tab=paid&to=2026-09-15'))->toBe([$reglee->id])
        ->and($ids('?tab=overdue&to=2026-09-30'))->toBe([])
        ->and($ids('?tab=draft'))->toBe([$brouillon])
        ->and($ids('?state=cancelled'))->toBe([$annulee->id])
        ->and($ids('?state=credit_note'))->toBe([$avoir])
        ->and($ids('?state=sent'))->toBe([$envoyee->id])
        ->and($ids("?party={$zoe->id}"))->toBe([$envoyee->id, $reglee->id])
        ->and($ids('?amount_min=8400&amount_max=12000'))->toBe([$reglee->id, $brouillon])
        ->and($ids('?q=etat'))->toBe([$retard->id])
        ->and($ids('?q=zoe&in=party&from=2026-10-01'))->toBe([$envoyee->id])
        ->and($ids('?q=zoe&in=subject'))->toBe([])
        ->and($ids('?q='.$reglee->number.'&in=number'))->toBe([$reglee->id])
        ->and($ids('?sort=total'))->toBe([$envoyee->id, $retard->id, $reglee->id, $brouillon, $avoir, $annulee->id])
        ->and($ids('?sort=total&direction=asc'))->toBe([$avoir, $annulee->id, $brouillon, $reglee->id, $retard->id, $envoyee->id])
        ->and($ids('?sort=issued_on&direction=asc'))->toBe([$reglee->id, $retard->id, $avoir, $annulee->id, $envoyee->id, $brouillon])
        ->and($ids('?sort=party'))->toBe([$brouillon, $avoir, $annulee->id, $retard->id, $envoyee->id, $reglee->id]);

    $echeances = $ids('?sort=due_on');
    $numeros = $ids('?sort=number');
    $page = $lire('?per_page=2&page=2');

    expect($echeances[0])->toBe($reglee->id)
        ->and($numeros[0])->toBe($avoir)
        ->and($numeros[5])->toBe($brouillon)
        ->and(array_column($page->json('data'), 'id'))->toBe([$annulee->id, $retard->id])
        ->and($page->json('meta.page'))->toBe(2)
        ->and($page->json('meta.last_page'))->toBe(3)
        ->and($page->json('meta.total'))->toBe(6)
        ->and($page->json('meta.totals'))->toBe($tout->json('meta.totals'))
        ->and($ids('?per_page=2&page=9'))->toBe([]);
});

it('ne laisse rien d’une autre organisation entrer dans les chiffres, les lignes et les choix', function (): void {
    $remplir = function (Organization $org, array $prix, string $prefixe): void {
        C::basculer($this, $org);
        $emettre = function (string $jour, int $montant) use ($org, $prefixe): Invoice {
            $this->travelTo("{$jour} 10:00:00");
            $destinataire = C::destinataire($org, "{$prefixe}-{$montant}@example.test");

            return C::emettre($this, $org, $destinataire, [C::ligne($montant, ['description' => 'Honoraires de location'])]);
        };
        $reglee = $emettre('2026-09-15', $prix[0]);
        $emettre('2026-10-01', $prix[1]);
        $emettre('2026-11-18', $prix[2]);
        C::regler($this, $org, $reglee, (int) $reglee->total_gross->getAmount())->assertCreated();
        $this->postJson(C::url($org), C::brouillon(C::destinataire($org, "{$prefixe}-brouillon@example.test"), [C::ligne($prix[3])]))->assertCreated();
    };
    $lire = function (): array {
        C::basculer($this, $this->org);

        return array_map(fn (string $requete): array => $this->getJson(C::url($this->org, "/overview{$requete}"))->assertOk()->json(), [
            '', '?tab=draft', '?tab=sent', '?tab=overdue', '?tab=paid', '?from=2026-10-01&to=2026-11-30',
            '?sort=total', '?sort=party', '?sort=number', '?q=honoraires&per_page=2&page=2',
        ]);
    };
    $remplir($this->org, [10000, 20000, 30000, 7000], 'port');
    $this->travelTo(C::AUJOURDHUI);
    $avant = $lire();

    $voisine = C::organisation(nom: 'Agence voisine');
    $remplir($voisine, [110000, 230000, 370000, 41000], 'voisine');
    $this->travelTo(C::AUJOURDHUI);

    expect($lire())->toBe($avant)
        ->and($avant[0]['meta']['tabs'])->toBe(['all' => 4, 'draft' => 1, 'sent' => 1, 'overdue' => 1, 'paid' => 1])
        ->and($avant[0]['meta']['choices']['recipients'])->toHaveCount(4);

    C::basculer($this, $voisine);
    $chez = $this->getJson(C::url($voisine, '/overview'))->assertOk();

    expect($chez->json('meta.tabs'))->toBe($avant[0]['meta']['tabs'])
        ->and($chez->json('meta.totals'))->not->toBe($avant[0]['meta']['totals']);
});
