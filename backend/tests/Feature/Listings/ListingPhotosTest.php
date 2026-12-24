<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\ListingPhoto;
use App\Modules\Listings\Support\ListingPhotoRules;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Storage::fake('listing_photos');
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->annonce = M::annonce($this->org);
    $this->envoyer = function (UploadedFile|string|null $fichier, ?string $annonceId = null, ?object $org = null) {
        $url = M::url($org ?? $this->org, '/'.($annonceId ?? $this->annonce->id).'/photos');

        return $this->post($url, $fichier === null ? [] : ['photo' => $fichier], ['Accept' => 'application/json']);
    };
});

/**
 * Dépose une photo réelle puis renvoie la ligne : le fichier est lu par le flux public comme en production.
 */
function photoDeposee(object $test, string $nom = 'p.jpg', int $largeur = 800, int $hauteur = 600): array
{
    return ($test->envoyer)(UploadedFile::fake()->image($nom, $largeur, $hauteur))->assertCreated()->json('data');
}

it('dépose une photo : fichier privé sous un nom régénéré, position suivante, URL absolue de la route publique', function (): void {
    $this->actingAs($this->titulaire);

    $premiere = photoDeposee($this, 'photo-de-la-cuisine.jpg');
    $seconde = photoDeposee($this, 'salon.png');

    $fichiers = Storage::disk('listing_photos')->allFiles();
    $enBase = ListingPhoto::query()->orderBy('position')->get();

    expect($premiere)->toBe(['id' => $enBase[0]->id, 'url' => url("/api/v1/marketplace/listings/{$this->annonce->public_ref}/photos/{$enBase[0]->id}"), 'position' => 1])
        ->and($seconde['position'])->toBe(2)
        ->and($fichiers)->toHaveCount(2)->and($fichiers)->toEqualCanonicalizing([$enBase[0]->path, $enBase[1]->path])
        ->and($enBase[0]->path)->toMatch('/^[0-9a-f-]{36}$/')
        ->and(AuditLog::query()->where('action', 'listings.photo.added')->count())->toBe(2)
        ->and(json_encode($premiere))->not->toContain($enBase[0]->path)->not->toContain('listing-photos');
});

it('accepte JPEG, PNG et WebP, réduit à 2048 px et réencode sans les octets ajoutés', function (): void {
    $this->actingAs($this->titulaire);
    foreach ([['a.jpg', 'image/jpeg'], ['a.png', 'image/png'], ['a.webp', 'image/webp']] as [$nom, $type]) {
        $photo = photoDeposee($this, $nom, 400, 300);
        $this->get($photo['url'])->assertOk()->assertHeader('Content-Type', $type);
    }

    $grande = photoDeposee($this, 'grande.jpg', 3000, 2000);
    $taille = getimagesizefromstring((string) $this->get($grande['url'])->getContent());

    expect($taille[0])->toBe(2048)->and($taille[1])->toBe(1365);
});

it('refuse un fichier dont le contenu n\'est pas une image acceptée, quel que soit son nom', function (string $nom, string $contenu): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(UploadedFile::fake()->createWithContent($nom, $contenu))->assertUnprocessable()->assertJsonValidationErrors('photo');

    expect(ListingPhoto::query()->count())->toBe(0)->and(Storage::disk('listing_photos')->allFiles())->toBe([]);
})->with([
    'php déguisé en jpg' => ['photo.jpg', '<?php system($_GET["c"]);'],
    'html déguisé en png' => ['photo.png', '<html><script>alert(1)</script></html>'],
    'svg' => ['photo.svg', '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>'],
    'texte vide' => ['photo.webp', 'GIF89a'],
]);

it('refuse un gif ou un pdf, une image trop petite, trop lourde, ou l\'absence de fichier', function (): void {
    $this->actingAs($this->titulaire);

    foreach ([UploadedFile::fake()->image('a.gif', 400, 300), UploadedFile::fake()->create('a.pdf', 10, 'application/pdf'), UploadedFile::fake()->image('petite.jpg', 100, 100), UploadedFile::fake()->image('lourde.jpg', 800, 600)->size(6000), null] as $fichier) {
        ($this->envoyer)($fichier)->assertUnprocessable();
    }
    ($this->envoyer)('pas un fichier')->assertUnprocessable();

    expect(ListingPhoto::query()->count())->toBe(0);
});

