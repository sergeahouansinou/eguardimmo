<?php

declare(strict_types=1);

use App\Modules\Documents\Enums\LibraryKind;
use App\Modules\Documents\Models\LibraryDocument;
use App\Modules\Documents\Models\StoredFile;
use App\Modules\Organizations\Models\Organization;
use App\Shared\Audit\AuditLog;
use App\Shared\Legacy\LegacyImportRegistry;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyFilesDatabase as Fichiers;
use Tests\Feature\Legacy\LegacyRentalDatabase as Location;

beforeEach(function (): void {
    Location::prepare();
    Storage::fake('documents');
    config(['documents.malware.scanner' => 'none']);
    $this->racine = Fichiers::prepare();
    $this->agence = Location::agency();
    $this->bail = L::bail($this->agence['org']);
    Location::map('user_announce', 50, 'lease', $this->bail->id);
});

afterEach(function (): void {
    File::deleteDirectory($this->racine);
});

function reprendreFichiers(): void
{
    test()->artisan('legacy:import', ['module' => 'files'])->assertSuccessful();
}

/**
 * @return list<array{kind: string, subject_type: ?string, subject_id: ?string, name: string, sha256: string, created_at: string}>
 */
function bibliotheque(Organization $organisation): array
{
    return app(CurrentOrganization::class)->run($organisation->id, fn (): array => LibraryDocument::query()->with('file')->orderBy('created_at')->get()
        ->map(fn (LibraryDocument $entree): array => [
            'kind' => $entree->kind->value,
            'subject_type' => $entree->file->subject_type,
            'subject_id' => $entree->file->subject_id,
            'name' => $entree->file->display_name,
            'sha256' => $entree->file->sha256,
            'created_at' => $entree->getAttribute('created_at')->toDateTimeString(),
        ])->all());
}

it('reprend la photo d\'une annonce sur son lot, depuis l\'original plutôt que la miniature, sans doublon à la relance', function (): void {
    $original = Fichiers::file($this->racine, 'public-uploads/announces/photo-salon.png', Fichiers::png(200));
    Fichiers::file($this->racine, 'public-uploads/thumbnails/photo-salon.png', Fichiers::png(20));
    Ancienne::insert('announce_images', ['id' => 7, 'announce_id' => 10, 'image' => 'photo-salon.png', 'created_at' => '2025-02-03 10:00:00']);

    reprendreFichiers();
    reprendreFichiers();

    $entrees = bibliotheque($this->agence['org']);
    $rapport = Location::lastReport();

    expect($entrees)->toHaveCount(1)
        ->and($entrees[0])->toMatchArray(['kind' => LibraryKind::Photo->value, 'subject_type' => 'unit', 'subject_id' => $this->agence['unit']->id, 'created_at' => '2025-02-03 10:00:00'])
        ->and(Storage::disk('documents')->allFiles())->toHaveCount(1)
        ->and(imagecolorat(imagecreatefromstring((string) Storage::disk('documents')->get(Storage::disk('documents')->allFiles()[0])), 0, 0) >> 16)->toBe(imagecolorat(imagecreatefromstring($original), 0, 0) >> 16)
        ->and($rapport['counts']['announce_images → library_document'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 0])
        ->and(AuditLog::query()->where('action', 'documents.library.imported')->count())->toBe(1);
});

it('écarte les miniatures hors des dossiers attendus, accepte des copies identiques et rejette des homonymes différents', function (): void {
    $original = Fichiers::file($this->racine, 'storage-app/uploads/announces/cuisine.png', Fichiers::png(180));
    Fichiers::file($this->racine, 'storage-app/uploads/thumbnails/announces/cuisine.png', Fichiers::png(30));
    Fichiers::file($this->racine, 'storage-app/uploads/announces/chambre.png', Fichiers::png(90));
    Fichiers::file($this->racine, 'storage-app/copie/chambre.png', Fichiers::png(90));
    Fichiers::file($this->racine, 'storage-app/uploads/announces/terrasse.png', Fichiers::png(60));
    Fichiers::file($this->racine, 'storage-app/copie/terrasse.png', Fichiers::png(61));
    Ancienne::insert('announce_images', [
        ['id' => 8, 'announce_id' => 10, 'image' => 'cuisine.png'],
        ['id' => 9, 'announce_id' => 10, 'image' => 'chambre.png'],
        ['id' => 11, 'announce_id' => 10, 'image' => 'terrasse.png'],
    ]);

    reprendreFichiers();

    $rapport = Location::lastReport();
    $cuisine = app(CurrentOrganization::class)->run($this->agence['org']->id, fn (): string => (string) StoredFile::query()->where('display_name', 'like', 'Photo 10-8%')->value('path'));

    expect($rapport['counts']['announce_images → library_document'])->toBe(['imported' => 2, 'existing' => 0, 'rejected' => 1])
        ->and($rapport['rejections']['announce_images'])->toBe(['plusieurs fichiers du même nom : rattachement impossible' => ['11']])
        ->and(imagecolorat(imagecreatefromstring((string) Storage::disk('documents')->get($cuisine)), 0, 0) >> 16)->toBe(imagecolorat(imagecreatefromstring($original), 0, 0) >> 16);
});

