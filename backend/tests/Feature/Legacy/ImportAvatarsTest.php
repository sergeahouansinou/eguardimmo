<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\Avatar;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyFilesDatabase as Fichiers;
use Tests\Feature\Legacy\LegacyRentalDatabase as Location;

beforeEach(function (): void {
    Location::prepare();
    Storage::fake('documents');
    Storage::fake(Avatar::DISK);
    config(['documents.malware.scanner' => 'none']);
    $this->racine = Fichiers::prepare();
    $this->agence = Location::agency();
});

afterEach(function (): void {
    File::deleteDirectory($this->racine);
});

it('reprend la photo de profil, visible par son titulaire, sans doublon à la relance', function (): void {
    $compte = User::factory()->create();
    Location::map('users', 40, 'user', $compte->id);
    Fichiers::file($this->racine, 'public-uploads/pictures/profil.png', Fichiers::png(200));
    Fichiers::file($this->racine, 'public-uploads/thumbnails/pictures/profil.png', Fichiers::png(20));
    Ancienne::insert('users', ['id' => 40, 'picture' => 'profil.png']);

    $this->artisan('legacy:import', ['module' => 'avatars'])->assertSuccessful();
    $photo = $compte->refresh()->avatar_file_id;
    $this->artisan('legacy:import', ['module' => 'avatars'])->assertSuccessful();

    expect($photo)->not->toBeNull()
        ->and($compte->refresh()->avatar_file_id)->toBe($photo)
        ->and(Storage::disk(Avatar::DISK)->allFiles())->toBe([$photo])
        ->and(Location::lastReport()['counts']['users → avatar'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 0]);

    $this->actingAs($compte)->get(Avatar::url($photo))->assertOk()->assertHeader('Content-Type', 'image/png');
});

it('garde la photo déjà déposée et rejette un compte supprimé, un fichier absent ou illisible', function (): void {
    $depose = User::factory()->create();
    $depose->forceFill(['avatar_file_id' => '0198c0de-0000-7000-8000-000000000001'])->save();
    $supprime = User::factory()->create();
    $supprime->delete();

    foreach ([41 => $depose, 42 => $supprime, 43 => User::factory()->create(), 44 => User::factory()->create()] as $ancien => $compte) {
        Location::map('users', $ancien, 'user', $compte->id);
    }

    Fichiers::file($this->racine, 'public-uploads/pictures/profil.png', Fichiers::png(200));
    Fichiers::file($this->racine, 'public-uploads/pictures/texte.png', 'pas une image');
    Ancienne::insert('users', ['id' => 41, 'picture' => 'profil.png']);
    Ancienne::insert('users', ['id' => 42, 'picture' => 'profil.png']);
    Ancienne::insert('users', ['id' => 43, 'picture' => 'absente.png']);
    Ancienne::insert('users', ['id' => 44, 'picture' => 'texte.png']);

    $this->artisan('legacy:import', ['module' => 'avatars'])->assertSuccessful();

    $rejets = Location::lastReport()['rejections']['users'];

    expect($depose->refresh()->avatar_file_id)->toBe('0198c0de-0000-7000-8000-000000000001')
        ->and(Storage::disk(Avatar::DISK)->allFiles())->toBe([])
        ->and($rejets)->toHaveCount(4)
        ->and($rejets['photo déjà déposée dans la nouvelle application'])->toBe(['41'])
        ->and($rejets['compte supprimé ou non repris'])->toBe(['42'])
        ->and($rejets['fichier absent de la reprise'])->toBe(['43']);
});
