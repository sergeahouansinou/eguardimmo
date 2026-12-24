<?php

declare(strict_types=1);

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Organizations\Actions\CreateOrganization;
use App\Modules\Organizations\Data\NewOrganizationData;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Events\OrganizationApplicationSubmitted;
use App\Modules\Organizations\Listeners\PurgeApplicationsOfDeletedAccount;
use App\Modules\Organizations\Models\OrganizationApplication;
use App\Modules\Organizations\Models\OrganizationApplicationFile;
use App\Modules\Organizations\Support\FrenchCompanyNumber;
use App\Shared\Audit\AuditLog;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Notifications\NotificationsContext as N;

beforeEach(function (): void {
    Mail::fake();
    Storage::fake('organization_applications');
    config(['notifications.push.driver' => 'fake']);
    $this->compte = User::factory()->create();
    $this->jeton = $this->compte->createToken('iPhone', ['mobile'])->plainTextToken;
});

function donneesOrganisation(int $rang): NewOrganizationData
{
    return new NewOrganizationData(OrganizationKind::Agency, "Agence {$rang}", 'FR');
}

function corpsDemande(array $surcharge = []): array
{
    return [
        'kind' => 'agency',
        'first_name' => 'Koffi',
        'last_name' => 'Adjovi',
        'name' => 'Agence Mandat Sud',
        'email' => 'Contact@Mandat-Sud.test',
        'sector' => 'real_estate',
        'country' => 'FR',
        'siren' => '732829320',
        'siret' => '73282932000074',
        'phone' => '+33612345678',
        'address_line1' => '12 rue de la République',
        'postal_code' => '94450',
        'city' => 'Limeil-Brévannes',
        'vat_regime' => 'normal',
        'terms_accepted' => '1',
        'identity_document' => UploadedFile::fake()->image('cni.jpg', 600, 400),
        'logo' => UploadedFile::fake()->image('logo.png', 200, 200),
        ...$surcharge,
    ];
}

function deposerDemandePro(mixed $test, array $corps, ?string $jeton = null): TestResponse
{
    app('auth')->forgetGuards();

    return $test->withToken($jeton ?? $test->jeton)->post('/api/v1/organization-applications', $corps, ['Accept' => 'application/json']);
}

function renvoyer(mixed $test, string $id, array $corps, ?string $jeton = null): TestResponse
{
    app('auth')->forgetGuards();

    return $test->withToken($jeton ?? $test->jeton)->post("/api/v1/organization-applications/{$id}/resubmission", $corps, ['Accept' => 'application/json']);
}

function courante(mixed $test, ?string $jeton = null): TestResponse
{
    app('auth')->forgetGuards();

    return $test->withToken($jeton ?? $test->jeton)->getJson('/api/v1/organization-applications/current');
}

function refuser(OrganizationApplication $demande): void
{
    $demande->forceFill([
        'status' => ApplicationStatus::Rejected,
        'reviewed_at' => now(),
        'issues' => [['title' => 'Numéro SIREN non reconnu', 'detail' => 'Le SIREN saisi ne correspond pas au nom de l\'agence.']],
    ])->save();
}

it('valide le SIREN et le SIRET par la clé de Luhn', function (): void {
    expect(FrenchCompanyNumber::validSiren('732829320'))->toBeTrue()
        ->and(FrenchCompanyNumber::validSiren('732829321'))->toBeFalse()
        ->and(FrenchCompanyNumber::validSiren('73282932'))->toBeFalse()
        ->and(FrenchCompanyNumber::validSiren('73282932A'))->toBeFalse()
        ->and(FrenchCompanyNumber::validSiret('73282932000074', '732829320'))->toBeTrue()
        ->and(FrenchCompanyNumber::validSiret('73282932000075'))->toBeFalse()
        ->and(FrenchCompanyNumber::validSiret('73282932000074', '356000000'))->toBeFalse();
});

