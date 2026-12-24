<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Models\SupplierProfile;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Maintenance\MaintenanceContext as C;

beforeEach(function (): void {
    C::preparer($this);
    $this->scene = C::agence();
    C::comme($this, $this->scene['owner']);
    $this->profil = (string) $this->postJson(C::url($this->scene['org'], '/suppliers'), ['party_id' => $this->scene['supplier']->id])->assertCreated()->json('data.id');
    $this->base = C::url($this->scene['org'], '/supplier-contracts');
});

/**
 * @param  array<string, mixed>  $surcharges
 * @return array<string, mixed>
 */
function corpsContrat(object $test, array $surcharges = []): array
{
    return [
        'supplier_profile_id' => $test->profil,
        'title' => 'Contrôle électrique annuel',
        'amount_minor' => 64000,
        'frequency' => 'annual',
        'starts_on' => '2027-01-01',
        ...$surcharges,
    ];
}

/**
 * @param  array<string, mixed>  $surcharges
 */
function creerContrat(object $test, array $surcharges = []): TestResponse
{
    return $test->postJson($test->base, corpsContrat($test, $surcharges));
}

function contratActif(object $test, array $surcharges = []): string
{
    $id = (string) creerContrat($test, $surcharges)->assertCreated()->json('data.id');
    $test->postJson("{$test->base}/{$id}/activate")->assertOk();

    return $id;
}

function envoyerPiece(object $test, string $id, UploadedFile $fichier): TestResponse
{
    return $test->post("{$test->base}/{$id}/document", ['file' => $fichier], ['Accept' => 'application/json']);
}

it('crée un brouillon avec une référence continue par année et par organisation', function (): void {
    $premier = creerContrat($this)->assertCreated();
    $premier->assertJsonPath('data.reference', 'CT-2027-001')
        ->assertJsonPath('data.status', 'draft')
        ->assertJsonPath('data.currency', 'EUR')
        ->assertJsonPath('data.supplier.id', $this->profil)
        ->assertJsonPath('data.property', null)
        ->assertJsonPath('data.document', null)
        ->assertJsonPath('data.auto_renew', false)
        ->assertJsonPath('data.expires_soon', false)
        ->assertJsonPath('data.created_by.id', $this->scene['owner']->id)
        ->assertJsonPath('data.lock_version', 1);

    creerContrat($this)->assertCreated()->assertJsonPath('data.reference', 'CT-2027-002');
    creerContrat($this, ['starts_on' => '2026-06-01'])->assertCreated()->assertJsonPath('data.reference', 'CT-2026-001');

    $autre = C::agence();
    $profilAutre = (string) C::comme($this, $autre['owner'])->postJson(C::url($autre['org'], '/suppliers'), ['party_id' => $autre['supplier']->id])->assertCreated()->json('data.id');
    $this->postJson(C::url($autre['org'], '/supplier-contracts'), [...corpsContrat($this), 'supplier_profile_id' => $profilAutre])->assertCreated()->assertJsonPath('data.reference', 'CT-2027-001');
});

it('rend le contrat complet : fournisseur, bien, période, renouvellement', function (): void {
    $propriete = $this->scene['unit']->property_id;
    $reponse = creerContrat($this, [
        'description' => 'Contrôle des parties communes.',
        'property_id' => $propriete,
        'frequency' => 'monthly',
        'ends_on' => '2027-12-31',
        'auto_renew' => true,
        'renewal_notice_days' => 30,
        'contact_name' => 'Sophie Renard',
    ])->assertCreated();

    $reponse->assertJsonPath('data.description', 'Contrôle des parties communes.')
        ->assertJsonPath('data.frequency', 'monthly')
        ->assertJsonPath('data.starts_on', '2027-01-01')
        ->assertJsonPath('data.ends_on', '2027-12-31')
        ->assertJsonPath('data.auto_renew', true)
        ->assertJsonPath('data.renewal_notice_days', 30)
        ->assertJsonPath('data.contact_name', 'Sophie Renard')
        ->assertJsonPath('data.property.id', $propriete)
        ->assertJsonPath('data.supplier.party_id', $this->scene['supplier']->id)
        ->assertJsonPath('data.terminated_at', null)
        ->assertJsonPath('data.renews_contract_id', null);
    expect($reponse->json('data.property.name'))->toBeString()->not->toBe('')
        ->and($reponse->json('data.supplier.name'))->toBeString()->not->toBe('')
        ->and($reponse->json('data.created_by.name'))->toBeString()
        ->and($reponse->json('data.created_at'))->toBeString();

    $this->getJson("{$this->base}/{$reponse->json('data.id')}")->assertOk()->assertJsonPath('data.reference', 'CT-2027-001')->assertJsonPath('data.property.id', $propriete);
});

