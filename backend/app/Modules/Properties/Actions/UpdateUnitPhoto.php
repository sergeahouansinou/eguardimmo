<?php

declare(strict_types=1);

namespace App\Modules\Properties\Actions;

use App\Modules\Properties\Data\UnitPhotoChangesData;
use App\Modules\Properties\Models\UnitPhoto;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;
use Illuminate\Support\Facades\DB;

final readonly class UpdateUnitPhoto
{
    public function __construct(
        private Units $units,
        private UnitPhotos $photos,
    ) {}

    /**
     * Passer une photo en couverture retire la précédente ; la contrainte d'unicité de la base interdit deux couvertures.
     */
    public function handle(string $unitId, string $photoId, UnitPhotoChangesData $changements): UnitPhoto
    {
        return DB::transaction(function () use ($unitId, $photoId, $changements): UnitPhoto {
            $this->units->locked($unitId);
            $photo = $this->photos->get($unitId, $photoId, lock: true);

            if ($changements->setsCaption) {
                $photo->caption = $changements->caption;
            }

            if ($changements->makesCover && ! $photo->is_cover) {
                foreach ($this->photos->models($unitId, lock: true) as $autre) {
                    if ($autre->is_cover) {
                        $autre->update(['is_cover' => false]);
                    }
                }

                $photo->is_cover = true;
            }

            $photo->save();

            return $photo;
        });
    }
}
