<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Support\VideoRules;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Listings\VideoContext as V;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Storage::fake('listing_videos');
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->annonce = M::annonce($this->org);
    $this->url = fn (?string $annonceId = null, ?object $org = null): string => M::url($org ?? $this->org, '/'.($annonceId ?? $this->annonce->id).'/videos');
    $this->envoyer = fn (array $corps, ?string $annonceId = null, ?object $org = null) => $this->post(($this->url)($annonceId, $org), $corps, ['Accept' => 'application/json']);
});

it('dépose une vidéo : fichier privé sous un nom UUID sans extension, durée lue dans l\'en-tête, légende nettoyée', function (): void {
    $this->actingAs($this->titulaire);

    $reponse = ($this->envoyer)(['video' => V::envoi(V::mp4(37, 'isom', 4096)), 'caption' => '  Visite de la villa.  ', 'duration_seconds' => 5])->assertCreated();

    $video = ListingVideo::query()->firstOrFail();
    $fichiers = Storage::disk('listing_videos')->allFiles();

    expect($reponse->json())->toBe(['data' => [
        'id' => $video->id,
        'ref' => $video->public_ref,
        'listing_id' => $this->annonce->id,
        'caption' => 'Visite de la villa.',
        'duration_seconds' => 37,
        'size_bytes' => strlen(V::mp4(37, 'isom', 4096)),
        'status' => 'published',
        'poster_url' => null,
        'video_url' => url("/api/v1/marketplace/videos/{$video->public_ref}/stream"),
        'likes' => 0,
        'comments' => 0,
        'saves' => 0,
        'shares' => 0,
        'created_at' => $video->created_at->toIso8601String(),
    ]])
        ->and($fichiers)->toBe([$video->path])
        ->and($video->path)->toMatch('/^[0-9a-f-]{36}$/')
        ->and($video->mime_type)->toBe('video/mp4')->and($video->uploaded_by)->toBe($this->titulaire->id)
        ->and($video->organization_id)->toBe($this->org->id)->and($video->status)->toBe(VideoStatus::Published)
        ->and(Storage::disk('listing_videos')->get($video->path))->toBe(V::mp4(37, 'isom', 4096))
        ->and(AuditLog::query()->where('action', 'listings.video.added')->count())->toBe(1)
        ->and(json_encode($reponse->json()))->not->toContain($video->path);
});

it('ne conserve aucune position GPS ni métadonnée d\'appareil dans le MP4 stocké', function (): void {
    $this->actingAs($this->titulaire);
    $mvhd = V::box('mvhd', pack('N', 0).pack('N', 0).pack('N', 0).pack('N', 1000).pack('N', 20000).str_repeat("\0", 80));
    $source = V::box('ftyp', 'isom'.pack('N', 0).'isom').V::box('moov', $mvhd.V::box('udta', V::box("\xA9xyz", '+48.8584+002.2945/'))).V::box('mdat', str_repeat("\x01", 256));

    ($this->envoyer)(['video' => V::envoi($source)])->assertCreated();

    $stocke = Storage::disk('listing_videos')->get(ListingVideo::query()->firstOrFail()->path);

    expect(strlen((string) $stocke))->toBe(strlen($source))->and($stocke)->not->toContain('udta')->not->toContain('+48.8584+002.2945')->and(substr((string) $stocke, -256))->toBe(str_repeat("\x01", 256));
});

it('refuse une vidéo dont les métadonnées ne peuvent pas être effacées, sans rien stocker', function (): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(['video' => V::envoi(V::mp4(12).pack('N', 999).'udta+48.8584+002.2945/')])->assertUnprocessable()->assertJsonPath('code', 'video_metadata_unremovable');

    expect(ListingVideo::query()->count())->toBe(0)->and(Storage::disk('listing_videos')->allFiles())->toBe([]);
});

