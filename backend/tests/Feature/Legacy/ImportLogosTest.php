<?php

declare(strict_types=1);

use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\Models\LibraryDocument;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Organizations\Models\Organization;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyFilesDatabase as Fichiers;
use Tests\Feature\Legacy\LegacyRentalDatabase as Location;

beforeEach(function (): void {
    Location::prepare();
    Storage::fake('documents');
    config(['documents.malware.scanner' => 'none']);
    $this->racine = Fichiers::prepare();
    $this->port = Location::agency();
    $this->halles = Location::agency('FR', 2);
});

afterEach(function (): void {
    File::deleteDirectory($this->racine);
});

it('fait du logo repris de chaque agence le logo de son organisation, sauf un type non servable ou un logo déjà déposé', function (): void {
    Fichiers::file($this->racine, 'public-uploads/logos/port.png', Fichiers::png());
    Fichiers::file($this->racine, 'public-uploads/logos/halles.pdf', Fichiers::pdf('logo'));
    Ancienne::insert('agencies', ['id' => 1, 'logo' => 'port.png']);
    Ancienne::insert('agencies', ['id' => 2, 'logo' => 'halles.pdf']);

    $this->artisan('legacy:import', ['module' => 'files'])->assertSuccessful();
    $this->artisan('legacy:import', ['module' => 'organization-logos'])->assertSuccessful();

    $logoPort = app(CurrentOrganization::class)->run($this->port['org']->id, fn () => LibraryDocument::query()->with('file')->get()
        ->first(fn (LibraryDocument $entree): bool => $entree->file->mime_type === 'image/png')?->stored_file_id);

    expect($logoPort)->not->toBeNull()
        ->and(Organization::query()->findOrFail($this->port['org']->id)->logo_file_id)->toBe($logoPort)
        ->and(Organization::query()->findOrFail($this->halles['org']->id)->logo_file_id)->toBeNull();

    $depose = app(CurrentOrganization::class)->run($this->port['org']->id, fn (): string => app(DocumentStore::class)
        ->store(FileSource::contents(Fichiers::png(10)), 'Logo de l\'organisation', FileCategory::Supporting)->id);
    DB::table('organizations')->where('id', $this->port['org']->id)->update(['logo_file_id' => $depose]);
    $this->artisan('legacy:import', ['module' => 'organization-logos'])->assertSuccessful();

    expect(Organization::query()->findOrFail($this->port['org']->id)->logo_file_id)->toBe($depose);
});
