<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Requests;

use App\Modules\Inspections\Enums\CatalogKind;
use Illuminate\Foundation\Http\FormRequest;

final class UpdateCatalogEntryRequest extends FormRequest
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
            'name' => ['sometimes', 'string', 'min:1', 'max:80', 'regex:/^[^\p{Cc}]+$/u'],
            'floor' => $this->route('kind') === CatalogKind::Type->value ? ['prohibited'] : ['sometimes', 'integer', 'between:-5,60'],
        ];
    }

    /**
     * @return array{name?: string, floor?: int}
     */
    public function changes(): array
    {
        $changements = [];

        if ($this->has('name')) {
            $changements['name'] = (string) $this->validated('name');
        }

        if ($this->has('floor')) {
            $changements['floor'] = (int) $this->validated('floor');
        }

        return $changements;
    }
}
