<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingPhoto;
use App\Modules\Listings\Support\ListingPhotoRules;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Throwable;

final readonly class RemoveListingPhoto
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * La ligne disparaît d'abord : si l'effacement du fichier échoue ensuite, l'échec est signalé et le fichier orphelin reste à purger.
     */
    public function handle(Listing $annonce, ListingPhoto $photo): void
    {
        DB::transaction(function () use ($annonce, $photo): void {
            $photo->delete();
            $this->audit->handle('listings.photo.removed', subject: $annonce, metadata: ['photo_id' => $photo->id]);
        });

        try {
            Storage::disk(ListingPhotoRules::DISK)->delete($photo->path);
        } catch (Throwable $erreur) {
            report($erreur);
        }
    }
}
