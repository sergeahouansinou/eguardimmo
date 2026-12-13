<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Requests;

use App\Modules\Properties\Data\UnitPhotoChangesData;
use App\Modules\Properties\Support\UnitPhotoRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class UpdateUnitPhotoRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * `is_cover` n'accepte que `true` : un lot a toujours une couverture, elle change en en désignant une autre.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'caption' => ['sometimes', 'nullable', 'string', 'max:'.UnitPhotoRules::CAPTION_LENGTH],
            'is_cover' => ['sometimes', 'boolean', 'accepted'],
        ];
    }

    /**
     * @return list<callable(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validateur): void {
            if (! $this->has('caption') && ! $this->has('is_cover')) {
                $validateur->errors()->add('caption', 'Indiquez une légende ou la couverture.');
            }
        }];
    }

    public function toData(): UnitPhotoChangesData
    {
        $legende = $this->validated('caption');

        return new UnitPhotoChangesData(
            setsCaption: $this->has('caption'),
            caption: is_string($legende) && trim($legende) !== '' ? trim($legende) : null,
            makesCover: $this->boolean('is_cover'),
        );
    }
}