it('accepte MP4, QuickTime et WebM ; le WebM sans durée lisible prend la durée déclarée', function (): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(['video' => V::envoi(V::mp4(10, 'isom'), 'a.bin')])->assertCreated()->assertJsonPath('data.duration_seconds', 10);
    ($this->envoyer)(['video' => V::envoi(V::mp4(11, 'qt  '), 'a.mov')])->assertCreated()->assertJsonPath('data.duration_seconds', 11);
    ($this->envoyer)(['video' => V::envoi(V::webm(8.2), 'a.webm')])->assertCreated()->assertJsonPath('data.duration_seconds', 9);

    expect(ListingVideo::query()->orderBy('id')->pluck('mime_type')->all())->toBe(['video/mp4', 'video/quicktime', 'video/webm']);

    ($this->envoyer)(['video' => V::envoi(V::webm(null), 'b.webm')], M::annonce($this->org)->id)->assertUnprocessable()->assertJsonPath('code', 'video_invalid');
    ($this->envoyer)(['video' => V::envoi(V::webm(null), 'b.webm'), 'duration_seconds' => 45], M::annonce($this->org)->id)->assertCreated()->assertJsonPath('data.duration_seconds', 45);
});

it('refuse un fichier qui n\'est pas une vidéo acceptée, quel que soit son nom, sans rien écrire', function (string $nom, string $contenu): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(['video' => V::envoi($contenu, $nom)])->assertUnprocessable()->assertJsonValidationErrors('video');

    expect(ListingVideo::query()->count())->toBe(0)->and(Storage::disk('listing_videos')->allFiles())->toBe([]);
})->with([
    'php déguisé en mp4' => ['visite.mp4', '<?php system($_GET["c"]);'],
    'html déguisé en webm' => ['visite.webm', '<html><script>alert(1)</script></html>'],
    'svg' => ['visite.svg', '<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>'],
    'texte vide' => ['visite.mov', 'ftyp'],
    'image' => ['visite.mp4', "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01"],
]);

it('refuse un MP4 sans durée lisible, une vidéo trop longue, trop lourde ou l\'absence de fichier', function (): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(['video' => V::envoi(V::mp4SansDuree())])->assertUnprocessable()->assertJsonPath('code', 'video_invalid');
    ($this->envoyer)(['video' => V::envoi(V::mp4(121))])->assertUnprocessable()->assertJsonPath('code', 'video_too_long');
    ($this->envoyer)(['video' => V::envoi(V::webm(null), 'a.webm'), 'duration_seconds' => 121])->assertUnprocessable()->assertJsonValidationErrors('duration_seconds');
    ($this->envoyer)(['video' => UploadedFile::fake()->create('lourde.mp4', 51 * 1024, 'video/mp4')])->assertUnprocessable()->assertJsonValidationErrors('video');
    ($this->envoyer)([])->assertUnprocessable()->assertJsonValidationErrors('video');
    ($this->envoyer)(['video' => 'pas un fichier'])->assertUnprocessable()->assertJsonValidationErrors('video');
    ($this->envoyer)(['video' => V::envoi(V::mp4(5)), 'duration_seconds' => 'beaucoup'])->assertUnprocessable()->assertJsonValidationErrors('duration_seconds');

    expect(ListingVideo::query()->count())->toBe(0)->and(Storage::disk('listing_videos')->allFiles())->toBe([]);
    ($this->envoyer)(['video' => V::envoi(V::mp4(120))])->assertCreated();
});

it('valide la légende en texte brut de 500 caractères au plus', function (string $legende): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(['video' => V::envoi(V::mp4()), 'caption' => $legende])->assertUnprocessable()->assertJsonValidationErrors('caption');

    expect(ListingVideo::query()->count())->toBe(0);
})->with([
    'balises' => ['Voir <script>alert(1)</script>'],
    'trop longue' => [str_repeat('é', 501)],
    'caractère de contrôle' => ["texte\x00caché"],
]);

it('dépose une affiche réencodée sans EXIF, servie par la route publique', function (): void {
    $this->actingAs($this->titulaire);

    $reponse = ($this->envoyer)(['video' => V::envoi(V::mp4()), 'poster' => UploadedFile::fake()->image('affiche.jpg', 3000, 2000)])->assertCreated();
    $video = ListingVideo::query()->firstOrFail();

    expect($reponse->json('data.poster_url'))->toBe(url("/api/v1/marketplace/videos/{$video->public_ref}/poster"))
        ->and($video->poster_path)->toMatch('/^[0-9a-f-]{36}$/')
        ->and(Storage::disk('listing_videos')->allFiles())->toHaveCount(2);

    $taille = getimagesizefromstring(Storage::disk('listing_videos')->get((string) $video->poster_path));
    expect($taille[0])->toBe(2048);
});

