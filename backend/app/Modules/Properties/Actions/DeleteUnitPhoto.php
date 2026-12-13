<?php

declare(strict_types=1);

namespace App\Modules\Properties\Actions;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Properties\Queries\UnitPhotos;
use App\Modules\Properties\Queries\Units;
use Illuminate\Support\Facades\DB;

final readonly class DeleteUnitPhoto
{
    public function __construct(
        private Units $units,
        private UnitPhotos $photos,
        private DocumentStore $documents,
    ) {}

    /**
     * Les photos restantes sont renumérotées ; si la couverture part, la première restante la remplace.
     * Le fichier est purgé par Documents selon sa durée de conservation, sans purge anticipée.
     */
    public function handle(string $unitId, string $photoId): void
    {
        DB::transaction(function () use ($unitId, $photoId): void {
            $this->units->locked($unitId);
            $photo = $this->photos->get($unitId, $photoId, lock: true);
            $etaitCouverture = $photo->is_cover;
            $fichier = $photo->stored_file_id;

            $photo->delete();
            DB::afterCommit(fn () => $this->documents->purge($fichier));

            foreach ($this->photos->models($unitId, lock: true) as $rang => $restante) {
                $changements = [];

                if ($restante->position !== $rang + 1) {
                    $changements['position'] = $rang + 1;
                }

                if ($etaitCouverture && $rang === 0) {
                    $changements['is_cover'] = true;
                }

                if ($changements !== []) {
                    $restante->update($changements);
                }
            }
        });
    }
}
