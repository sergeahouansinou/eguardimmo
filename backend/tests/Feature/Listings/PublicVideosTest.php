<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingCategory;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\PriceUnit;
use App\Modules\Listings\Enums\VideoStatus;
use App\Modules\Listings\Models\VideoComment;
use App\Modules\Listings\Models\VideoLike;
use App\Modules\Listings\Models\VideoSave;
use App\Modules\Listings\Models\VideoShare;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Listings\VideoContext as V;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Storage::fake('listing_videos');
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org, [
        'kind' => ListingKind::LongTerm,
        'category' => ListingCategory::House,
        'price_unit' => PriceUnit::Month,
        'price_minor' => 145000,
        'area_m2' => 140,
        'rooms' => 4,
        'title' => 'Villa avec jardin et garage',
    ]);
    $this->contenu = V::mp4(30, 'isom', 10_000);
    $this->video = V::deposee($this->org, $this->annonce, ['caption' => 'Belle villa de 140 m².'], $this->contenu);
    $this->moi = M::voyageur();
});

it('liste le flux public avec la forme exacte, les tags dérivés de l\'annonce et des indicateurs à faux sans compte', function (): void {
    $reponse = $this->getJson('/api/v1/marketplace/videos')->assertOk();

    expect($reponse->json())->toBe([
        'data' => [[
            'ref' => $this->video->public_ref,
            'agency' => ['ref' => $reponse->json('data.0.agency.ref'), 'name' => 'Agence du Port'],
            'listing' => [
                'ref' => $this->annonce->public_ref,
                'title' => 'Villa avec jardin et garage',
                'city' => 'Lyon',
                'price' => ['amount' => 145000, 'currency' => 'EUR'],
                'price_unit' => 'month',
                'kind' => 'long_term',
            ],
            'caption' => 'Belle villa de 140 m².',
            'tags' => ['#longuedurée', '#maison', '#140m2', '#4ch'],
            'poster_url' => null,
            'video_url' => url("/api/v1/marketplace/videos/{$this->video->public_ref}/stream"),
            'duration_seconds' => 30,
            'likes' => 0,
            'comments' => 0,
            'saves' => 0,
            'shares' => 0,
            'liked' => false,
            'saved' => false,
            'mine' => false,
        ]],
        'meta' => ['has_more' => false, 'next_cursor' => null],
    ]);
    expect(json_encode($reponse->json()))->not->toContain($this->video->path)->not->toContain($this->org->id)->not->toContain($this->video->id);
});

it('dérive les tags du séjour court et du studio', function (): void {
    $studio = M::annonce($this->org, ['kind' => ListingKind::ShortStay, 'category' => ListingCategory::Studio, 'area_m2' => 22, 'rooms' => 1]);
    $video = V::deposee($this->org, $studio);

    $this->getJson("/api/v1/marketplace/videos/{$video->public_ref}")->assertOk()->assertJsonPath('data.tags', ['#courtedurée', '#studio', '#22m2']);
});

it('rend un flux vide : liste vide, curseur nul', function (): void {
    $this->video->forceFill(['status' => VideoStatus::Removed])->save();

    $this->getJson('/api/v1/marketplace/videos')->assertOk()->assertExactJson(['data' => [], 'meta' => ['has_more' => false, 'next_cursor' => null]]);
});

it('pagine par curseur, du plus récent au plus ancien, sans répétition', function (): void {
    $refs = [$this->video->public_ref];
    foreach (range(1, 6) as $_) {
        $refs[] = V::deposee($this->org, M::annonce($this->org))->public_ref;
    }

    $premiere = $this->getJson('/api/v1/marketplace/videos?per_page=3')->assertOk();
    $seconde = $this->getJson('/api/v1/marketplace/videos?per_page=3&after='.urlencode((string) $premiere->json('meta.next_cursor')))->assertOk();
    $derniere = $this->getJson('/api/v1/marketplace/videos?per_page=3&after='.urlencode((string) $seconde->json('meta.next_cursor')))->assertOk();

    $obtenues = [...array_column($premiere->json('data'), 'ref'), ...array_column($seconde->json('data'), 'ref'), ...array_column($derniere->json('data'), 'ref')];
    expect($premiere->json('meta.has_more'))->toBeTrue()->and($seconde->json('meta.has_more'))->toBeTrue()
        ->and($derniere->json('meta.has_more'))->toBeFalse()->and($derniere->json('meta.next_cursor'))->toBeNull()
        ->and($obtenues)->toBe(array_reverse($refs));
    $this->getJson('/api/v1/marketplace/videos')->assertOk()->assertJsonCount(5, 'data');
});

it('valide per_page (10 au plus) et le curseur', function (string $requete): void {
    $this->getJson("/api/v1/marketplace/videos?{$requete}")->assertUnprocessable();
})->with([
    'per_page 11' => ['per_page=11'],
    'per_page 0' => ['per_page=0'],
    'per_page texte' => ['per_page=abc'],
    'curseur invalide' => ['after=n-importe-quoi'],
    'curseur en tableau' => ['after[]=x'],
]);