it('refuse une affiche invalide sans laisser de fichier', function (): void {
    $this->actingAs($this->titulaire);

    foreach ([UploadedFile::fake()->createWithContent('a.jpg', '<?php echo 1;'), UploadedFile::fake()->image('petite.jpg', 100, 100), UploadedFile::fake()->image('a.gif', 400, 300)] as $affiche) {
        ($this->envoyer)(['video' => V::envoi(V::mp4()), 'poster' => $affiche])->assertUnprocessable()->assertJsonValidationErrors('poster');
    }

    expect(ListingVideo::query()->count())->toBe(0)->and(Storage::disk('listing_videos')->allFiles())->toBe([]);
});

it('plafonne à trois vidéos publiées par annonce ; une vidéo retirée libère une place', function (): void {
    $this->actingAs($this->titulaire);
    foreach (range(1, 3) as $_) {
        ($this->envoyer)(['video' => V::envoi(V::mp4())])->assertCreated();
    }

    ($this->envoyer)(['video' => V::envoi(V::mp4())])->assertUnprocessable()->assertJsonPath('code', 'video_limit_reached');

    expect(ListingVideo::query()->count())->toBe(3)->and(Storage::disk('listing_videos')->allFiles())->toHaveCount(3);
    ($this->envoyer)(['video' => V::envoi(V::mp4())], M::annonce($this->org)->id)->assertCreated();

    $this->deleteJson(C::url($this->org, '/videos/'.ListingVideo::query()->where('listing_id', $this->annonce->id)->firstOrFail()->id))->assertNoContent();
    ($this->envoyer)(['video' => V::envoi(V::mp4())])->assertCreated();
});

it('accepte une annonce en brouillon, refuse une annonce archivée', function (): void {
    $this->actingAs($this->titulaire);

    ($this->envoyer)(['video' => V::envoi(V::mp4())], M::annonce($this->org, [], ListingStatus::Draft)->id)->assertCreated();
    ($this->envoyer)(['video' => V::envoi(V::mp4())], M::annonce($this->org, [], ListingStatus::Archived)->id)->assertConflict()->assertJsonPath('code', 'listing_archived');
});

it('exige une session, un rôle de gestion et une annonce de son organisation', function (): void {
    $corps = ['video' => V::envoi(V::mp4())];
    ($this->envoyer)($corps)->assertUnauthorized();

    $autre = C::organisation();
    $annonceAutre = M::annonce($autre);
    $this->actingAs($this->titulaire);
    ($this->envoyer)($corps, $annonceAutre->id)->assertNotFound()->assertJsonPath('code', 'listing_not_found');
    ($this->envoyer)($corps, 'pas-un-uuid')->assertNotFound();
    $this->getJson(($this->url)($annonceAutre->id))->assertNotFound();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    ($this->envoyer)($corps)->assertForbidden();
    $this->getJson(($this->url)())->assertForbidden();

    C::changerDeCompte($this, User::factory()->create());
    ($this->envoyer)($corps)->assertNotFound();

    C::changerDeCompte($this, C::titulaire($autre));
    ($this->envoyer)($corps)->assertNotFound();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    ($this->envoyer)($corps)->assertCreated();
    expect(ListingVideo::query()->count())->toBe(1);
});

it('ignore organisation, statut, référence et dépositaire envoyés par le client', function (): void {
    $this->actingAs($this->titulaire);
    $autre = C::organisation();

    ($this->envoyer)(['video' => V::envoi(V::mp4()), 'organization_id' => $autre->id, 'status' => 'removed', 'public_ref' => 'aaaaaaaaaaaa', 'uploaded_by' => (string) fake()->uuid(), 'id' => (string) fake()->uuid()])->assertCreated();

    $video = ListingVideo::query()->firstOrFail();
    expect($video->organization_id)->toBe($this->org->id)->and($video->status)->toBe(VideoStatus::Published)
        ->and($video->public_ref)->not->toBe('aaaaaaaaaaaa')->and($video->uploaded_by)->toBe($this->titulaire->id);
});