it('reprend la quittance archivée telle quelle sur le bail et signale une empreinte qui diffère', function (): void {
    $pdf = Fichiers::file($this->racine, 'storage-app/archive/2026/q-1.pdf', Fichiers::pdf('quittance 1'));
    Fichiers::file($this->racine, 'storage-app/archive/2026/q-2.pdf', Fichiers::pdf('quittance 2'));
    Location::receipt(1, 50, 3, ['quittance_reference' => 'QT-2026-000001', 'quittance_archive_path' => 'archive/2026/q-1.pdf', 'quittance_archive_hash' => hash('sha256', $pdf)]);
    Location::receipt(2, 50, 4, ['quittance_reference' => 'QT-2026-000002', 'quittance_archive_path' => 'archive/2026/q-2.pdf', 'quittance_archive_hash' => str_repeat('0', 64)]);

    reprendreFichiers();

    $entrees = bibliotheque($this->agence['org']);

    expect($entrees)->toHaveCount(2)
        ->and($entrees[0])->toMatchArray(['kind' => 'lease', 'subject_type' => 'lease', 'subject_id' => $this->bail->id, 'name' => 'Quittance QT-2026-000001.pdf', 'sha256' => hash('sha256', $pdf)])
        ->and(Location::lastReport()['anomalies']['receipts'])->toBe(['empreinte différente de celle enregistrée : fichier repris tel quel' => ['2']]);
});

it('reprend les avis et reçus nommés par leur référence, sans recopier un contenu déjà repris', function (): void {
    $archive = Fichiers::file($this->racine, 'storage-app/archive/q-3.pdf', Fichiers::pdf('quittance 3'));
    Fichiers::file($this->racine, 'storage-app/receipts/3_avis-loyer_AL-2026-000003.pdf', Fichiers::pdf('avis 3'));
    Fichiers::file($this->racine, 'storage-app/receipts/3_recu_AL-2026-000003_p2.pdf', Fichiers::pdf('reçu 3'));
    Fichiers::file($this->racine, 'public-uploads/receipts/QT-2026-000003.pdf', $archive);
    Fichiers::file($this->racine, 'public-uploads/receipts/QT-2099-999999.pdf', Fichiers::pdf('orphelin'));
    Location::receipt(3, 50, 5, ['reference' => 'AL-2026-000003', 'quittance_reference' => 'QT-2026-000003', 'quittance_archive_path' => 'archive/q-3.pdf']);

    reprendreFichiers();

    $noms = array_column(bibliotheque($this->agence['org']), 'name');
    sort($noms);
    $rapport = Location::lastReport();

    expect($noms)->toBe(['Avis d\'échéance AL-2026-000003.pdf', 'Quittance QT-2026-000003.pdf', 'Reçu de paiement AL-2026-000003 p2.pdf'])
        ->and($rapport['rejections']['receipt_files'])->toHaveKey('avis introuvable dans l\'ancienne base')
        ->and($rapport['anomalies']['receipt_files'])->toHaveKey('copie identique déjà reprise');
});

it('reprend la pièce d\'identité d\'un locataire sur sa fiche et celle d\'un titulaire dans son organisation', function (): void {
    Fichiers::file($this->racine, 'public-uploads/user_id_cards/cni-locataire.pdf', Fichiers::pdf('cni locataire'));
    Fichiers::file($this->racine, 'storage-app/user_id_cards/cni-titulaire.jpg', Fichiers::png());
    Ancienne::insert('users', ['id' => 30, 'id_card_file' => 'cni-locataire.pdf']);
    Ancienne::insert('users', ['id' => 31, 'id_card_file' => 'cni-titulaire.jpg']);
    Ancienne::insert('users', ['id' => 32, 'id_card_file' => 'cni-titulaire.jpg', 'deleted_at' => '2025-01-01 00:00:00']);
    Ancienne::insert('tenants', ['id' => 10, 'user_id' => 30, 'agency_id' => 1]);
    Ancienne::insert('agencies', ['id' => 1, 'owner_id' => 31]);

    reprendreFichiers();

    $entrees = bibliotheque($this->agence['org']);

    expect(array_map(fn (array $e): array => [$e['kind'], $e['subject_type'], $e['subject_id'], $e['name']], $entrees))->toEqualCanonicalizing([
        ['other', 'party', $this->agence['party']->id, 'Pièce d\'identité.pdf'],
        ['other', 'organization', $this->agence['org']->id, 'Pièce d\'identité du titulaire.png'],
    ])->and(Location::lastReport()['rejections']['users'])->toBe(['compte supprimé' => ['32']]);
});