it('plafonne à douze photos par annonce et ne laisse aucun fichier orphelin', function (): void {
    $this->actingAs($this->titulaire);
    foreach (range(1, 12) as $_) {
        photoDeposee($this, 'p.jpg', 300, 300);
    }

    ($this->envoyer)(UploadedFile::fake()->image('treizieme.jpg', 300, 300))->assertUnprocessable()->assertJsonPath('code', 'photo_limit_reached');

    expect(ListingPhoto::query()->count())->toBe(12)->and(Storage::disk('listing_photos')->allFiles())->toHaveCount(12);
    ($this->envoyer)(UploadedFile::fake()->image('autre.jpg', 300, 300), M::annonce($this->org)->id)->assertCreated();
});

it('sert la photo sans compte d\'une annonce publiée : type vérifié, en-têtes de sécurité, cache public court', function (): void {
    $this->actingAs($this->titulaire);
    $photo = photoDeposee($this, 'p.jpg', 640, 480);
    auth()->forgetGuards();

    $reponse = $this->get($photo['url'])->assertOk()
        ->assertHeader('Content-Type', 'image/jpeg')
        ->assertHeader('X-Content-Type-Options', 'nosniff')
        ->assertHeader('Content-Security-Policy', "default-src 'none'; sandbox");

    expect($reponse->headers->get('Cache-Control'))->toContain('public')->toContain('max-age=300')
        ->and(getimagesizefromstring((string) $reponse->getContent())[0])->toBe(640);
});

it('répond 404 pour une annonce non publiée, une photo d\'une autre annonce, un fichier absent ou un contenu qui n\'est plus une image', function (): void {
    $this->actingAs($this->titulaire);
    $photo = photoDeposee($this);
    $autre = M::annonce($this->org);
    $base = "/api/v1/marketplace/listings/{$this->annonce->public_ref}/photos";
    auth()->forgetGuards();

    $this->get($photo['url'])->assertOk();
    $this->get("/api/v1/marketplace/listings/{$autre->public_ref}/photos/{$photo['id']}")->assertNotFound()->assertJsonPath('code', 'photo_not_found');
    $this->get("{$base}/".fake()->uuid())->assertNotFound();
    $this->get("{$base}/pas-un-uuid")->assertNotFound();
    $this->get("/api/v1/marketplace/listings/aaaaaaaaaaaa/photos/{$photo['id']}")->assertNotFound()->assertJsonPath('code', 'listing_not_found');

    $chemin = ListingPhoto::query()->findOrFail($photo['id'])->path;
    Storage::disk('listing_photos')->put($chemin, '<?php echo 1;');
    $this->get($photo['url'])->assertNotFound();
    Storage::disk('listing_photos')->delete($chemin);
    $this->get($photo['url'])->assertNotFound();

    foreach ([ListingStatus::Draft, ListingStatus::Archived] as $statut) {
        $cachee = M::annonce($this->org, [], $statut);
        $ligne = ListingPhoto::factory()->create(['listing_id' => $cachee->id, 'path' => 'x']);
        $this->get("/api/v1/marketplace/listings/{$cachee->public_ref}/photos/{$ligne->id}")->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    }
});

it('limite la lecture publique des photos par IP', function (): void {
    $this->actingAs($this->titulaire);
    $photo = photoDeposee($this);
    auth()->forgetGuards();

    foreach (range(1, 300) as $i) {
        expect($this->get($photo['url'])->status())->toBe(200, "requête {$i}");
    }

    $this->get($photo['url'])->assertTooManyRequests();
});

