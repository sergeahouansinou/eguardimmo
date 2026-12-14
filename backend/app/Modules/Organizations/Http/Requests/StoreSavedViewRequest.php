<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Data\NewSavedViewData;
use App\Modules\Organizations\Enums\SavedViewScreen;
use App\Modules\Organizations\Support\SavedViewInput;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StoreSavedViewRequest extends FormRequest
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
            'screen' => ['required', Rule::enum(SavedViewScreen::class)],
            'name' => ['required', ...SavedViewInput::name()],
            'filters' => ['present', 'array', SavedViewInput::filters(fn (): mixed => $this->input('filters'))],
            'is_shared' => ['sometimes', 'boolean'],
        ];
    }

    public function toData(): NewSavedViewData
    {
        /** @var array<string, string|int|bool|list<string|int>|null> $filtres */
        $filtres = $this->input('filters');

        return new NewSavedViewData(
            SavedViewScreen::from((string) $this->string('screen')),
            (string) $this->string('name'),
            $filtres,
            $this->boolean('is_shared'),
        );
    }
}
