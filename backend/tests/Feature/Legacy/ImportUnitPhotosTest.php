<?php

declare(strict_types=1);

use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\Models\LibraryDocument;
use App\Modules\Documents\Models\StoredFile;
use App\Modules\Properties\Actions\DeleteUnitPhoto;
use App\Modules\Properties\Models\UnitPhoto;
use App\Modules\Subscriptions\Support\PlanGrid;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Documents\DocumentsContext as D;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyFilesDatabase as Fichiers;
use Tests\Feature\Legacy\LegacyRentalDatabase as Location;
use Tests\Feature\Subscriptions\QuotaContext as Quota;

beforeEach(function (): void {
    Location::prepare();
    Storage::fake('documents');
    config(['documents.malware.scanner' => 'none']);
    $this->racine = Fichiers::prepare();
    $this->agence = Location::agency();
});

afterEach(function (): void {
    File::deleteDirectory($this->racine);
});

function reprendrePhotosDeLots(): void
{
    test()->artisan('legacy:import', ['module' => 'files'])->assertSuccessful();
    test()->artisan('legacy:import', ['module' => 'unit-photos'])->assertSuccessful();
}

/**
 * @return list<UnitPhoto>
 */
function photosReprises(string $organisation): array
{
    return app(CurrentOrganization::class)->run($organisation, fn (): array => UnitPhoto::query()->orderBy('position')->get()->all());
}

it('affiche les photos d\'une annonce sur son lot, dans l\'ordre d\'origine et sans doublon à la relance', function (): void {
    Fichiers::file($this->racine, 'public-uploads/announces/salon.png', Fichiers::png(200));
    Fichiers::file($this->racine, 'public-uploads/announces/cuisine.png', Fichiers::png(100));
    Ancienne::insert('announce_images', ['id' => 10, 'announce_id' => 10, 'image' => 'cuisine.png']);
    Ancienne::insert('announce_images', ['id' => 9, 'announce_id' => 10, 'image' => 'salon.png']);

    reprendrePhotosDeLots();
    reprendrePhotosDeLots();

    $photos = photosReprises($this->agence['org']->id);
    $url = "/api/v1/org/{$this->agence['org']->id}/units/{$this->agence['unit']->id}";
    $this->actingAs(D::titulaire($this->agence['org']));

    expect($photos)->toHaveCount(2)
        ->and(array_map(fn (UnitPhoto $photo): array => [$photo->unit_id, $photo->position, $photo->is_cover], $photos))->toBe([
            [$this->agence['unit']->id, 1, true],
            [$this->agence['unit']->id, 2, false],
        ])
        ->and(Location::lastReport()['counts']['announce_images → unit_photo'])->toBe(['imported' => 0, 'existing' => 2, 'rejected' => 0]);

    $this->getJson($url)->assertOk()->assertJsonPath('data.cover_photo_id', $photos[0]->id)->assertJsonPath('data.photo_count', 2);
    $this->get("{$url}/photos/{$photos[0]->id}/file")->assertOk()->assertHeader('Content-Type', 'image/png');
});

it('laisse supprimer une photo reprise sans toucher à la bibliothèque, et ne la recrée pas', function (): void {
    Fichiers::file($this->racine, 'public-uploads/announces/salon.png', Fichiers::png(200));
    Ancienne::insert('announce_images', ['id' => 9, 'announce_id' => 10, 'image' => 'salon.png']);
    reprendrePhotosDeLots();
    expect(Storage::disk('documents')->allFiles())->toHaveCount(2);

    app(CurrentOrganization::class)->run($this->agence['org']->id, function (): void {
        app(DeleteUnitPhoto::class)->handle($this->agence['unit']->id, UnitPhoto::query()->sole()->id);
    });
    reprendrePhotosDeLots();

    expect(photosReprises($this->agence['org']->id))->toBe([])
        ->and(Storage::disk('documents')->allFiles())->toHaveCount(1)
        ->and(app(CurrentOrganization::class)->run($this->agence['org']->id, fn (): int => LibraryDocument::query()->count()))->toBe(1);
});

it('garde la couverture déjà choisie et rejette les photos au-delà du plafond du lot', function (): void {
    foreach (range(1, 13) as $rang) {
        Fichiers::file($this->racine, "public-uploads/announces/p{$rang}.png", Fichiers::png($rang * 10));
        Ancienne::insert('announce_images', ['id' => $rang, 'announce_id' => 10, 'image' => "p{$rang}.png"]);
    }

    reprendrePhotosDeLots();

    $photos = photosReprises($this->agence['org']->id);

    expect($photos)->toHaveCount(12)
        ->and(array_filter($photos, fn (UnitPhoto $photo): bool => $photo->is_cover))->toHaveCount(1)
        ->and(Location::lastReport()['rejections']['announce_images'])->toBe(['nombre maximal de photos atteint pour le lot' => ['13']]);
});

it('reprend les photos même quand le stockage du plan est épuisé', function (): void {
    app(PlanGrid::class)->seed();
    $agence = Location::agency('FR', 2);
    Quota::gratuit($agence['org']);
    app(CurrentOrganization::class)->run($agence['org']->id, fn (): StoredFile => StoredFile::query()->create([
        'disk' => 'documents', 'path' => 'plein.pdf', 'display_name' => 'plein.pdf', 'mime_type' => 'application/pdf',
        'size_bytes' => 100 * 1024 * 1024 * 1024, 'sha256' => str_repeat('0', 64), 'category' => FileCategory::Supporting,
    ]));
    Fichiers::file($this->racine, 'public-uploads/announces/salon.png', Fichiers::png(200));
    Ancienne::insert('announce_images', ['id' => 9, 'announce_id' => 20, 'image' => 'salon.png']);

    reprendrePhotosDeLots();

    expect(photosReprises($agence['org']->id))->toHaveCount(1);
});
