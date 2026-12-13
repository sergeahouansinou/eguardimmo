<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Requests;

use App\Modules\Properties\Support\UnitPhotoRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Http\UploadedFile;

final class AddUnitPhotoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Le type n'est pas jugé ici : l'action le lit sur le contenu et répond `unit_photo_invalid`.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'photo' => ['required', 'file', 'max:'.UnitPhotoRules::MAX_KILOBYTES],
            'caption' => ['nullable', 'string', 'max:'.UnitPhotoRules::CAPTION_LENGTH],
        ];
    }

    public function photo(): UploadedFile
    {
        /** @var UploadedFile $photo */
        $photo = $this->file('photo');

        return $photo;
    }

    public function caption(): ?string
    {
        $legende = $this->validated('caption');

        return is_string($legende) && trim($legende) !== '' ? trim($legende) : null;
    }
}
