<?php

declare(strict_types=1);

namespace App\Modules\Properties\Queries;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Properties\Data\UnitPhotoData;
use App\Modules\Properties\Enums\ErrorCode;
use App\Modules\Properties\Models\UnitPhoto;
use Illuminate\Support\Str;

final readonly class UnitPhotos
{
    public function __construct(private DocumentStore $documents) {}

    /**
     * @return list<UnitPhotoData> dans l'ordre d'affichage
     */
    public function ofUnit(string $unitId): array
    {
        return $this->data($this->models($unitId));
    }

    public function one(UnitPhoto $photo): UnitPhotoData
    {
        return $this->data([$photo])[0];
    }

    /**
     * Une photo d'un autre lot ou d'une autre organisation se présente comme inconnue.
     */
    public function get(string $unitId, string $photoId, bool $lock = false): UnitPhoto
    {
        $requete = UnitPhoto::query()->where('unit_id', $unitId)->whereKey(Str::isUuid($photoId) ? $photoId : null);

        return ($lock ? $requete->lockForUpdate() : $requete)->first() ?? throw ErrorCode::UnitPhotoNotFound->problem();
    }

    /**
     * @return list<UnitPhoto> dans l'ordre d'affichage
     */
    public function models(string $unitId, bool $lock = false): array
    {
        $requete = UnitPhoto::query()->where('unit_id', $unitId)->orderBy('position')->orderBy('id');

        return array_values(($lock ? $requete->lockForUpdate() : $requete)->get()->all());
    }

    /**
     * @param  list<UnitPhoto>  $photos
     * @return list<UnitPhotoData>
     */
    private function data(array $photos): array
    {
        $fichiers = $this->documents->findMany(array_map(fn (UnitPhoto $photo): string => $photo->stored_file_id, $photos));

        return array_map(function (UnitPhoto $photo) use ($fichiers): UnitPhotoData {
            $fichier = $fichiers[$photo->stored_file_id] ?? throw ErrorCode::UnitPhotoNotFound->problem();

            return new UnitPhotoData($photo->id, $photo->caption, $photo->is_cover, $photo->position, $fichier->mimeType, $fichier->sizeBytes);
        }, $photos);
    }
}
