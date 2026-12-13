<?php

declare(strict_types=1);

namespace App\Modules\Properties\Actions;

use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\Data\FileSource;
use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Properties\Enums\ErrorCode;
use App\Modules\Properties\Models\Unit;
use App\Modules\Properties\Models\UnitPhoto;
use App\Modules\Properties\Queries\Units;
use App\Modules\Properties\Support\UnitPhotoRules;
use Carbon\CarbonImmutable;
use finfo;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final readonly class AddUnitPhoto
{
    public function __construct(
        private Units $units,
        private DocumentStore $documents,
    ) {}

    /**
     * Le type est lu sur le contenu ; Documents réencode l'image (sans EXIF ni GPS), renomme le fichier et le garde sur son disque privé.
     * Une photo n'a pas de conservation légale : la date du jour la rend purgeable dès sa suppression.
     * La première photo d'un lot en devient la couverture.
     */
    public function handle(Unit $unit, UploadedFile $fichier, ?string $caption): UnitPhoto
    {
        $chemin = $fichier->getRealPath();
        $type = $chemin === false ? null : (new finfo(FILEINFO_MIME_TYPE))->file($chemin);

        if ($chemin === false || ! is_string($type) || ! in_array($type, UnitPhotoRules::TYPES, true)) {
            throw ErrorCode::UnitPhotoInvalid->problem();
        }

        return DB::transaction(function () use ($unit, $fichier, $chemin, $caption): UnitPhoto {
            $lot = $this->units->locked($unit->id);
            $existantes = UnitPhoto::query()->where('unit_id', $lot->id);
            $total = $existantes->count();

            if ($total >= UnitPhotoRules::MAX_PER_UNIT) {
                throw ErrorCode::UnitPhotosLimit->problem();
            }

            $stocke = $this->documents->store(
                FileSource::path($chemin),
                Str::limit(basename($fichier->getClientOriginalName()), 120, ''),
                FileCategory::Supporting,
                new DocumentSubject('unit', $lot->id),
                CarbonImmutable::today(),
            );

            return UnitPhoto::query()->create([
                'unit_id' => $lot->id,
                'stored_file_id' => $stocke->id,
                'position' => (int) $existantes->max('position') + 1,
                'is_cover' => $total === 0,
                'caption' => $caption,
            ]);
        });
    }
}
