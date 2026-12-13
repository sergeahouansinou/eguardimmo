<?php

declare(strict_types=1);

namespace App\Modules\Properties\Actions;

use App\Modules\Properties\Enums\ErrorCode;
use App\Modules\Properties\Models\UnitPhoto;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;
use Illuminate\Support\Facades\DB;

final readonly class ReorderUnitPhotos
{
    public function __construct(
        private Units $units,
        private UnitPhotos $photos,
    ) {}

    /**
     * @param  list<string>  $photoIds  tous les identifiants des photos du lot, une fois chacun, dans le nouvel ordre
     */
    public function handle(string $unitId, array $photoIds): void
    {
        DB::transaction(function () use ($unitId, $photoIds): void {
            $this->units->locked($unitId);
            $photos = $this->photos->models($unitId, lock: true);
            $connus = array_map(fn (UnitPhoto $photo): string => $photo->id, $photos);

            if (count($photoIds) !== count($connus) || array_diff($photoIds, $connus) !== [] || count(array_unique($photoIds)) !== count($photoIds)) {
                throw ErrorCode::UnitPhotosOrderInvalid->problem();
            }

            $parId = [];

            foreach ($photos as $photo) {
                $parId[$photo->id] = $photo;
            }

            foreach ($photoIds as $rang => $id) {
                if ($parId[$id]->position !== $rang + 1) {
                    $parId[$id]->update(['position' => $rang + 1]);
                }
            }
        });
    }
}
