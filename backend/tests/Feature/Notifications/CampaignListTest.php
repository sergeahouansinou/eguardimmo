<?php

declare(strict_types=1);

use App\Modules\Properties\Models\Unit;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Notifications\CampaignsContext as C;
use Tests\Feature\Tenant\TenantContext as T;

beforeEach(function (): void {
    L::semer();
    C::fournisseur();
    $this->travelTo(CarbonImmutable::parse(C::AUJOURDHUI));
    $this->org = T::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->locataire = C::locataire($this->org, 'koffi@exemple.fr');
    $this->immeuble = L::dans($this->org, function (): array {
        $lot = Unit::query()->findOrFail($this->locataire['lease']->units()->firstOrFail()->unit_id);

        return ['id' => $lot->property_id, 'name' => $lot->property->name];
    });
    $this->lister = fn (string $requete = '') => C::appeler($this, $this->org, $this->titulaire, 'GET', $requete)->assertOk();
});

it('estime les destinataires des brouillons et nomme les immeubles visés', function (): void {
    C::creer($this, $this->org, $this->titulaire, ['subject' => 'Eau', 'building_ids' => [$this->immeuble['id']]]);
    C::creer($this, $this->org, $this->titulaire, ['subject' => 'Tous']);

    ($this->lister)()
        ->assertJsonPath('data.0.building_names', [])
        ->assertJsonPath('data.0.estimated_recipient_count', 1)
        ->assertJsonPath('data.1.building_names', [$this->immeuble['name']])
        ->assertJsonPath('data.1.estimated_recipient_count', 1);
});

it('filtre par destinataires, cherche dans l\'objet ou le texte et pagine par numéro', function (): void {
    C::creer($this, $this->org, $this->titulaire, ['subject' => 'Coupure', 'body' => 'La chaudière sera révisée.']);
    C::creer($this, $this->org, $this->titulaire, ['subject' => 'Relevé', 'audience' => 'mandants', 'body' => 'Votre relevé est prêt.']);
    $sujets = fn (string $requete): array => ($this->lister)($requete)->json('data.*.subject');

    expect($sujets('?audience=mandants'))->toBe(['Relevé'])
        ->and($sujets('?audience=tenants'))->toBe(['Coupure'])
        ->and($sujets('?search=chaudi'))->toBe([])
        ->and($sujets('?search=chaudi&search_in=body'))->toBe(['Coupure'])
        ->and($sujets('?search=coup&search_in=all'))->toBe(['Coupure'])
        ->and($sujets('?search=%25'))->toBe([]);

    ($this->lister)('?page=2&per_page=1')
        ->assertJsonPath('data.0.subject', 'Coupure')
        ->assertJsonPath('meta.page', 2)->assertJsonPath('meta.current_page', 2)->assertJsonPath('meta.total', 2)->assertJsonPath('meta.last_page', 2)
        ->assertJsonPath('counts.all', 2);
});

it('trie par objet ou par état en pagination numérotée', function (): void {
    C::creer($this, $this->org, $this->titulaire, ['subject' => 'bilan']);
    $envoyee = C::creer($this, $this->org, $this->titulaire, ['subject' => 'Ascenseur']);
    C::creer($this, $this->org, $this->titulaire, ['subject' => 'Chaudière']);
    C::envoyer($this, $this->org, $this->titulaire, $envoyee)->assertOk();
    $sujets = fn (string $requete): array => ($this->lister)($requete)->json('data.*.subject');

    expect($sujets('?sort=subject'))->toBe(['Ascenseur', 'bilan', 'Chaudière'])
        ->and($sujets('?sort=subject&direction=desc'))->toBe(['Chaudière', 'bilan', 'Ascenseur'])
        ->and($sujets('?sort=status'))->toBe(['Chaudière', 'bilan', 'Ascenseur'])
        ->and($sujets('?sort=status&direction=desc'))->toBe(['Ascenseur', 'Chaudière', 'bilan']);

    ($this->lister)('?sort=subject')->assertJsonPath('meta.page', 1)->assertJsonPath('meta.total', 3);
});

it('compte à part les destinataires sans adresse e-mail', function (): void {
    C::locataire($this->org);
    $id = C::creer($this, $this->org, $this->titulaire);
    C::envoyer($this, $this->org, $this->titulaire, $id)->assertOk();

    ($this->lister)()->assertJsonPath('stats.skipped_no_email', 1)->assertJsonPath('data.0.estimated_recipient_count', null);
});

it('refuse une audience, une cible de recherche ou une page hors format', function (string $requete, string $champ): void {
    C::appeler($this, $this->org, $this->titulaire, 'GET', $requete)->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([['?audience=prestataires', 'audience'], ['?search_in=notes', 'search_in'], ['?page=0', 'page'], ['?sort=body', 'sort'], ['?sort=subject&direction=up', 'direction']]);

it('lit une page de brouillons en un nombre de requêtes qui ne dépend pas de leur nombre', function (): void {
    $compter = function (): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        ($this->lister)('?page=1');
        $n = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $n;
    };
    C::creer($this, $this->org, $this->titulaire, ['building_ids' => [$this->immeuble['id']]]);
    $compter();
    $une = $compter();

    foreach (range(2, 6) as $n) {
        C::creer($this, $this->org, $this->titulaire, ['subject' => "Diffusion {$n}", 'building_ids' => [$this->immeuble['id']]]);
    }

    expect($compter())->toBe($une);
});
