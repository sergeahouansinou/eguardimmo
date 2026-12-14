<?php

declare(strict_types=1);

use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\Party;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Documents\DocumentsContext as D;

beforeEach(function (): void {
    Storage::fake('documents');
    $this->travelTo('2026-11-16 10:00:00');
    D::semer();
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->url = D::url($this->org, '/certificates');
    $this->actingAs($this->titulaire);

    $this->emetteur = D::partie($this->org);
    $nom = D::dans($this->org, fn (): string => Party::query()->findOrFail($this->emetteur)->display_name);
    $this->nomEmetteur = $nom;
    $this->piece = fn (string $type, array $surcharge = []): string => $this->postJson($this->url, [
        'subject_type' => 'organization', 'subject_id' => $this->org->id, 'certificate_type_term_id' => D::type($type), 'issued_on' => '2026-01-10', ...$surcharge,
    ])->assertCreated()->json('data.id');

    $fichier = D::dans($this->org, fn () => app(DocumentStore::class)->store(FileSource::contents(D::PDF), 'carte.pdf', FileCategory::Certificate));
    $this->carte = ($this->piece)('professional_card', ['expires_on' => '2028-11-15', 'stored_file_id' => $fichier->id, 'issuer_party_id' => $this->emetteur]);
    $this->rcp = ($this->piece)('professional_liability', ['expires_on' => '2026-12-31']);
    $this->garantie = ($this->piece)('financial_guarantee', ['issued_on' => '2025-01-10', 'expires_on' => '2026-01-10', 'values' => ['guaranteed_amount' => 12000000]]);
});

it('résume les pièces : suivies, valides, à renouveler, échues, prochaine échéance et alertes', function (): void {
    $resume = $this->getJson("{$this->url}/summary")->assertOk()->json('data');

    expect($resume)->toMatchArray(['total' => 3, 'with_file' => 1, 'valid' => 1, 'to_renew' => 1, 'expired' => 1, 'professional_card_valid' => true])
        ->and($resume['next_expiry']['days'])->toBe(45)
        ->and($resume['next_expiry']['certificate']['id'])->toBe($this->rcp)
        ->and(array_column($resume['alerts'], 'id'))->toBe([$this->garantie, $this->rcp])
        ->and(array_column($resume['alerts'], 'state'))->toBe(['expired', 'to_renew']);
});

it('limite le résumé à un objet et ignore les pièces remplacées', function (): void {
    $this->postJson("{$this->url}/{$this->rcp}/renew", ['issued_on' => '2026-11-16', 'expires_on' => '2027-12-31'])->assertCreated();

    expect($this->getJson("{$this->url}/summary?subject_type=organization&subject_id={$this->org->id}")->assertOk()->json('data'))->toMatchArray(['total' => 3, 'to_renew' => 0, 'valid' => 2])
        ->and($this->getJson("{$this->url}/summary?subject_type=party&subject_id={$this->emetteur}")->assertOk()->json('data'))->toMatchArray(['total' => 0, 'next_expiry' => null, 'alerts' => [], 'professional_card_valid' => false]);
    $this->getJson("{$this->url}/summary?subject_type=organization")->assertUnprocessable();
});

it('nomme l\'émetteur dans la liste et le détail', function (): void {
    $attendu = ['id' => $this->emetteur, 'name' => $this->nomEmetteur];

    $this->getJson("{$this->url}/{$this->carte}")->assertOk()->assertJsonPath('data.issuer', $attendu);
    expect(collect($this->getJson($this->url)->assertOk()->json('data'))->pluck('issuer', 'id')->all())->toEqual([$this->carte => $attendu, $this->rcp => null, $this->garantie => null]);
});

it('retrace la chaîne des renouvellements depuis n\'importe lequel de ses maillons', function (): void {
    $nouvelle = $this->postJson("{$this->url}/{$this->rcp}/renew", ['issued_on' => '2026-11-16', 'expires_on' => '2027-12-31'])->assertCreated()->json('data.id');

    foreach ([$this->rcp, $nouvelle] as $maillon) {
        expect(array_column($this->getJson("{$this->url}/{$maillon}/history")->assertOk()->json('data'), 'id'))->toBe([$nouvelle, $this->rcp]);
    }

    expect($this->getJson("{$this->url}/{$this->carte}/history")->assertOk()->json('data'))->toHaveCount(1);
});

it('protège le résumé et l\'historique : 401, lecture ouverte aux rôles, 404 hors organisation', function (): void {
    D::changerDeCompte($this, D::membre($this->org, MemberRole::Accountant));
    $this->getJson("{$this->url}/summary")->assertOk();
    $this->getJson("{$this->url}/{$this->rcp}/history")->assertOk();

    $autre = D::organisation();
    D::changerDeCompte($this, D::titulaire($autre));
    $this->getJson("{$this->url}/summary")->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->getJson(D::url($autre, "/certificates/{$this->rcp}/history"))->assertNotFound()->assertJsonPath('code', 'certificate_not_found');
    expect($this->getJson(D::url($autre, '/certificates/summary'))->assertOk()->json('data.total'))->toBe(0);

    auth()->forgetGuards();
    $this->getJson("{$this->url}/summary")->assertUnauthorized();
    $this->getJson("{$this->url}/{$this->rcp}/history")->assertUnauthorized();
});