it('protège les trois routes : 401 sans jeton, 403 pour un jeton opérateur, 403 sans adresse vérifiée', function (): void {
    $this->getJson('/api/v1/organization-applications/current')->assertUnauthorized();
    $this->post('/api/v1/organization-applications', corpsDemande(), ['Accept' => 'application/json'])->assertUnauthorized();
    $this->post('/api/v1/organization-applications/'.fake()->uuid().'/resubmission', corpsDemande(), ['Accept' => 'application/json'])->assertUnauthorized();

    $operateur = $this->compte->createToken('console', ['operator'])->plainTextToken;
    courante($this, $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
    deposerDemandePro($this, corpsDemande(), $operateur)->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');

    $nonVerifie = User::factory()->unverified()->create();
    $jetonNonVerifie = $nonVerifie->createToken('iPhone', ['mobile'])->plainTextToken;
    deposerDemandePro($this, corpsDemande(), $jetonNonVerifie)->assertForbidden();

    expect(OrganizationApplication::query()->count())->toBe(0);
});

it('répond 404 quand le compte n\'a encore aucune demande', function (): void {
    courante($this)->assertNotFound()->assertJsonPath('code', 'organization_application_not_found');
});

it('dépose une demande : 201, état en cours, pièces sur le disque privé, audit, notification, e-mail en minuscules', function (): void {
    Event::fake([OrganizationApplicationSubmitted::class]);

    $reponse = deposerDemandePro($this, corpsDemande(['professional_card_number' => 'CPI 9401 2020 000 000 123']))->assertCreated();

    $demande = OrganizationApplication::query()->firstOrFail();
    $reponse->assertJsonPath('data.id', $demande->id)
        ->assertJsonPath('data.status', 'pending')
        ->assertJsonPath('data.kind', 'agency')
        ->assertJsonPath('data.name', 'Agence Mandat Sud')
        ->assertJsonPath('data.email', 'contact@mandat-sud.test')
        ->assertJsonPath('data.siren', '732829320')
        ->assertJsonPath('data.siret', '73282932000074')
        ->assertJsonPath('data.phone', '+33612345678')
        ->assertJsonPath('data.address', ['line1' => '12 rue de la République', 'postal_code' => '94450', 'city' => 'Limeil-Brévannes'])
        ->assertJsonPath('data.documents', ['identity_document' => true, 'identity_photo' => false, 'logo' => true, 'registration_document' => false])
        ->assertJsonPath('data.issues', [])
        ->assertJsonPath('data.reviewed_at', null)
        ->assertJsonPath('data.organization_id', null)
        ->assertJsonPath('data.trial_ends_at', null);
    $fichiers = OrganizationApplicationFile::query()->get();

    expect($demande->user_id)->toBe($this->compte->id)
        ->and($demande->status)->toBe(ApplicationStatus::Pending)
        ->and($fichiers->pluck('role.value')->sort()->values()->all())->toBe(['identity_document', 'logo'])
        ->and(Storage::disk('organization_applications')->allFiles())->toHaveCount(2)
        ->and($fichiers->every(fn (OrganizationApplicationFile $f): bool => Storage::disk('organization_applications')->exists($f->path) && str_starts_with($f->path, $demande->id.'/') && ! str_contains($f->path, 'cni') && strlen($f->sha256) === 64))->toBeTrue()
        ->and(AuditLog::query()->where('action', 'organizations.application.submitted')->where('actor_user_id', $this->compte->id)->count())->toBe(1);
    Event::assertDispatched(OrganizationApplicationSubmitted::class, fn (OrganizationApplicationSubmitted $e): bool => $e->applicationId === $demande->id && $e->userId === $this->compte->id && ! $e->resubmission);
});

it('prévient le demandeur dans l\'application', function (): void {
    deposerDemandePro($this, corpsDemande())->assertCreated();

    expect(N::nombre($this->compte, NotificationType::AccountProApplicationReceived))->toBe(1);
});

it('reprend la demande la plus récente sur /current et n\'expose jamais les chemins des pièces', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');

    $reponse = courante($this)->assertOk()->assertJsonPath('data.id', $id);

    expect(json_encode($reponse->json()))->not->toContain('path')->not->toContain('sha256')->not->toContain('cni');
});

it('refuse une deuxième demande tant qu\'une demande est en cours ou à corriger : 409 sans rien créer', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');

    deposerDemandePro($this, corpsDemande())->assertConflict()->assertJsonPath('code', 'organization_application_already_open');

    refuser(OrganizationApplication::query()->findOrFail($id));
    deposerDemandePro($this, corpsDemande())->assertConflict()->assertJsonPath('code', 'organization_application_already_open');

    expect(OrganizationApplication::query()->count())->toBe(1)->and(Storage::disk('organization_applications')->allFiles())->toHaveCount(2);
});

it('autorise une nouvelle demande après une approbation', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');
    OrganizationApplication::query()->findOrFail($id)->forceFill(['status' => ApplicationStatus::Approved, 'reviewed_at' => now()])->save();

    deposerDemandePro($this, corpsDemande(['name' => 'Seconde agence']))->assertCreated();

    expect(OrganizationApplication::query()->count())->toBe(2);
    courante($this)->assertJsonPath('data.name', 'Seconde agence');
});