it('ajoute les photos triées à la fiche publique et la couverture à la carte, [] et null sans photo', function (): void {
    $sans = M::annonce($this->org);
    $this->actingAs($this->titulaire);
    $a = photoDeposee($this);
    $b = photoDeposee($this);
    $c = photoDeposee($this);
    ListingPhoto::query()->whereKey($a['id'])->update(['position' => 10]);
    ListingPhoto::query()->whereKey($c['id'])->update(['position' => 1]);
    ListingPhoto::query()->whereKey($a['id'])->update(['position' => 3]);
    auth()->forgetGuards();
    $ref = $this->annonce->public_ref;

    $fiche = $this->getJson("/api/v1/marketplace/listings/{$ref}")->assertOk();
    expect($fiche->json('data.photos'))->toBe([
        ['id' => $c['id'], 'url' => $c['url'], 'position' => 1],
        ['id' => $b['id'], 'url' => $b['url'], 'position' => 2],
        ['id' => $a['id'], 'url' => $a['url'], 'position' => 3],
    ])->and($fiche->json('data.cover_url'))->toBe($c['url']);

    $cartes = collect($this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data'))->keyBy('ref');
    expect($cartes[$ref]['cover_url'])->toBe($c['url'])->and($cartes[$ref])->not->toHaveKey('photos')
        ->and($cartes[$sans->public_ref]['cover_url'])->toBeNull();
    $this->getJson("/api/v1/marketplace/listings/{$sans->public_ref}")->assertOk()->assertJsonPath('data.photos', [])->assertJsonPath('data.cover_url', null);
});

it('expose aussi les photos dans la fiche de gestion de l\'agence', function (): void {
    $this->actingAs($this->titulaire);
    $photo = photoDeposee($this);

    $this->getJson(M::url($this->org, "/{$this->annonce->id}"))->assertOk()->assertJsonPath('data.photos', [$photo]);
});

it('retire une photo : ligne et fichier supprimés, les autres photos et annonces intactes', function (): void {
    $this->actingAs($this->titulaire);
    $a = photoDeposee($this);
    $b = photoDeposee($this);
    $chemin = ListingPhoto::query()->findOrFail($a['id'])->path;

    $this->deleteJson(M::url($this->org, "/{$this->annonce->id}/photos/{$a['id']}"))->assertNoContent();

    expect(ListingPhoto::query()->pluck('id')->all())->toBe([$b['id']])
        ->and(Storage::disk('listing_photos')->exists($chemin))->toBeFalse()
        ->and(Storage::disk('listing_photos')->allFiles())->toHaveCount(1)
        ->and(AuditLog::query()->where('action', 'listings.photo.removed')->count())->toBe(1);

    $this->deleteJson(M::url($this->org, "/{$this->annonce->id}/photos/{$a['id']}"))->assertNotFound()->assertJsonPath('code', 'photo_not_found');
    auth()->forgetGuards();
    $this->get($a['url'])->assertNotFound();
    $this->get($b['url'])->assertOk();
    C::changerDeCompte($this, $this->titulaire);
    expect(photoDeposee($this)['position'])->toBe(3);
});

it('exige un jeton, un rôle owner, admin ou manager et la bonne organisation', function (): void {
    $this->actingAs($this->titulaire);
    $photo = photoDeposee($this);
    $post = fn () => ($this->envoyer)(UploadedFile::fake()->image('p.jpg', 400, 300));
    $delete = fn () => $this->deleteJson(M::url($this->org, "/{$this->annonce->id}/photos/{$photo['id']}"));

    auth()->forgetGuards();
    $post()->assertUnauthorized();
    $delete()->assertUnauthorized();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $post()->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $delete()->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $post()->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $delete()->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    expect(ListingPhoto::query()->count())->toBe(1);
    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $post()->assertCreated();
    $delete()->assertNoContent();
});

it('cloisonne par organisation : l\'annonce ou la photo d\'une autre organisation est introuvable', function (): void {
    $autreOrg = C::organisation();
    $etrangere = M::annonce($autreOrg);
    $photoEtrangere = ListingPhoto::factory()->create(['listing_id' => $etrangere->id, 'path' => 'x']);
    $this->actingAs($this->titulaire);
    $mienne = photoDeposee($this);

    ($this->envoyer)(UploadedFile::fake()->image('p.jpg', 400, 300), $etrangere->id)->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    ($this->envoyer)(UploadedFile::fake()->image('p.jpg', 400, 300), (string) fake()->uuid())->assertNotFound();
    $this->deleteJson(M::url($this->org, "/{$etrangere->id}/photos/{$photoEtrangere->id}"))->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    $this->deleteJson(M::url($this->org, "/{$this->annonce->id}/photos/{$photoEtrangere->id}"))->assertNotFound()->assertJsonPath('code', 'photo_not_found');
    $this->deleteJson(M::url($this->org, "/{$etrangere->id}/photos/{$mienne['id']}"))->assertNotFound();

    expect(ListingPhoto::query()->count())->toBe(2)
        ->and(ListingPhoto::query()->where('listing_id', $etrangere->id)->count())->toBe(1);
});

it('fixe la forme exacte de la carte et de la fiche publiques', function (): void {
    $carte = ['ref', 'kind', 'category', 'title', 'city', 'neighbourhood', 'price', 'price_unit', 'capacity', 'rooms', 'area_m2', 'amenities', 'min_nights', 'location', 'host', 'published_at', 'favorites_count', 'favorited_at', 'cover_url'];

    $liste = $this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data.0');
    $fiche = $this->getJson("/api/v1/marketplace/listings/{$this->annonce->public_ref}")->assertOk()->json('data');

    expect(array_keys($liste))->toBe($carte)
        ->and(array_keys($fiche))->toBe([...$carte, 'description', 'deposit', 'cancellation_policy', 'photos']);
});

it('refuse le treizième dépôt avant tout décodage, même quand les emplacements de traitement sont pris', function (): void {
    $this->actingAs($this->titulaire);
    foreach (range(1, 12) as $position) {
        ListingPhoto::factory()->create(['listing_id' => $this->annonce->id, 'path' => "x{$position}", 'position' => $position]);
    }
    $verrous = occuperEmplacements();

    ($this->envoyer)(UploadedFile::fake()->image('p.jpg', 400, 300))->assertUnprocessable()->assertJsonPath('code', 'photo_limit_reached');

    foreach ($verrous as $verrou) {
        $verrou->release();
    }
});

it('répond 503 proprement quand tous les emplacements de traitement d\'image sont pris, puis reprend', function (): void {
    $this->actingAs($this->titulaire);
    $verrous = occuperEmplacements();

    $reponse = ($this->envoyer)(UploadedFile::fake()->image('p.jpg', 400, 300))->assertStatus(503)->assertJsonPath('code', 'photo_processing_busy');
    expect($reponse->headers->get('Retry-After'))->toBe('5')
        ->and(ListingPhoto::query()->count())->toBe(0)->and(Storage::disk('listing_photos')->allFiles())->toBe([]);

    $verrous[0]->release();
    ($this->envoyer)(UploadedFile::fake()->image('p.jpg', 400, 300))->assertCreated();
    $verrous[1]->release();

    foreach (range(1, ListingPhotoRules::PROCESSING_SLOTS) as $emplacement) {
        expect(Cache::lock(ListingPhotoRules::processingLock($emplacement), 5)->get())->toBeTrue();
    }
});

it('libère l\'emplacement même quand le traitement échoue', function (): void {
    $this->actingAs($this->titulaire);

    foreach (range(1, ListingPhotoRules::PROCESSING_SLOTS + 1) as $_) {
        ($this->envoyer)(UploadedFile::fake()->image('enorme.jpg', 5000, 4000))->assertUnprocessable()->assertJsonPath('code', 'photo_invalid');
    }

    expect(ListingPhoto::query()->count())->toBe(0);
});

it('refuse au-delà de 16 millions de pixels et ne garde aucun fichier', function (): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(UploadedFile::fake()->image('enorme.jpg', 5000, 4000))->assertUnprocessable()->assertJsonPath('code', 'photo_invalid');
    ($this->envoyer)(UploadedFile::fake()->image('limite.jpg', 4000, 4000))->assertCreated();

    expect(ListingPhoto::query()->count())->toBe(1)->and(Storage::disk('listing_photos')->allFiles())->toHaveCount(1);
});

