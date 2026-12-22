<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\NewVideoData;
use App\Modules\Listings\Support\ListingPhotoRules;
use App\Modules\Listings\Support\PlainText;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;

final class UploadListingVideoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Type lu sur le contenu (jamais sur le nom) ; l'affiche est ensuite réencodée sans EXIF. `duration_seconds` n'est qu'un repli pour les conteneurs sans durée lisible.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'video' => ['bail', 'required', 'file', 'max:'.intdiv(VideoRules::MAX_BYTES, 1024), 'mimetypes:'.implode(',', VideoRules::TYPES)],
            'poster' => [
                'bail',
                'nullable',
                'file',
                'max:'.intdiv(ListingPhotoRules::MAX_BYTES, 1024),
                'mimetypes:'.implode(',', VideoRules::POSTER_TYPES),
                'dimensions:min_width='.ListingPhotoRules::MIN_SIDE.',min_height='.ListingPhotoRules::MIN_SIDE.',max_width='.ListingPhotoRules::MAX_SOURCE_SIDE.',max_height='.ListingPhotoRules::MAX_SOURCE_SIDE,
            ],
            'caption' => PlainText::text(VideoRules::CAPTION_MAX),
            'duration_seconds' => ['nullable', 'integer', 'min:1', 'max:'.VideoRules::MAX_SECONDS],
        ];
    }

    public function toData(): NewVideoData
    {
        /** @var UploadedFile $video */
        $video = $this->file('video');
        $poster = $this->file('poster');
        $legende = is_string($this->input('caption')) ? trim($this->input('caption')) : '';

        return new NewVideoData(
            (string) $video->getRealPath(),
            $poster instanceof UploadedFile ? (string) $poster->getRealPath() : null,
            $legende === '' ? null : $legende,
            $this->filled('duration_seconds') ? (int) $this->validated('duration_seconds') : null,
        );
    }
}
