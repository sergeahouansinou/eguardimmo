<?php

declare(strict_types=1);

use App\Modules\Listings\Support\VideoAuthor;
use App\Modules\Listings\Support\VideoProbe;
use App\Modules\Listings\Support\VideoRange;
use App\Modules\Listings\Support\VideoScrubber;
use App\Shared\Http\ApiProblem;
use Tests\Feature\Listings\VideoContext as V;

function fichierVideoTemporaire(string $contenu): string
{
    $chemin = (string) tempnam(sys_get_temp_dir(), 'probe');
    file_put_contents($chemin, $contenu);

    return $chemin;
}

it('lit la durée d\'un MP4, d\'un QuickTime et d\'un WebM, arrondie à la seconde supérieure', function (): void {
    expect(VideoProbe::duration(fichierVideoTemporaire(V::mp4(42)), 'video/mp4'))->toBe(42)
        ->and(VideoProbe::duration(fichierVideoTemporaire(V::mp4(7, 'qt  ')), 'video/quicktime'))->toBe(7)
        ->and(VideoProbe::duration(fichierVideoTemporaire(V::webm(12.3)), 'video/webm'))->toBe(13);
});

it('renvoie null quand l\'en-tête ne porte pas de durée ou est tronqué', function (): void {
    $mp4 = V::mp4(10);

    expect(VideoProbe::duration(fichierVideoTemporaire(V::mp4SansDuree()), 'video/mp4'))->toBeNull()
        ->and(VideoProbe::duration(fichierVideoTemporaire(V::webm(null)), 'video/webm'))->toBeNull()
        ->and(VideoProbe::duration(fichierVideoTemporaire(substr($mp4, 0, 40)), 'video/mp4'))->toBeNull()
        ->and(VideoProbe::duration(fichierVideoTemporaire(''), 'video/mp4'))->toBeNull()
        ->and(VideoProbe::duration(fichierVideoTemporaire(random_bytes(256)), 'video/webm'))->toBeNull()
        ->and(VideoProbe::duration('/chemin/inexistant', 'video/mp4'))->toBeNull();
});

it('ne boucle pas sur des atomes de taille aberrante', function (): void {
    $boucle = pack('N', 8).'free'.str_repeat(pack('N', 8).'free', 200);

    expect(VideoProbe::duration(fichierVideoTemporaire(V::box('ftyp', 'isom'.pack('N', 0)).$boucle), 'video/mp4'))->toBeNull()
        ->and(VideoProbe::duration(fichierVideoTemporaire(pack('N', 4).'moov'), 'video/mp4'))->toBeNull()
        ->and(VideoProbe::duration(fichierVideoTemporaire(pack('N', 99999).'moov'.'xxxx'), 'video/mp4'))->toBeNull();
});

it('analyse l\'en-tête Range sur une seule plage bornée à 4 Mo', function (): void {
    $plage = VideoRange::parse('bytes=10-19', 100);
    $ouverte = VideoRange::parse('bytes=0-', 10 * 1024 * 1024);
    $suffixe = VideoRange::parse('bytes=-30', 100);

    expect(VideoRange::parse(null, 100))->toBeNull()->and(VideoRange::parse('  ', 100))->toBeNull()
        ->and([$plage->start, $plage->end, $plage->length()])->toBe([10, 19, 10])
        ->and([$ouverte->start, $ouverte->end])->toBe([0, 4194303])
        ->and([$suffixe->start, $suffixe->end])->toBe([70, 99])
        ->and(VideoRange::parse('bytes=-500', 100)?->start)->toBe(0)
        ->and(VideoRange::parse('bytes=100-', 100))->toBeFalse()
        ->and(VideoRange::parse('bytes=0-1,3-4', 100))->toBeFalse()
        ->and(VideoRange::parse('bytes=0-1', 0))->toBeFalse();
});

it('abrège le nom d\'un auteur et en tire les initiales', function (?string $nom, string $abrege, string $initiales): void {
    expect(VideoAuthor::of($nom))->toBe(['name' => $abrege, 'initials' => $initiales]);
})->with([
    'prénom et nom' => ['Koffi Adjovi', 'Koffi A.', 'KA'],
    'nom composé' => ['Jean Pierre de la Tour', 'Jean T.', 'JT'],
    'un seul mot' => ['Awa', 'Awa', 'A'],
    'minuscules accentuées' => ['élodie martin', 'élodie M.', 'ÉM'],
    'adresse e-mail' => ['a@b.fr', 'Voyageur', 'V'],
    'vide' => ['  ', 'Voyageur', 'V'],
    'absent' => [null, 'Voyageur', 'V'],
]);

function mp4AvecAtomes(string $racine = '', string $moov = '', string $piste = '', string $media = ''): string
{
    $mvhd = V::box('mvhd', pack('N', 0).pack('N', 0).pack('N', 0).pack('N', 1000).pack('N', 9000).str_repeat("\0", 80));
    $trak = V::box('trak', V::box('tkhd', str_repeat("\0", 84)).$piste.V::box('mdia', V::box('mdhd', str_repeat("\0", 24)).$media));

    return V::box('ftyp', 'isom'.pack('N', 0).'isom').$racine.V::box('moov', $mvhd.$moov.$trak).V::box('mdat', str_repeat("\x01", 64));
}