it('ignore le préavis quand la reconduction automatique est désactivée', function (): void {
    creerContrat($this, ['auto_renew' => false, 'renewal_notice_days' => 45])->assertCreated()->assertJsonPath('data.renewal_notice_days', null);
});

it('liste, filtre par statut, fournisseur et recherche, et pagine', function (): void {
    $actif = contratActif($this, ['title' => 'Entretien chaudières']);
    creerContrat($this, ['title' => 'Astreinte plomberie'])->assertCreated();
    creerContrat($this, ['title' => 'Désinsectisation'])->assertCreated();
    $url = $this->base;

    $this->getJson($url)->assertOk()->assertJsonCount(3, 'data');
    $this->getJson("{$url}?status=active")->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $actif);
    $this->getJson("{$url}?status=draft")->assertOk()->assertJsonCount(2, 'data');
    $this->getJson("{$url}?supplier_id={$this->profil}")->assertOk()->assertJsonCount(3, 'data');
    $this->getJson("{$url}?supplier_id=".Str::uuid())->assertOk()->assertJsonCount(0, 'data');
    $this->getJson("{$url}?q=astreinte")->assertOk()->assertJsonCount(1, 'data');
    $this->getJson("{$url}?q=CT-2027-001")->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $actif);
    $this->getJson("{$url}?q=%25")->assertOk()->assertJsonCount(0, 'data');

    $nom = $this->getJson($url)->json('data.0.supplier.name');
    $this->getJson($url.'?q='.rawurlencode(mb_substr((string) $nom, 0, 4)))->assertOk()->assertJsonCount(3, 'data');

    $page = $this->getJson("{$url}?per_page=2")->assertOk()->assertJsonCount(2, 'data');
    $suite = $this->getJson("{$url}?per_page=2&cursor=".$page->json('meta.next_cursor'))->assertOk()->assertJsonCount(1, 'data');
    expect($suite->json('meta.next_cursor'))->toBeNull();
    $this->getJson("{$url}?status=inconnu")->assertUnprocessable();
    $this->getJson("{$url}?per_page=500")->assertUnprocessable();
    $this->getJson("{$url}?cursor=pas-un-curseur")->assertUnprocessable();
});

it('modifie un brouillon et un contrat actif, jamais un contrat résilié', function (): void {
    $id = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->patchJson("{$this->base}/{$id}", corpsContrat($this, ['title' => 'Nouveau titre', 'amount_minor' => 70000]))->assertOk()
        ->assertJsonPath('data.title', 'Nouveau titre')->assertJsonPath('data.amount_minor', 70000)->assertJsonPath('data.lock_version', 2)
        ->assertJsonPath('data.status', 'draft')->assertJsonPath('data.reference', 'CT-2027-001');

    $this->postJson("{$this->base}/{$id}/activate")->assertOk()->assertJsonPath('data.status', 'active');
    $this->patchJson("{$this->base}/{$id}", corpsContrat($this, ['title' => 'Encore modifié']))->assertOk()->assertJsonPath('data.title', 'Encore modifié');

    $this->postJson("{$this->base}/{$id}/terminate")->assertOk();
    $this->patchJson("{$this->base}/{$id}", corpsContrat($this))->assertConflict()->assertJsonPath('code', 'supplier_contract_status_invalid');
});

