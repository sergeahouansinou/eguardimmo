<?php

declare(strict_types=1);

use App\Modules\Listings\Support\VideoRules;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Listings\VideoContext as V;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    Storage::fake(VideoRules::DISK);
    $this->org = C::organisation();
    $this->annonce = M::annonce($this->org);
});

function videoAvecPosition(): string
{
    return V::mp4(30).V::box('free', '+48.8584+002.2945/');
}

it('renettoie les vidéos déjà stockées, et un second passage ne change rien', function (): void {
    $sale = V::deposee($this->org, $this->annonce, contenu: videoAvecPosition());
    $propre = V::deposee($this->org, $this->annonce);
    $disque = Storage::disk(VideoRules::DISK);
    $taille = strlen(videoAvecPosition());

    $this->artisan('listings:scrub-videos')->expectsOutputToContain('1 vidéo(s) nettoyée(s)')->assertSuccessful();
    $apres = (string) $disque->get($sale->path);

    expect($apres)->not->toContain('+48.8584+002.2945')
        ->and(strlen($apres))->toBe($taille)
        ->and($disque->allFiles())->toHaveCount(2)
        ->and($disque->exists($propre->path))->toBeTrue();

    $this->artisan('listings:scrub-videos')->expectsOutputToContain('0 vidéo(s) nettoyée(s)')->assertSuccessful();

    expect((string) $disque->get($sale->path))->toBe($apres);
});

it('signale une vidéo impossible à nettoyer, traite les autres et sort en échec', function (): void {
    $illisible = V::mp4(30).pack('N', 999).'udta';
    $cassee = V::deposee($this->org, $this->annonce, contenu: $illisible);
    $sale = V::deposee($this->org, $this->annonce, contenu: videoAvecPosition());

    $this->artisan('listings:scrub-videos')->expectsOutputToContain($cassee->public_ref)->assertFailed();

    expect((string) Storage::disk(VideoRules::DISK)->get($cassee->path))->toBe($illisible)
        ->and((string) Storage::disk(VideoRules::DISK)->get($sale->path))->not->toContain('+48.8584+002.2945');
});