it('refuse au plafond d\'organisations possédées : 403 organization_limit_reached', function (): void {
    for ($i = 0; $i < 5; $i++) {
        app(CreateOrganization::class)->handle($this->compte, donneesOrganisation($i), 'Awa', 'Diallo');
    }

    deposerDemandePro($this, corpsDemande())->assertForbidden()->assertJsonPath('code', 'organization_limit_reached');

    expect(OrganizationApplication::query()->count())->toBe(0)->and(Storage::disk('organization_applications')->allFiles())->toBe([]);
});

dataset('corps invalides', [
    'kind inconnu' => [['kind' => 'syndic'], 'kind'],
    'prénom vide' => [['first_name' => ''], 'first_name'],
    'prénom avec balise' => [['first_name' => 'Koffi<script>'], 'first_name'],
    'nom trop long' => [['last_name' => str_repeat('a', 61)], 'last_name'],
    'nom d\'agence trop court' => [['name' => 'A'], 'name'],
    'e-mail invalide' => [['email' => 'pas-un-email'], 'email'],
    'secteur inconnu' => [['sector' => 'finance'], 'sector'],
    'autre sans précision' => [['sector' => 'other'], 'sector_other'],
    'précision hors autre' => [['sector' => 'real_estate', 'sector_other' => 'Syndic'], 'sector_other'],
    'pays hors liste' => [['country' => 'BJ'], 'country'],
    'SIREN de 8 chiffres' => [['siren' => '73282932'], 'siren'],
    'SIREN avec lettre' => [['siren' => '73282932A'], 'siren'],
    'SIREN à clé fausse' => [['siren' => '732829321', 'siret' => null], 'siren'],
    'SIRET de 13 chiffres' => [['siret' => '7328293200007'], 'siret'],
    'SIRET à clé fausse' => [['siret' => '73282932000075'], 'siret'],
    'SIRET d\'un autre SIREN' => [['siret' => '35600000000048'], 'siret'],
    'téléphone sans indicatif' => [['phone' => '0612345678'], 'phone'],
    'téléphone trop court' => [['phone' => '+3361234'], 'phone'],
    'adresse vide' => [['address_line1' => ''], 'address_line1'],
    'code postal de 4 chiffres' => [['postal_code' => '9445'], 'postal_code'],
    'ville vide' => [['city' => ''], 'city'],
    'régime inconnu' => [['vat_regime' => 'reel'], 'vat_regime'],
    'conditions refusées' => [['terms_accepted' => '0'], 'terms_accepted'],
    'conditions absentes' => [['terms_accepted' => null], 'terms_accepted'],
]);

it('valide les champs en liste blanche : 422 sans rien créer', function (array $surcharge, string $champ): void {
    deposerDemandePro($this, corpsDemande($surcharge))->assertUnprocessable()->assertJsonValidationErrors($champ);

    expect(OrganizationApplication::query()->count())->toBe(0)->and(Storage::disk('organization_applications')->allFiles())->toBe([]);
})->with('corps invalides');

it('exige la pièce d\'identité et le logo', function (string $piece): void {
    deposerDemandePro($this, corpsDemande([$piece => null]))->assertUnprocessable()->assertJsonValidationErrors($piece);

    expect(OrganizationApplication::query()->count())->toBe(0);
})->with(['identity_document', 'logo']);

it('accepte un PDF pour la pièce d\'identité et le document d\'existence, et une photo facultative', function (): void {
    $pdf = fn (string $nom): UploadedFile => UploadedFile::fake()->createWithContent($nom, "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n");

    $reponse = deposerDemandePro($this, corpsDemande([
        'identity_document' => $pdf('passeport.pdf'),
        'registration_document' => $pdf('kbis.pdf'),
        'identity_photo' => UploadedFile::fake()->image('moi.webp', 300, 300),
    ]))->assertCreated();

    expect($reponse->json('data.documents'))->toBe(['identity_document' => true, 'identity_photo' => true, 'logo' => true, 'registration_document' => true])
        ->and(OrganizationApplicationFile::query()->where('role', 'identity_document')->firstOrFail()->mime_type)->toBe('application/pdf');
});

dataset('pièces refusées', [
    'code PHP' => [fn () => UploadedFile::fake()->createWithContent('cni.jpg', '<?php system($_GET["c"]); ?>')],
    'PNG polyglotte' => [fn () => UploadedFile::fake()->createWithContent('cni.png', (string) UploadedFile::fake()->image('a.png', 100, 100)->getContent()."<?php system('id'); ?>")],
    'SVG' => [fn () => UploadedFile::fake()->createWithContent('cni.png', '<svg xmlns="http://www.w3.org/2000/svg" onload="alert(1)"><rect width="10" height="10"/></svg>')],
    'HTML déguisé en PDF' => [fn () => UploadedFile::fake()->createWithContent('cni.pdf', '<html><script>alert(1)</script></html>')],
    'texte' => [fn () => UploadedFile::fake()->createWithContent('cni.jpg', 'ceci est du texte')],
    'GIF' => [fn () => UploadedFile::fake()->image('cni.gif', 100, 100)],
    'plus de 5 Mo' => [fn () => UploadedFile::fake()->image('cni.jpg', 100, 100)->size(6000)],
    'minuscule' => [fn () => UploadedFile::fake()->image('cni.png', 4, 4)],
]);