it('reprend les pièces du dossier d\'une agence approuvée et rejette celles d\'un dossier sans agence', function (): void {
    Fichiers::file($this->racine, 'storage-app/agency-applications/5/kbis.pdf', Fichiers::pdf('kbis'));
    Fichiers::file($this->racine, 'storage-app/agency-applications/6/kbis.pdf', Fichiers::pdf('kbis 6'));
    Ancienne::insert('agency_applications', ['id' => 5, 'approved_agency_id' => 1]);
    Ancienne::insert('agency_applications', ['id' => 6, 'approved_agency_id' => null]);
    Ancienne::insert('agency_application_documents', ['id' => 1, 'application_id' => 5, 'type' => 'registration_doc', 'path' => 'agency-applications/5/kbis.pdf']);
    Ancienne::insert('agency_application_documents', ['id' => 2, 'application_id' => 6, 'type' => 'registration_doc', 'path' => 'agency-applications/6/kbis.pdf']);

    reprendreFichiers();

    expect(bibliotheque($this->agence['org']))->toHaveCount(1)
        ->and(bibliotheque($this->agence['org'])[0])->toMatchArray(['kind' => 'other', 'subject_type' => 'organization', 'name' => 'Justificatif d\'immatriculation.pdf'])
        ->and(Location::lastReport()['rejections']['agency_application_documents'])->toBe(['dossier sans agence reprise' => ['2']]);
});

it('reprend le compte rendu de résiliation sur le bail et le document légal sur son bail', function (): void {
    Fichiers::file($this->racine, 'storage-app/terminations/50.pdf', Fichiers::pdf('résiliation'));
    Fichiers::file($this->racine, 'storage-app/uploads/annexe.pdf', Fichiers::pdf('annexe'));
    Location::lease(50, ['termination_summary_path' => 'terminations/50.pdf']);
    Ancienne::insert('legal_documents', ['id' => 4, 'lease_id' => 50, 'agency_id' => 1, 'name' => 'Annexe au bail', 'file_path' => 'annexe.pdf']);

    reprendreFichiers();

    expect(array_map(fn (array $e): array => [$e['kind'], $e['subject_id'], $e['name']], bibliotheque($this->agence['org'])))->toEqualCanonicalizing([
        ['lease', $this->bail->id, 'Résiliation du bail.pdf'],
        ['lease', $this->bail->id, 'Annexe au bail.pdf'],
    ]);
});

it('rejette un fichier absent ou d\'un type refusé et signale ceux qui n\'ont pas de place dans la refonte', function (): void {
    Fichiers::file($this->racine, 'public-uploads/announces/notes.txt', 'texte brut');
    Ancienne::insert('announce_images', ['id' => 8, 'announce_id' => 10, 'image' => 'absente.png']);
    Ancienne::insert('announce_images', ['id' => 9, 'announce_id' => 10, 'image' => 'notes.txt']);
    Ancienne::insert('users', ['id' => 40, 'picture' => 'profil.jpg']);
    Ancienne::insert('videos', ['id' => 1, 'video_path' => 'videos/v.mp4']);

    reprendreFichiers();

    $rapport = Location::lastReport();

    expect(bibliotheque($this->agence['org']))->toBe([])
        ->and(Storage::disk('documents')->allFiles())->toBe([])
        ->and($rapport['rejections']['announce_images'])->toHaveKeys(['fichier absent de la reprise', 'fichier refusé : Type de fichier refusé'])
        ->and($rapport['anomalies']['users'])->toBe(['photo de profil non reprise : la refonte n\'en a pas' => ['40']])
        ->and($rapport['anomalies']['videos'])->toBe(['fichier non repris : module non repris' => ['1']]);
});

it('échoue sans rien écrire quand le dossier des fichiers repris est absent, et reste hors de « all »', function (): void {
    config()->set('documents.legacy_files_path', $this->racine.'/absent');

    expect(fn () => $this->artisan('legacy:import', ['module' => 'files'])->run())->toThrow(RuntimeException::class, 'Dossier des fichiers repris introuvable');

    expect(StoredFile::query()->withoutGlobalScopes()->count())->toBe(0)
        ->and(app(LegacyImportRegistry::class)->modules(withOptional: false))->not->toContain('files');
});