it('redresse selon l\'EXIF après réduction : une photo portrait de 3000 x 2000 devient 1365 x 2048', function (): void {
    $this->actingAs($this->titulaire);
    ob_start();
    imagejpeg(imagecreatetruecolor(3000, 2000));
    $jpeg = (string) ob_get_clean();
    $exif = "Exif\0\0MM\0*\0\0\0\x08\0\x01\x01\x12\0\x03\0\0\0\x01\0\x06\0\0\0\0\0\0";
    $avecExif = substr($jpeg, 0, 2)."\xFF\xE1".pack('n', strlen($exif) + 2).$exif.substr($jpeg, 2);

    $photo = ($this->envoyer)(UploadedFile::fake()->createWithContent('portrait.jpg', $avecExif))->assertCreated()->json('data');

    $taille = getimagesizefromstring((string) $this->get($photo['url'])->getContent());
    expect($taille[0])->toBe(1365)->and($taille[1])->toBe(2048);
});

function occuperEmplacements(): array
{
    $verrous = [];

    foreach (range(1, ListingPhotoRules::PROCESSING_SLOTS) as $emplacement) {
        $verrou = Cache::lock(ListingPhotoRules::processingLock($emplacement), 60);
        expect($verrou->get())->toBeTrue();
        $verrous[] = $verrou;
    }

    return $verrous;
}
