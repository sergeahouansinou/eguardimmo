<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Requests;

use App\Modules\Organizations\Enums\SavedViewScreen;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListSavedViewsRequest extends FormRequest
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
        return ['screen' => ['required', Rule::enum(SavedViewScreen::class)]];
    }

    public function screen(): SavedViewScreen
    {
        return SavedViewScreen::from((string) $this->string('screen'));
    }
}