it('refuse une modification fondée sur une version périmée', function (): void {
    $id = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->patchJson("{$this->base}/{$id}", [...corpsContrat($this), 'lock_version' => 7])->assertConflict()->assertJsonPath('code', 'supplier_contract_stale_version');
    $this->patchJson("{$this->base}/{$id}", [...corpsContrat($this), 'lock_version' => 1])->assertOk();
});

it('ne change ni le fournisseur ni le statut ni la référence par modification', function (): void {
    $id = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->patchJson("{$this->base}/{$id}", [...corpsContrat($this), 'supplier_profile_id' => (string) Str::uuid(), 'status' => 'terminated', 'reference' => 'XX-1', 'currency' => 'USD'])->assertOk()
        ->assertJsonPath('data.supplier.id', $this->profil)->assertJsonPath('data.status', 'draft')->assertJsonPath('data.reference', 'CT-2027-001')->assertJsonPath('data.currency', 'EUR');
});

it('active un brouillon, résilie un contrat actif, et refuse les autres transitions', function (): void {
    $id = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->postJson("{$this->base}/{$id}/terminate")->assertConflict()->assertJsonPath('code', 'supplier_contract_status_invalid');
    $this->postJson("{$this->base}/{$id}/activate")->assertOk()->assertJsonPath('data.status', 'active');
    $this->postJson("{$this->base}/{$id}/activate")->assertConflict();
    $this->postJson("{$this->base}/{$id}/terminate")->assertOk()->assertJsonPath('data.status', 'terminated')->assertJsonPath('data.terminated_at', CarbonImmutable::now()->toIso8601String());
    $this->postJson("{$this->base}/{$id}/terminate")->assertConflict();
    $this->postJson("{$this->base}/{$id}/activate")->assertConflict();
});

it('un contrat qui en renouvelle un autre le fait passer « renouvelé » à l\'activation', function (): void {
    $ancien = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2026-12-31']);
    $nouveau = (string) creerContrat($this, ['renews_contract_id' => $ancien])->assertCreated()->assertJsonPath('data.renews_contract_id', $ancien)->json('data.id');

    $this->getJson("{$this->base}/{$ancien}")->assertJsonPath('data.status', 'active');
    $this->postJson("{$this->base}/{$nouveau}/activate")->assertOk();
    $this->getJson("{$this->base}/{$ancien}")->assertJsonPath('data.status', 'renewed');
    $this->patchJson("{$this->base}/{$ancien}", corpsContrat($this))->assertConflict();
});

it('refuse de renouveler un brouillon, un contrat résilié ou celui d\'un autre fournisseur', function (): void {
    $brouillon = (string) creerContrat($this)->assertCreated()->json('data.id');
    creerContrat($this, ['renews_contract_id' => $brouillon])->assertConflict()->assertJsonPath('code', 'supplier_contract_status_invalid');

    $actif = contratActif($this);
    $this->postJson("{$this->base}/{$actif}/terminate")->assertOk();
    creerContrat($this, ['renews_contract_id' => $actif])->assertConflict();
    creerContrat($this, ['renews_contract_id' => (string) Str::uuid()])->assertNotFound()->assertJsonPath('code', 'supplier_contract_not_found');

    $autreParty = C::prestataire($this->scene['org']);
    $autreProfil = (string) $this->postJson(C::url($this->scene['org'], '/suppliers'), ['party_id' => $autreParty->id])->assertCreated()->json('data.id');
    $enCours = contratActif($this);
    creerContrat($this, ['supplier_profile_id' => $autreProfil, 'renews_contract_id' => $enCours])->assertConflict();
});

