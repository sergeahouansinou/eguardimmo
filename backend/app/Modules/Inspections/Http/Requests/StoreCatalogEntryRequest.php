<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Requests;

use App\Modules\Inspections\Enums\CatalogKind;
use Illuminate\Foundation\Http\FormRequest;

final class StoreCatalogEntryRequest extends FormRequest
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
            'name' => ['required', 'string', 'min:1', 'max:80', 'regex:/^[^\p{Cc}]+$/u'],
            'floor' => $this->route('kind') === CatalogKind::Type->value ? ['prohibited'] : ['sometimes', 'integer', 'between:-5,60'],
        ];
    }

    public function name(): string
    {
        return (string) $this->validated('name');
    }

    public function floor(): ?int
    {
        return $this->has('floor') ? (int) $this->validated('floor') : null;
    }
}
