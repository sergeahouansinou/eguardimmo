<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\StoredPhotoData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Support\ListingPhotoRules;
use finfo;
use Illuminate\Support\Facades\Storage;
use Throwable;

/**
 * Image d'une annonce publiée seulement ; le type est relu sur le contenu, jamais déduit d'un nom.
 */
final readonly class PublicListingPhotos
{
    public function __construct(
        private PublicListings $annonces,
        private ListingPhotos $photos,
    ) {}

    public function file(string $ref, string $photoId): StoredPhotoData
    {
        $photo = $this->photos->find($this->annonces->published($ref), $photoId);
        $disque = Storage::disk(ListingPhotoRules::DISK);

        try {
            $contenu = $disque->exists($photo->path) ? $disque->get($photo->path) : null;
        } catch (Throwable $erreur) {
            report($erreur);
            $contenu = null;
        }

        $type = is_string($contenu) ? (new finfo(FILEINFO_MIME_TYPE))->buffer($contenu) : false;

        if (! is_string($contenu) || ! is_string($type) || ! in_array($type, ListingPhotoRules::TYPES, true)) {
            throw ErrorCode::PhotoNotFound->problem();
        }

        return new StoredPhotoData($contenu, $type);
    }
}
