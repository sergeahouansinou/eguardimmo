<?php

declare(strict_types=1);

namespace App\Modules\Properties\Http\Requests;

use App\Modules\Properties\Support\UnitPhotoRules;
use Illuminate\Foundation\Http\FormRequest;

final class ReorderUnitPhotosRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'photo_ids' => ['required', 'array', 'min:1', 'max:'.UnitPhotoRules::MAX_PER_UNIT],
            'photo_ids.*' => ['required', 'uuid', 'distinct'],
        ];
    }

    /**
     * @return list<string>
     */
    public function photoIds(): array
    {
        return array_values(array_map(strval(...), (array) $this->validated('photo_ids')));
    }
}
