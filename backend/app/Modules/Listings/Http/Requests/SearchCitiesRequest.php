<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class SearchCitiesRequest extends FormRequest
{
    public const int LIMITE = 20;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return ['q' => ['required', 'string', 'min:2', 'max:80']];
    }

    public function term(): string
    {
        return trim((string) $this->validated('q'));
    }
}
