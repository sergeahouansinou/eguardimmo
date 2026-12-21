<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\ListingPhotoData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingPhoto;
use App\Modules\Listings\Support\ListingPhotoGate;
use App\Modules\Listings\Support\ListingPhotoImage;
use App\Modules\Listings\Support\ListingPhotoRules;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

final readonly class AddListingPhoto
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * Fichier réencodé sous un nom régénéré, sur le disque privé ; la limite se vérifie sous le verrou de l'annonce pour que deux dépôts
     * simultanés ne la dépassent pas. Le fichier est retiré si l'enregistrement échoue.
     */
    public function handle(Listing $annonce, string $chemin): ListingPhotoData
    {
        $this->assertRoom($annonce);

        $contenu = ListingPhotoGate::run(fn (): string => ListingPhotoImage::normalize($chemin));
        $fichier = (string) Str::uuid7();
        $disque = Storage::disk(ListingPhotoRules::DISK);
        $disque->put($fichier, $contenu);

        try {
            $photo = DB::transaction(function () use ($annonce, $fichier): ListingPhoto {
                Listing::query()->whereKey($annonce->id)->lockForUpdate()->firstOrFail();

                $existantes = ListingPhoto::query()->where('listing_id', $annonce->id);

                if ($existantes->count() >= ListingPhotoRules::MAX_PER_LISTING) {
                    throw ErrorCode::PhotoLimitReached->problem();
                }

                $photo = ListingPhoto::query()->create([
                    'listing_id' => $annonce->id,
                    'path' => $fichier,
                    'position' => (int) $existantes->max('position') + 1,
                ]);
                $this->audit->handle('listings.photo.added', subject: $annonce, metadata: ['photo_id' => $photo->id, 'position' => $photo->position]);

                return $photo;
            });
        } catch (Throwable $erreur) {
            $disque->delete($fichier);

            throw $erreur;
        }

        return new ListingPhotoData($photo->id, $annonce->public_ref, $photo->position);
    }

    /**
     * Refus rapide avant tout décodage ; le contrôle sous verrou de l'annonce reste celui qui fait foi.
     */
    private function assertRoom(Listing $annonce): void
    {
        if (ListingPhoto::query()->where('listing_id', $annonce->id)->count() >= ListingPhotoRules::MAX_PER_LISTING) {
            throw ErrorCode::PhotoLimitReached->problem();
        }
    }
}