it('ne montre que les vidéos publiées d\'annonces publiées', function (): void {
    foreach ([ListingStatus::Draft, ListingStatus::Archived] as $statut) {
        $cachee = V::deposee($this->org, M::annonce($this->org, [], $statut));
        $this->getJson("/api/v1/marketplace/videos/{$cachee->public_ref}")->assertNotFound()->assertJsonPath('code', 'video_not_found');
        $this->getJson("/api/v1/marketplace/videos/{$cachee->public_ref}/stream")->assertNotFound();
    }
    $retiree = V::deposee($this->org, $this->annonce, ['status' => VideoStatus::Removed]);

    $this->getJson("/api/v1/marketplace/videos/{$retiree->public_ref}")->assertNotFound();
    $this->getJson('/api/v1/marketplace/videos')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.ref', $this->video->public_ref);
    foreach (['aaaaaaaaaaaa', 'pas-une-ref', $this->video->id] as $ref) {
        $this->getJson("/api/v1/marketplace/videos/{$ref}")->assertNotFound();
    }
});

it('renseigne liked, saved, mine et les compteurs pour un compte connecté', function (): void {
    $autre = M::voyageur();
    foreach ([$this->moi, $autre] as $compte) {
        VideoLike::query()->create(['video_id' => $this->video->id, 'user_id' => $compte->id]);
    }
    VideoSave::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id]);
    VideoShare::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id]);
    $commentaire = VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Bonjour']);
    VideoComment::query()->create(['video_id' => $this->video->id, 'user_id' => $autre->id, 'body' => 'Supprimé', 'deleted_at' => now()]);

    $this->actingAs($this->moi);
    $liste = $this->getJson('/api/v1/marketplace/videos')->assertOk()->json('data.0');
    $fiche = $this->getJson("/api/v1/marketplace/videos/{$this->video->public_ref}")->assertOk()->json('data');

    expect($liste)->toMatchArray(['likes' => 2, 'comments' => 1, 'saves' => 1, 'shares' => 1, 'liked' => true, 'saved' => true, 'mine' => false])
        ->and($fiche)->toBe($liste);

    C::changerDeCompte($this, $autre);
    $this->getJson('/api/v1/marketplace/videos')->assertJsonPath('data.0.liked', true)->assertJsonPath('data.0.saved', false);
    expect($commentaire->id)->not->toBeNull();
});

it('marque « mine » pour un membre gestionnaire de l\'agence propriétaire, pas pour un comptable ni un autre compte', function (): void {
    $this->actingAs(C::titulaire($this->org));
    $this->getJson('/api/v1/marketplace/videos')->assertJsonPath('data.0.mine', true);

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $this->getJson('/api/v1/marketplace/videos')->assertJsonPath('data.0.mine', true);

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson('/api/v1/marketplace/videos')->assertJsonPath('data.0.mine', false);

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->getJson('/api/v1/marketplace/videos')->assertJsonPath('data.0.mine', false);
});

it('traite un jeton invalide comme un visiteur', function (): void {
    $this->withToken('1|jeton-invalide')->getJson('/api/v1/marketplace/videos')->assertOk()->assertJsonPath('data.0.liked', false);
});

it('lit un jeton Sanctum valide sans session', function (): void {
    VideoLike::query()->create(['video_id' => $this->video->id, 'user_id' => $this->moi->id]);
    $jeton = $this->moi->createToken('mobile')->plainTextToken;
    app('auth')->forgetGuards();

    $this->withToken($jeton)->getJson('/api/v1/marketplace/videos')->assertOk()->assertJsonPath('data.0.liked', true);
});

it('sert la vidéo entière avec les en-têtes de sécurité et le type relu sur le contenu', function (): void {
    $reponse = $this->get("/api/v1/marketplace/videos/{$this->video->public_ref}/stream")->assertOk()
        ->assertHeader('Content-Type', 'video/mp4')
        ->assertHeader('Accept-Ranges', 'bytes')
        ->assertHeader('Content-Length', (string) strlen($this->contenu))
        ->assertHeader('X-Content-Type-Options', 'nosniff')
        ->assertHeader('Content-Security-Policy', "default-src 'none'; sandbox")
        ->assertHeader('Content-Disposition', 'inline');

    expect($reponse->headers->get('Cache-Control'))->toContain('public')->toContain('max-age=300')
        ->and($reponse->streamedContent())->toBe($this->contenu);
});