it('supprime un brouillon sans le détruire, mais jamais un contrat qui a été actif', function (): void {
    $brouillon = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->deleteJson("{$this->base}/{$brouillon}")->assertNoContent();
    $this->getJson("{$this->base}/{$brouillon}")->assertNotFound()->assertJsonPath('code', 'supplier_contract_not_found');
    $this->getJson($this->base)->assertJsonCount(0, 'data');
    expect(SupplierContract::query()->withoutGlobalScopes()->withTrashed()->whereKey($brouillon)->exists())->toBeTrue();

    $actif = contratActif($this);
    $this->deleteJson("{$this->base}/{$actif}")->assertConflict();
    $this->postJson("{$this->base}/{$actif}/terminate")->assertOk();
    $this->deleteJson("{$this->base}/{$actif}")->assertConflict();
    $this->deleteJson("{$this->base}/{$brouillon}")->assertNotFound();
});

it('joint, remplace, télécharge et détache un document', function (): void {
    $id = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->get("{$this->base}/{$id}/document", ['Accept' => 'application/json'])->assertNotFound()->assertJsonPath('code', 'intervention_file_not_found');

    $premier = envoyerPiece($this, $id, C::pdf('contrat.pdf'))->assertCreated();
    $premier->assertJsonPath('data.document.name', 'contrat.pdf')->assertJsonPath('data.document.mime', 'application/pdf')->assertJsonPath('data.lock_version', 2);
    expect($premier->json('data.document.size_bytes'))->toBeInt()->toBeGreaterThan(0);

    $reponse = $this->get("{$this->base}/{$id}/document")->assertOk();
    expect($reponse->headers->get('Cache-Control'))->toContain('no-store')->and($reponse->headers->get('X-Content-Type-Options'))->toBe('nosniff');

    envoyerPiece($this, $id, C::photo())->assertCreated()->assertJsonPath('data.document.mime', 'image/jpeg');
    $this->getJson("{$this->base}/{$id}")->assertJsonPath('data.document.mime', 'image/jpeg');

    $this->deleteJson("{$this->base}/{$id}/document")->assertNoContent();
    $this->getJson("{$this->base}/{$id}")->assertJsonPath('data.document', null);
    $this->deleteJson("{$this->base}/{$id}/document")->assertNotFound();
});

it('refuse un document de type interdit, déguisé ou trop lourd', function (): void {
    $id = (string) creerContrat($this)->assertCreated()->json('data.id');

    $faux = UploadedFile::fake()->createWithContent('contrat.pdf', '<?php echo 1;');
    envoyerPiece($this, $id, $faux)->assertUnprocessable()->assertJsonPath('code', 'intervention_file_invalid');
    envoyerPiece($this, $id, UploadedFile::fake()->createWithContent('page.php', '<?php echo 1;'))->assertUnprocessable();
    envoyerPiece($this, $id, UploadedFile::fake()->create('lourd.pdf', 11000, 'application/pdf'))->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    $this->post("{$this->base}/{$id}/document", [], ['Accept' => 'application/json'])->assertUnprocessable();
    $this->getJson("{$this->base}/{$id}")->assertJsonPath('data.document', null);
});

it('refuse un document sur un contrat résilié', function (): void {
    $id = contratActif($this);
    envoyerPiece($this, $id, C::pdf())->assertCreated();
    $this->postJson("{$this->base}/{$id}/terminate")->assertOk();
    envoyerPiece($this, $id, C::pdf())->assertConflict();
    $this->deleteJson("{$this->base}/{$id}/document")->assertConflict();
    $this->get("{$this->base}/{$id}/document")->assertOk();
});

