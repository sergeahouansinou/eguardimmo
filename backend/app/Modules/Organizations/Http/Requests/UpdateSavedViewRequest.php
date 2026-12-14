<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Data\SavedViewChangesData;
use App\Modules\Organizations\Support\SavedViewInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class UpdateSavedViewRequest extends FormRequest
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
            'name' => [Rule::requiredIf(fn (): bool => ! $this->hasAny(['name', 'filters', 'is_shared'])), ...SavedViewInput::name()],
            'filters' => ['sometimes', 'array', SavedViewInput::filters(fn (): mixed => $this->input('filters'))],
            'is_shared' => ['sometimes', 'boolean'],
        ];
    }

    public function toData(): SavedViewChangesData
    {
        /** @var array<string, string|int|bool|list<string|int>|null>|null $filtres */
        $filtres = $this->has('filters') ? $this->input('filters') : null;

        return new SavedViewChangesData(
            $this->has('name') ? (string) $this->string('name') : null,
            $filtres,
            $this->has('is_shared') ? $this->boolean('is_shared') : null,
        );
    }
}