it('sert une plage en 206 avec Content-Range, y compris ouverte et en suffixe', function (): void {
    $taille = strlen($this->contenu);
    $url = "/api/v1/marketplace/videos/{$this->video->public_ref}/stream";

    $debut = $this->get($url, ['Range' => 'bytes=0-1'])->assertStatus(206)->assertHeader('Content-Range', "bytes 0-1/{$taille}")->assertHeader('Content-Length', '2');
    $milieu = $this->get($url, ['Range' => 'bytes=100-199'])->assertStatus(206)->assertHeader('Content-Range', "bytes 100-199/{$taille}");
    $ouverte = $this->get($url, ['Range' => 'bytes=9000-'])->assertStatus(206)->assertHeader('Content-Range', 'bytes 9000-'.($taille - 1)."/{$taille}");
    $suffixe = $this->get($url, ['Range' => 'bytes=-50'])->assertStatus(206)->assertHeader('Content-Range', 'bytes '.($taille - 50).'-'.($taille - 1)."/{$taille}");
    $depasse = $this->get($url, ['Range' => 'bytes=0-999999999'])->assertStatus(206)->assertHeader('Content-Range', 'bytes 0-'.($taille - 1)."/{$taille}");

    expect($debut->streamedContent())->toBe(substr($this->contenu, 0, 2))
        ->and($milieu->streamedContent())->toBe(substr($this->contenu, 100, 100))
        ->and($ouverte->streamedContent())->toBe(substr($this->contenu, 9000))
        ->and($suffixe->streamedContent())->toBe(substr($this->contenu, -50))
        ->and($depasse->streamedContent())->toBe($this->contenu);
});

it('borne une plage ouverte à 4 Mo', function (): void {
    $grand = V::mp4(30, 'isom', 5 * 1024 * 1024);
    $video = V::deposee($this->org, $this->annonce, [], $grand);

    $reponse = $this->get("/api/v1/marketplace/videos/{$video->public_ref}/stream", ['Range' => 'bytes=0-'])->assertStatus(206);

    expect($reponse->headers->get('Content-Range'))->toBe('bytes 0-4194303/'.strlen($grand))
        ->and(strlen($reponse->streamedContent()))->toBe(4 * 1024 * 1024);
});

it('répond 416 pour une plage hors du fichier, multiple ou mal formée', function (string $entete): void {
    $reponse = $this->get("/api/v1/marketplace/videos/{$this->video->public_ref}/stream", ['Range' => $entete, 'Accept' => 'application/json'])->assertStatus(416);

    expect($reponse->headers->get('Content-Range'))->toBe('bytes */'.strlen($this->contenu))->and($reponse->json('code'))->toBe('video_range_not_satisfiable');
})->with([
    'début au-delà' => ['bytes=999999-'],
    'début égal à la taille' => ['bytes=10000000-10000010'],
    'fin avant début' => ['bytes=50-10'],
    'suffixe nul' => ['bytes=-0'],
    'plusieurs plages' => ['bytes=0-1,5-9'],
    'unité inconnue' => ['items=0-1'],
    'texte' => ['bytes=abc-def'],
    'vide de bornes' => ['bytes=-'],
]);

it('répond 404 quand le fichier a disparu ou n\'est plus une vidéo', function (): void {
    $url = "/api/v1/marketplace/videos/{$this->video->public_ref}/stream";
    $this->get($url)->assertOk();

    Storage::disk('listing_videos')->put($this->video->path, '<?php echo 1;');
    $this->get($url)->assertNotFound();
    Storage::disk('listing_videos')->put($this->video->path, '');
    $this->get($url)->assertNotFound();
    Storage::disk('listing_videos')->delete($this->video->path);
    $this->get($url)->assertNotFound()->assertJsonPath('code', 'video_not_found');
});

it('répond à HEAD sans corps', function (): void {
    $this->call('HEAD', "/api/v1/marketplace/videos/{$this->video->public_ref}/stream")->assertOk();
});

it('sert l\'affiche : image relue sur le contenu, 404 sans affiche ou si le contenu n\'est plus une image', function (): void {
    $url = "/api/v1/marketplace/videos/{$this->video->public_ref}/poster";
    $this->get($url)->assertNotFound();

    $affiche = UploadedFile::fake()->image('a.png', 320, 240);
    Storage::disk('listing_videos')->put('affiche', (string) file_get_contents($affiche->getRealPath()));
    $this->video->forceFill(['poster_path' => 'affiche'])->save();

    $this->get($url)->assertOk()->assertHeader('Content-Type', 'image/png')->assertHeader('X-Content-Type-Options', 'nosniff')->assertHeader('Content-Security-Policy', "default-src 'none'; sandbox");
    $this->getJson("/api/v1/marketplace/videos/{$this->video->public_ref}")->assertJsonPath('data.poster_url', url($url));

    Storage::disk('listing_videos')->put('affiche', '<svg onload="alert(1)"/>');
    $this->get($url)->assertNotFound();
});

it('limite la lecture du flux à 120 requêtes par minute et par IP', function (): void {
    foreach (range(1, 120) as $i) {
        expect($this->getJson('/api/v1/marketplace/videos')->status())->toBe(200, "requête {$i}");
    }

    $this->getJson('/api/v1/marketplace/videos')->assertTooManyRequests();
});