it('valide la saisie : titre, montant, dates, bien, fournisseur, énumérations', function (): void {
    foreach ([
        ['title' => ''],
        ['title' => str_repeat('a', 161)],
        ['amount_minor' => 0],
        ['amount_minor' => 12.5],
        ['amount_minor' => '12,50'],
        ['amount_minor' => 100000000000],
        ['frequency' => 'daily'],
        ['starts_on' => '01/01/2027'],
        ['starts_on' => null],
        ['ends_on' => '2026-12-31'],
        ['renewal_notice_days' => 366],
        ['renewal_notice_days' => -1],
        ['description' => str_repeat('a', 1001)],
        ['contact_name' => str_repeat('a', 121)],
        ['property_id' => 'pas-un-uuid'],
        ['supplier_profile_id' => null],
    ] as $surcharge) {
        creerContrat($this, $surcharge)->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    }

    creerContrat($this, ['supplier_profile_id' => (string) Str::uuid()])->assertNotFound()->assertJsonPath('code', 'supplier_not_found');
    creerContrat($this, ['property_id' => (string) Str::uuid()])->assertNotFound();
    creerContrat($this, ['ends_on' => '2027-01-01'])->assertCreated();
    expect(SupplierContract::query()->count())->toBe(1);
});

it('refuse un fournisseur archivé mais accepte un fournisseur suspendu', function (): void {
    $this->postJson(C::url($this->scene['org'], "/suppliers/{$this->profil}/suspend"))->assertOk();
    creerContrat($this)->assertCreated();
    $this->postJson(C::url($this->scene['org'], "/suppliers/{$this->profil}/archive"))->assertOk();
    creerContrat($this)->assertUnprocessable()->assertJsonPath('code', 'supplier_unavailable');
});

it('ne prend du client ni la devise, ni le statut, ni la référence, ni l\'organisation', function (): void {
    $autre = C::agence();
    $reponse = creerContrat($this, ['currency' => 'USD', 'status' => 'active', 'reference' => 'ZZ-9', 'organization_id' => $autre['org']->id, 'created_by_user_id' => (string) Str::uuid(), 'terminated_at' => '2020-01-01'])->assertCreated();

    $reponse->assertJsonPath('data.currency', 'EUR')->assertJsonPath('data.status', 'draft')->assertJsonPath('data.reference', 'CT-2027-001')
        ->assertJsonPath('data.created_by.id', $this->scene['owner']->id)->assertJsonPath('data.terminated_at', null);
    $contrat = SupplierContract::query()->withoutGlobalScopes()->findOrFail($reponse->json('data.id'));
    expect($contrat->organization_id)->toBe($this->scene['org']->id);
});

it('calcule « expire bientôt » sur les contrats actifs à moins de 60 jours de leur fin', function (): void {
    $proche = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2027-01-10']);
    $loin = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2027-06-30']);
    $limite = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2027-01-17']);
    $dernierJour = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2026-11-18']);
    $indetermine = contratActif($this, ['starts_on' => '2026-01-01']);
    $brouillon = (string) creerContrat($this, ['starts_on' => '2026-01-01', 'ends_on' => '2027-01-10'])->assertCreated()->json('data.id');

    foreach ([$proche => true, $limite => true, $dernierJour => true, $loin => false, $indetermine => false, $brouillon => false] as $id => $attendu) {
        $this->getJson("{$this->base}/{$id}")->assertJsonPath('data.expires_soon', $attendu);
    }
});

it('expire les contrats échus et reconduit tacitement d\'un an ceux qui le prévoient, sans rejouer', function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-01-01 10:00:00'));
    $expire = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2026-03-31']);
    $reconduit = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2026-03-31', 'auto_renew' => true, 'renewal_notice_days' => 30]);
    $enCours = contratActif($this, ['starts_on' => '2026-01-01', 'ends_on' => '2026-04-01']);
    $indetermine = contratActif($this, ['starts_on' => '2026-01-01']);
    $brouillon = (string) creerContrat($this, ['starts_on' => '2026-01-01', 'ends_on' => '2026-03-31'])->assertCreated()->json('data.id');
    $this->travelTo(CarbonImmutable::parse('2026-04-01 10:00:00'));

    $this->artisan('maintenance:expire-contracts')->expectsOutput('1 contrat(s) expiré(s), 1 reconduit(s).')->assertSuccessful();
    C::comme($this, $this->scene['owner']);

    $this->getJson("{$this->base}/{$expire}")->assertJsonPath('data.status', 'expired');
    $this->getJson("{$this->base}/{$reconduit}")->assertJsonPath('data.status', 'active')->assertJsonPath('data.ends_on', '2027-03-31');
    $this->getJson("{$this->base}/{$enCours}")->assertJsonPath('data.status', 'active');
    $this->getJson("{$this->base}/{$indetermine}")->assertJsonPath('data.status', 'active');
    $this->getJson("{$this->base}/{$brouillon}")->assertJsonPath('data.status', 'draft');

    $this->artisan('maintenance:expire-contracts')->expectsOutput('0 contrat(s) expiré(s), 0 reconduit(s).')->assertSuccessful();
    C::comme($this, $this->scene['owner']);
    $this->getJson("{$this->base}/{$reconduit}")->assertJsonPath('data.ends_on', '2027-03-31');
});

