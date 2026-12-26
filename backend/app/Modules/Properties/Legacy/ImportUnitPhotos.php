<?php

declare(strict_types=1);

namespace App\Modules\Properties\Legacy;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Properties\Models\UnitPhoto;
use App\Modules\Properties\Queries\Units;
use App\Modules\Properties\Support\UnitPhotoRules;
use App\Shared\Http\ApiProblem;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use stdClass;

/**
 * Les photos d'annonces, déjà classées en bibliothèque par la reprise des fichiers, deviennent les photos de leur lot.
 * Le fichier est copié : celui de la bibliothèque n'a pas de date de conservation, le partager empêcherait de supprimer la photo.
 */
final readonly class ImportUnitPhotos
{
    public function __construct(
        private CurrentOrganization $organisation,
        private DocumentStore $documents,
        private Units $units,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $photos = DB::table('legacy_mappings')
            ->join('library_documents', 'library_documents.id', '=', 'legacy_mappings.target_id')
            ->join('stored_files', 'stored_files.id', '=', 'library_documents.stored_file_id')
            ->where('legacy_mappings.source_table', 'announce_images')
            ->where('legacy_mappings.target', 'library_document')
            ->get(['legacy_mappings.source_id', 'stored_files.id as file_id', 'stored_files.organization_id', 'stored_files.display_name', 'stored_files.mime_type', 'stored_files.subject_type', 'stored_files.subject_id'])
            ->sortBy(fn (stdClass $photo): int => (int) $photo->source_id);

        foreach ($photos as $photo) {
            $import->once('announce_images', (string) $photo->source_id, 'unit_photo', fn (): ?string => $this->organisation->run(
                (string) $photo->organization_id,
                fn (): ?string => $this->ajouter($import, $photo),
            ));
        }
    }

    private function ajouter(LegacyImport $import, stdClass $photo): ?string
    {
        $source = (string) $photo->source_id;

        if ($photo->subject_type !== 'unit') {
            return $import->reject('announce_images', $source, 'unit_photo', 'photo sans lot : reste dans la bibliothèque');
        }

        if (! in_array($photo->mime_type, UnitPhotoRules::TYPES, true)) {
            return $import->reject('announce_images', $source, 'unit_photo', 'type d\'image non affichable : reste dans la bibliothèque');
        }

        try {
            $lot = $this->units->locked((string) $photo->subject_id);
            $existantes = UnitPhoto::query()->where('unit_id', $lot->id);
            $total = $existantes->count();

            if ($total >= UnitPhotoRules::MAX_PER_UNIT) {
                return $import->reject('announce_images', $source, 'unit_photo', 'nombre maximal de photos atteint pour le lot');
            }

            $fichier = $this->documents->store(
                FileSource::contents($this->documents->contents((string) $photo->file_id)),
                (string) $photo->display_name,
                FileCategory::Supporting,
                new DocumentSubject('unit', $lot->id),
                CarbonImmutable::today(),
            );
        } catch (ApiProblem $refus) {
            return $import->reject('announce_images', $source, 'unit_photo', 'photo refusée : '.$refus->title);
        }

        return UnitPhoto::query()->create([
            'unit_id' => $lot->id,
            'stored_file_id' => $fichier->id,
            'position' => (int) $existantes->max('position') + 1,
            'is_cover' => $total === 0,
            'caption' => null,
        ])->id;
    }
}
