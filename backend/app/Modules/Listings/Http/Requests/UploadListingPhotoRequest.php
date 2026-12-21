<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Support\ListingPhotoRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;

final class UploadListingPhotoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Type lu sur le contenu (jamais sur le nom) ; l'image est ensuite réencodée sans EXIF et réduite à 2048 px.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'photo' => [
                'bail',
                'required',
                'file',
                'max:'.intdiv(ListingPhotoRules::MAX_BYTES, 1024),
                'mimetypes:'.implode(',', ListingPhotoRules::TYPES),
                'dimensions:min_width='.ListingPhotoRules::MIN_SIDE.',min_height='.ListingPhotoRules::MIN_SIDE.',max_width='.ListingPhotoRules::MAX_SOURCE_SIDE.',max_height='.ListingPhotoRules::MAX_SOURCE_SIDE,
            ],
        ];
    }

    public function photo(): UploadedFile
    {
        /** @var UploadedFile $fichier */
        $fichier = $this->file('photo');

        return $fichier;
    }
}