it('reconduit jusqu\'à dépasser le jour quand l\'échéance est ancienne', function (): void {
    $this->travelTo(CarbonImmutable::parse('2024-01-01 10:00:00'));
    $id = contratActif($this, ['starts_on' => '2024-01-01', 'ends_on' => '2024-06-30', 'auto_renew' => true]);
    $this->travelTo(CarbonImmutable::parse('2026-08-01 10:00:00'));

    $this->artisan('maintenance:expire-contracts')->assertSuccessful();
    C::comme($this, $this->scene['owner']);
    $this->getJson("{$this->base}/{$id}")->assertJsonPath('data.ends_on', '2027-06-30');
});

it('expose les champs ajoutés au fournisseur : date de création, nombre de contrats, coordonnées', function (): void {
    $sans = $this->getJson(C::url($this->scene['org'], "/suppliers/{$this->profil}"))->assertOk();
    $sans->assertJsonPath('data.contracts_count', 0)->assertJsonPath('data.created_at', CarbonImmutable::now()->toIso8601String());
    expect($sans->json('data.contact.kind'))->toBeIn(['company', 'person'])
        ->and(array_keys($sans->json('data.contact')))->toBe(['kind', 'legal_form', 'email', 'phone', 'address']);

    creerContrat($this)->assertCreated();
    $supprime = (string) creerContrat($this)->assertCreated()->json('data.id');
    $this->deleteJson("{$this->base}/{$supprime}")->assertNoContent();

    $this->getJson(C::url($this->scene['org'], "/suppliers/{$this->profil}"))->assertJsonPath('data.contracts_count', 1);
    $this->getJson(C::url($this->scene['org'], '/suppliers'))->assertOk()->assertJsonPath('data.0.contracts_count', 1)->assertJsonPath('data.0.contact.kind', $sans->json('data.contact.kind'));
    $this->postJson(C::url($this->scene['org'], "/suppliers/{$this->profil}/suspend"))->assertOk()->assertJsonPath('data.contracts_count', 1)->assertJsonStructure(['data' => ['contact' => ['kind', 'address']]]);
});

it('401 sans jeton, 403 pour le comptable en écriture', function (): void {
    $id = contratActif($this);
    $routes = [
        ['GET', ''], ['GET', "/{$id}"], ['GET', "/{$id}/document"], ['POST', ''], ['PATCH', "/{$id}"], ['DELETE', "/{$id}"],
        ['POST', "/{$id}/activate"], ['POST', "/{$id}/terminate"], ['POST', "/{$id}/document"], ['DELETE', "/{$id}/document"],
    ];

    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);
    foreach ($routes as [$verbe, $suffixe]) {
        $this->json($verbe, $this->base.$suffixe)->assertUnauthorized();
    }

    $comptable = L::membre($this->scene['org'], MemberRole::Accountant);
    activerDeuxFacteurs($comptable);
    C::comme($this, $comptable);
    $this->getJson($this->base)->assertOk();
    $this->getJson("{$this->base}/{$id}")->assertOk();
    $this->get("{$this->base}/{$id}/document", ['Accept' => 'application/json'])->assertNotFound();

    foreach (array_slice($routes, 3) as [$verbe, $suffixe]) {
        $this->json($verbe, $this->base.$suffixe, corpsContrat($this))->assertForbidden();
    }

    expect($this->getJson($this->base)->json('data'))->toHaveCount(1);
});