const GPS_VIDEO = '+48.8584+002.2945';

it('efface la position GPS et les métadonnées d\'un MP4 sans changer sa taille ni sa durée', function (): void {
    $gps = V::box('udta', V::box("\xA9xyz", GPS_VIDEO.'/'));
    $contenu = mp4AvecAtomes(moov: $gps, piste: V::box('meta', 'com.apple.quicktime.location.ISO6709'));
    $chemin = fichierVideoTemporaire($contenu);

    VideoScrubber::scrub($chemin, 'video/mp4');
    $apres = (string) file_get_contents($chemin);

    expect(strlen($apres))->toBe(strlen($contenu))
        ->and($apres)->not->toContain(GPS_VIDEO)->not->toContain('ISO6709')->not->toContain('udta')->not->toContain('meta')
        ->and($apres)->toContain('mvhd')->toContain('tkhd')->toContain('mdhd')
        ->and(VideoProbe::duration($chemin, 'video/mp4'))->toBe(9)
        ->and(substr($apres, -64))->toBe(str_repeat("\x01", 64));
});

it('efface les métadonnées où qu\'elles soient, y compris les restes d\'un ancien renommage en free', function (string $zone, string $atome): void {
    $charge = V::box($atome, str_repeat('u', 16).GPS_VIDEO);
    $contenu = mp4AvecAtomes(...[$zone => $charge]);
    $chemin = fichierVideoTemporaire($contenu);

    VideoScrubber::scrub($chemin, 'video/mp4');
    $apres = (string) file_get_contents($chemin);

    expect(strlen($apres))->toBe(strlen($contenu))
        ->and($apres)->not->toContain(GPS_VIDEO)
        ->and(VideoProbe::duration($chemin, 'video/mp4'))->toBe(9);
})->with(['racine', 'moov', 'piste', 'media'])->with(['udta', 'meta', 'uuid', 'free', 'skip']);

it('efface un atome à taille étendue sur 64 bits', function (): void {
    $charge = 'udta'.GPS_VIDEO;
    $grand = pack('N', 1).'uuid'.pack('J', 16 + strlen($charge)).$charge;
    $chemin = fichierVideoTemporaire(mp4AvecAtomes(racine: $grand));

    VideoScrubber::scrub($chemin, 'video/quicktime');

    expect((string) file_get_contents($chemin))->not->toContain(GPS_VIDEO);
});

it('nettoie un MP4 fragmenté de plusieurs centaines d\'atomes', function (): void {
    $chemin = fichierVideoTemporaire(mp4AvecAtomes().str_repeat(V::box('moof', 'x').V::box('mdat', 'y'), 400).V::box('udta', GPS_VIDEO));

    VideoScrubber::scrub($chemin, 'video/mp4');

    expect((string) file_get_contents($chemin))->not->toContain(GPS_VIDEO);
});

it('refuse un MP4 que l\'on ne peut pas nettoyer', function (string $contenu): void {
    expect(fn () => VideoScrubber::scrub(fichierVideoTemporaire($contenu), 'video/mp4'))->toThrow(ApiProblem::class);
})->with([
    'atome plus long que le fichier' => [mp4AvecAtomes().pack('N', 999).'udta'.GPS_VIDEO],
    'atome plus court que son en-tête' => [mp4AvecAtomes(moov: pack('N', 4).'udta'.GPS_VIDEO)],
    'octets orphelins' => [mp4AvecAtomes().'xyz'],
    'métadonnées compressées' => [mp4AvecAtomes(moov: V::box('cmov', GPS_VIDEO))],
]);

it('refuse un fichier impossible à ouvrir', function (string $type): void {
    expect(fn () => VideoScrubber::scrub('/chemin/inexistant', $type))->toThrow(ApiProblem::class);
})->with(['video/mp4', 'video/webm']);

it('laisse intact un fichier WebM sans métadonnées ou un MP4 sans moov', function (): void {
    $webm = fichierVideoTemporaire(V::webm(5));
    VideoScrubber::scrub($webm, 'video/webm');
    $sans = fichierVideoTemporaire(V::mp4SansDuree());
    VideoScrubber::scrub($sans, 'video/mp4');

    expect((string) file_get_contents($webm))->toBe(V::webm(5))->and((string) file_get_contents($sans))->toBe(V::mp4SansDuree());
});

it('efface le titre et les tags d\'un WebM sans changer sa taille ni sa durée', function (): void {
    $contenu = V::webmAvecMetadonnees(GPS_VIDEO);
    $chemin = fichierVideoTemporaire($contenu);

    VideoScrubber::scrub($chemin, 'video/webm');
    $apres = (string) file_get_contents($chemin);

    expect(strlen($apres))->toBe(strlen($contenu))
        ->and($apres)->not->toContain(GPS_VIDEO)->toContain('image-conservee')
        ->and(VideoProbe::duration($chemin, 'video/webm'))->toBe(8);
});

it('refuse un WebM illisible', function (string $contenu): void {
    expect(fn () => VideoScrubber::scrub(fichierVideoTemporaire($contenu), 'video/webm'))->toThrow(ApiProblem::class);
})->with([
    'élément plus long que le fichier' => [substr(V::webmAvecMetadonnees(GPS_VIDEO), 0, -4)],
    'octets parasites' => [V::webm(5)."\x01\x01\x01"],
]);