it('liste les vidéos publiées de l\'annonce avec leurs compteurs, sans celles d\'une autre annonce ni les retirées', function (): void {
    $a = V::deposee($this->org, $this->annonce, ['caption' => 'A']);
    $retiree = V::deposee($this->org, $this->annonce, ['status' => VideoStatus::Removed]);
    V::deposee($this->org, M::annonce($this->org));
    $this->actingAs($this->titulaire);

    $liste = $this->getJson(($this->url)())->assertOk();

    expect(array_column($liste->json('data'), 'id'))->toBe([$a->id])->and($liste->json('data.0.likes'))->toBe(0)
        ->and(array_column($liste->json('data'), 'id'))->not->toContain($retiree->id);
    $this->getJson(($this->url)(M::annonce($this->org, [], ListingStatus::Draft)->id))->assertOk()->assertExactJson(['data' => []]);
});

it('retire une vidéo : ligne conservée en « removed », fichiers effacés, audit, autres vidéos intactes', function (): void {
    $a = V::deposee($this->org, $this->annonce);
    $b = V::deposee($this->org, $this->annonce, ['poster_path' => 'affiche-b']);
    Storage::disk('listing_videos')->put('affiche-b', 'x');
    $this->actingAs($this->titulaire);

    $this->deleteJson(C::url($this->org, "/videos/{$b->id}"))->assertNoContent();

    expect(ListingVideo::query()->findOrFail($b->id)->status)->toBe(VideoStatus::Removed)
        ->and(ListingVideo::query()->findOrFail($b->id)->removed_at)->not->toBeNull()
        ->and(Storage::disk('listing_videos')->allFiles())->toBe([$a->path])
        ->and(ListingVideo::query()->findOrFail($a->id)->status)->toBe(VideoStatus::Published)
        ->and(AuditLog::query()->where('action', 'listings.video.removed')->count())->toBe(1);

    $this->deleteJson(C::url($this->org, "/videos/{$b->id}"))->assertNotFound()->assertJsonPath('code', 'video_not_found');
    $this->deleteJson(C::url($this->org, '/videos/pas-un-uuid'))->assertNotFound();
});

it('refuse de retirer la vidéo d\'une autre organisation ou sans droit', function (): void {
    $video = V::deposee($this->org, $this->annonce);
    $autre = C::organisation();

    $this->deleteJson(C::url($this->org, "/videos/{$video->id}"))->assertUnauthorized();

    $this->actingAs(C::titulaire($autre));
    $this->deleteJson(C::url($autre, "/videos/{$video->id}"))->assertNotFound();
    $this->deleteJson(C::url($this->org, "/videos/{$video->id}"))->assertNotFound();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->deleteJson(C::url($this->org, "/videos/{$video->id}"))->assertForbidden();

    expect(C::dans($this->org, fn () => ListingVideo::query()->findOrFail($video->id)->status))->toBe(VideoStatus::Published)->and(Storage::disk('listing_videos')->exists($video->path))->toBeTrue();
});

it('limite les dépôts à vingt par heure et par compte', function (): void {
    $this->actingAs($this->titulaire);

    foreach (range(1, 20) as $i) {
        expect(($this->envoyer)(['video' => V::envoi(V::mp4(5, 'isom', 64))], M::annonce($this->org)->id)->status())->toBe(201, "dépôt {$i}");
    }

    ($this->envoyer)(['video' => V::envoi(V::mp4())])->assertTooManyRequests();
});

it('laisse le disque vidéo hors de la racine web, en privé', function (): void {
    expect(config('filesystems.disks.'.VideoRules::DISK.'.root'))->toBe(storage_path('app/listing-videos'))
        ->and(config('filesystems.disks.'.VideoRules::DISK.'.visibility'))->toBe('private')
        ->and(config('filesystems.disks.'.VideoRules::DISK.'.serve'))->toBeFalse()
        ->and(config('filesystems.disks.'.VideoRules::DISK.'.permissions.file.private'))->toBe(0600);
});