it('refuse une pièce d\'après son contenu et non son extension, sans rien stocker', function (Closure $fichier): void {
    deposerDemandePro($this, corpsDemande(['identity_document' => $fichier()]))->assertUnprocessable()->assertJsonValidationErrors('identity_document');

    expect(OrganizationApplication::query()->count())->toBe(0)->and(Storage::disk('organization_applications')->allFiles())->toBe([]);
})->with('pièces refusées');

it('refuse un PDF comme logo ou comme photo : seules les images y sont admises', function (string $piece): void {
    $pdf = UploadedFile::fake()->createWithContent('x.pdf', "%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\ntrailer\n<< /Root 1 0 R >>\n%%EOF\n");

    deposerDemandePro($this, corpsDemande([$piece => $pdf]))->assertUnprocessable()->assertJsonValidationErrors($piece);
})->with(['logo', 'identity_photo']);

it('régénère le nom du fichier stocké et réencode les images', function (): void {
    deposerDemandePro($this, corpsDemande(['identity_document' => UploadedFile::fake()->image('../../etc/passwd.jpg', 800, 600)]))->assertCreated();

    $piece = OrganizationApplicationFile::query()->where('role', 'identity_document')->firstOrFail();

    expect($piece->path)->toMatch('/^[0-9a-f-]{36}\/[0-9a-f-]{36}\.jpg$/')
        ->and($piece->original_name)->not->toContain('/')
        ->and(getimagesizefromstring((string) Storage::disk('organization_applications')->get($piece->path)))->not->toBeFalse();
});

it('limite le dépôt à cinq par heure : 429 au sixième essai', function (): void {
    for ($i = 0; $i < 5; $i++) {
        deposerDemandePro($this, corpsDemande(['kind' => 'syndic']))->assertUnprocessable();
    }

    deposerDemandePro($this, corpsDemande())->assertStatus(429);
});

it('ne laisse pas un compte corriger la demande d\'un autre : 404, avant même la validation du corps', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');
    refuser(OrganizationApplication::query()->findOrFail($id));
    $voisin = User::factory()->create();
    $jetonVoisin = $voisin->createToken('Pixel', ['mobile'])->plainTextToken;

    renvoyer($this, $id, corpsDemande(), $jetonVoisin)->assertNotFound()->assertJsonPath('code', 'organization_application_not_found');
    renvoyer($this, $id, ['kind' => 'syndic'], $jetonVoisin)->assertNotFound();
    courante($this, $jetonVoisin)->assertNotFound();

    expect(OrganizationApplication::query()->findOrFail($id)->status)->toBe(ApplicationStatus::Rejected);
});

it('répond 404 pour un identifiant qui n\'est pas un UUID', function (): void {
    renvoyer($this, 'pas-un-uuid', corpsDemande())->assertNotFound();
});

it('refuse de renvoyer une demande qui n\'est pas refusée : 409', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');

    renvoyer($this, $id, corpsDemande())->assertConflict()->assertJsonPath('code', 'organization_application_not_rejected');
});

it('expose les points à corriger d\'une demande refusée', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');
    refuser(OrganizationApplication::query()->findOrFail($id));

    courante($this)->assertOk()
        ->assertJsonPath('data.status', 'rejected')
        ->assertJsonPath('data.issues', [['title' => 'Numéro SIREN non reconnu', 'detail' => 'Le SIREN saisi ne correspond pas au nom de l\'agence.']])
        ->assertJsonPath('data.reviewed_at', OrganizationApplication::query()->findOrFail($id)->reviewed_at?->toIso8601String());
});