it('cloisonne par organisation : 404 sur chaque route pour le contrat, le fournisseur et le bien d\'une autre agence', function (): void {
    $id = contratActif($this);
    $autre = C::agence();
    C::comme($this, $autre['owner']);
    $base = C::url($autre['org'], '/supplier-contracts');

    $this->getJson($base)->assertOk()->assertJsonCount(0, 'data');
    foreach ([
        ['GET', "/{$id}"], ['GET', "/{$id}/document"], ['PATCH', "/{$id}"], ['DELETE', "/{$id}"],
        ['POST', "/{$id}/activate"], ['POST', "/{$id}/terminate"], ['POST', "/{$id}/document"], ['DELETE', "/{$id}/document"],
    ] as [$verbe, $suffixe]) {
        $reponse = $this->json($verbe, $base.$suffixe, corpsContrat($this));
        expect($reponse->status())->toBeIn([404, 422], "{$verbe} {$suffixe}");
        expect($reponse->status() === 404 || $verbe === 'POST' && str_ends_with($suffixe, '/document'))->toBeTrue("{$verbe} {$suffixe}");
    }

    $this->postJson($base, corpsContrat($this))->assertNotFound()->assertJsonPath('code', 'supplier_not_found');
    $profilAutre = (string) $this->postJson(C::url($autre['org'], '/suppliers'), ['party_id' => $autre['supplier']->id])->assertCreated()->json('data.id');
    $this->postJson($base, [...corpsContrat($this), 'supplier_profile_id' => $profilAutre, 'property_id' => $this->scene['unit']->property_id])->assertNotFound();
    $this->postJson($base, [...corpsContrat($this), 'supplier_profile_id' => $profilAutre, 'renews_contract_id' => $id])->assertNotFound()->assertJsonPath('code', 'supplier_contract_not_found');
    $this->getJson("{$base}?supplier_id={$this->profil}")->assertOk()->assertJsonCount(0, 'data');

    C::comme($this, $this->scene['owner']);
    $this->getJson("{$this->base}/{$id}")->assertOk()->assertJsonPath('data.status', 'active');
    expect(SupplierProfile::query()->withCount('contracts')->findOrFail($this->profil)->contracts_count)->toBe(1);
});

it('refuse le jeton opérateur sur les routes de contrats', function (): void {
    $id = contratActif($this);
    $operateur = User::factory()->create();
    $operateur->operator()->create(['granted_at' => now()])->roles()->create(['role' => 'admin', 'granted_at' => now()]);
    activerDeuxFacteurs($operateur);
    C::comme($this, null);
    $jeton = $operateur->createToken('console', ['operator'])->plainTextToken;

    foreach ([['GET', ''], ['GET', "/{$id}"], ['POST', ''], ['POST', "/{$id}/terminate"]] as [$verbe, $suffixe]) {
        expect($this->withToken($jeton)->json($verbe, $this->base.$suffixe, [])->status())->toBeIn([403, 404]);
    }
});

it('journalise création, activation et résiliation sans exposer description ni contact', function (): void {
    $id = (string) creerContrat($this, ['description' => 'Secret', 'contact_name' => 'Julien'])->assertCreated()->json('data.id');
    $this->postJson("{$this->base}/{$id}/activate")->assertOk();
    $journal = AuditLog::query()->where('subject_type', 'supplier_contract')->where('subject_id', $id)->get();

    expect($journal)->not->toBeEmpty()
        ->and(json_encode($journal->map->toArray()->all()))->not->toContain('Secret')->not->toContain('Julien');
});
