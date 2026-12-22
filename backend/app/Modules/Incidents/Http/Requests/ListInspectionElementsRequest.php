<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class ListInspectionElementsRequest extends FormRequest
{
    public const int LIMITE_DEFAUT = 50;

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
            'unit_id' => ['nullable', 'uuid'],
            'limit' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function unitId(): ?string
    {
        return $this->filled('unit_id') ? (string) $this->validated('unit_id') : null;
    }

    public function limit(): int
    {
        return $this->integer('limit', self::LIMITE_DEFAUT);
    }
}