it('corrige et renvoie une demande refusée : retour en cours, pièces remplacées une à une, anciennes pièces effacées', function (): void {
    Event::fake([OrganizationApplicationSubmitted::class]);
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');
    refuser(OrganizationApplication::query()->findOrFail($id));
    $anciens = OrganizationApplicationFile::query()->pluck('path', 'role')->all();
    $ancienLogo = OrganizationApplicationFile::query()->where('role', 'logo')->firstOrFail()->path;

    renvoyer($this, $id, corpsDemande([
        'name' => 'Agence Mandat Sud Corrigée',
        'siren' => '356000000',
        'siret' => null,
        'identity_document' => null,
        'logo' => UploadedFile::fake()->image('nouveau.png', 300, 300),
        'registration_document' => UploadedFile::fake()->image('kbis.jpg', 500, 700),
    ]))->assertOk()
        ->assertJsonPath('data.id', $id)
        ->assertJsonPath('data.status', 'pending')
        ->assertJsonPath('data.name', 'Agence Mandat Sud Corrigée')
        ->assertJsonPath('data.issues', [])
        ->assertJsonPath('data.reviewed_at', null)
        ->assertJsonPath('data.documents', ['identity_document' => true, 'identity_photo' => false, 'logo' => true, 'registration_document' => true]);

    $logo = OrganizationApplicationFile::query()->where('role', 'logo')->firstOrFail();

    expect(OrganizationApplication::query()->count())->toBe(1)
        ->and(OrganizationApplicationFile::query()->count())->toBe(3)
        ->and($logo->path)->not->toBe($ancienLogo)
        ->and(Storage::disk('organization_applications')->exists($ancienLogo))->toBeFalse()
        ->and(Storage::disk('organization_applications')->exists($logo->path))->toBeTrue()
        ->and(OrganizationApplicationFile::query()->where('role', 'identity_document')->firstOrFail()->path)->toBe($anciens['identity_document'])
        ->and(Storage::disk('organization_applications')->allFiles())->toHaveCount(3)
        ->and(AuditLog::query()->where('action', 'organizations.application.resubmitted')->count())->toBe(1);
    Event::assertDispatched(OrganizationApplicationSubmitted::class, fn (OrganizationApplicationSubmitted $e): bool => $e->resubmission);
});

it('valide aussi une correction : 422, la demande refusée reste intacte', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');
    refuser(OrganizationApplication::query()->findOrFail($id));

    renvoyer($this, $id, corpsDemande(['siren' => '732829321', 'identity_document' => null, 'logo' => null]))->assertUnprocessable()->assertJsonValidationErrors('siren');

    $demande = OrganizationApplication::query()->findOrFail($id);
    expect($demande->status)->toBe(ApplicationStatus::Rejected)->and($demande->siren)->toBe('732829320')->and(Storage::disk('organization_applications')->allFiles())->toHaveCount(2);
});

it('limite les corrections à dix par heure : 429', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');

    for ($i = 0; $i < 10; $i++) {
        renvoyer($this, $id, ['kind' => 'syndic'])->assertUnprocessable();
    }

    renvoyer($this, $id, corpsDemande())->assertStatus(429);
});

it('annonce une agence suspendue dans les profils pour que l\'application la verrouille', function (): void {
    $organisation = app(CreateOrganization::class)->handle($this->compte, donneesOrganisation(0), 'Awa', 'Diallo');

    $profil = fn () => collect($this->withToken($this->jeton)->getJson('/api/v1/me/profiles')->assertOk()->json('data'))->firstWhere('meta.organization', $organisation->id);

    expect($profil()['meta']['suspended'])->toBeFalse();

    $organisation->forceFill(['suspended_at' => now(), 'suspension_reason' => 'abuse'])->save();
    app('auth')->forgetGuards();

    expect($profil()['meta']['suspended'])->toBeTrue();
});

it('efface les pièces d\'un compte supprimé : demande non tranchée supprimée, demande approuvée conservée sans pièces', function (): void {
    $id = deposerDemandePro($this, corpsDemande())->assertCreated()->json('data.id');
    OrganizationApplication::query()->findOrFail($id)->forceFill(['status' => ApplicationStatus::Approved, 'reviewed_at' => now()])->save();
    $deuxieme = deposerDemandePro($this, corpsDemande(['name' => 'Seconde']))->assertCreated()->json('data.id');
    $voisin = User::factory()->create();
    deposerDemandePro($this, corpsDemande(), $voisin->createToken('Pixel', ['mobile'])->plainTextToken)->assertCreated();

    app(PurgeApplicationsOfDeletedAccount::class)->handle(new AccountDeleted($this->compte->id));

    expect(OrganizationApplication::query()->whereKey($id)->exists())->toBeTrue()
        ->and(OrganizationApplication::query()->whereKey($deuxieme)->exists())->toBeFalse()
        ->and(OrganizationApplicationFile::query()->count())->toBe(2)
        ->and(Storage::disk('organization_applications')->allFiles())->toHaveCount(2)
        ->and(AuditLog::query()->where('action', 'organizations.application.purged')->count())->toBe(2);
});
