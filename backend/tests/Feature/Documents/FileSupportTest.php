<?php

declare(strict_types=1);

use App\Modules\Documents\Enums\ErrorCode;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\Support\FileInspector;
use App\Modules\Documents\Support\FileNames;
use App\Modules\Documents\Support\ImageSanitizer;
use App\Shared\Http\ApiProblem;
use Tests\Feature\Documents\DocumentsContext as D;

function fichierTemporaire(string $contenu): string
{
    $chemin = tempnam(sys_get_temp_dir(), 'insp');
    file_put_contents($chemin, $contenu);

    return $chemin;
}

it('retire les caractères bidirectionnels du nom affiché', function (): void {
    $piege = "facture\u{202E}fdp.exe";
    $tous = "a\u{200E}b\u{200F}c\u{202A}d\u{202B}e\u{202C}f\u{202D}g\u{202E}h\u{2066}i\u{2067}j\u{2068}k\u{2069}l.pdf";

    expect(FileNames::display($piege))->toBe('facturefdp.exe')
        ->and(FileNames::display($tous))->toBe('abcdefghijkl.pdf')
        ->and(FileNames::archiveEntry($tous))->toBe('abcdefghijkl.pdf')
        ->and(FileNames::display("\u{202E}\u{2066}"))->toBe('document')
        ->and(FileNames::display('Contrat d\'été é.pdf'))->toBe('Contrat d\'été é.pdf');
});

it('détecte une balise PHP à cheval sur deux blocs de lecture', function (int $decalage): void {
    $bloc = 65536;
    $contenu = D::PDF.str_repeat(' ', $bloc - strlen(D::PDF) - $decalage).'<?php system($_GET["c"]);'.str_repeat(' ', 200);
    $chemin = fichierTemporaire($contenu);

    expect(FileInspector::problem($chemin, FileCategory::Supporting))->toBe(ErrorCode::FileUnsafe);

    unlink($chemin);
})->with([0, 1, 2, 3, 4, 5, 6]);

it('détecte une balise PHP loin dans un fichier de plusieurs blocs', function (): void {
    $chemin = fichierTemporaire(D::PDF.str_repeat('x', 300000).'<?= `ls` ?>');

    expect(FileInspector::problem($chemin, FileCategory::Supporting))->toBe(ErrorCode::FileUnsafe);

    unlink($chemin);
});

it('accepte un PDF sain de plusieurs blocs', function (): void {
    $chemin = fichierTemporaire(D::PDF.str_repeat('x', 300000).'<? pas php ?>');

    expect(FileInspector::problem($chemin, FileCategory::Supporting))->toBeNull();

    unlink($chemin);
});

it('accepte un fichier où une balise PHP surgit au hasard dans des données compressées', function (string $contenu): void {
    $chemin = fichierTemporaire($contenu);

    expect(FileInspector::problem($chemin, FileCategory::Supporting))->toBeNull();

    unlink($chemin);
})->with([
    'flux PDF' => [D::PDF."stream\n\x99\xd3\xef\x78\x84\x61\xca\x97<?=:z- \xae\x82\x79\xf9\xb4\xf9\nendstream\n%%EOF"],
    'balise suivie de binaire' => [D::PDF.str_repeat("\xd9\xf6\xff\x00", 2000).'<?php'."\n\xff\xd8\x00\x10".str_repeat("\x8a", 500)],
]);

it('refuse un polyglotte qui compile, même précédé d\'une balise courte parasite', function (string $contenu): void {
    $chemin = fichierTemporaire($contenu);

    expect(FileInspector::problem($chemin, FileCategory::Supporting))->toBe(ErrorCode::FileUnsafe);

    unlink($chemin);
})->with([
    'balise courte parasite' => [D::PDF."\x8a<? \xff\x00 ?>\n".'<?php system($_GET["c"]);'],
    'code puis binaire après __halt_compiler' => [D::PDF."\n<?PHP eval(\$_POST['x']); __halt_compiler();\xff\xd8\x00<?= \x01"],
    'balise PHP en fin de fichier' => [D::PDF."\n<?php"],
]);

it('refuse une image au-delà du maximum configuré de pixels, 25 millions par défaut', function (): void {
    $chemin = tempnam(sys_get_temp_dir(), 'img');
    $image = imagecreatetruecolor(100, 100);
    imagepng($image, $chemin);

    expect(config('documents.image_max_pixels'))->toBe(25_000_000);

    unlink(ImageSanitizer::clean($chemin, 'image/png'));

    config(['documents.image_max_pixels' => 9_999]);
    expect(fn () => ImageSanitizer::clean($chemin, 'image/png'))->toThrow(fn (ApiProblem $p): bool => $p->problemCode === 'file_unsafe');

    config(['documents.image_max_pixels' => 10_000]);
    unlink(ImageSanitizer::clean($chemin, 'image/png'));
    unlink($chemin);
});
