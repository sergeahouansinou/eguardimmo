<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\AgencyFilters;
use App\Modules\Listings\Support\AgencyCursor;
use App\Modules\Listings\Support\PlainText;
use Illuminate\Foundation\Http\FormRequest;

final class ListAgenciesRequest extends FormRequest
{
    private const int PAR_PAGE_MAX = 24;

    private const int PAR_PAGE = 12;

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
            'q' => [...PlainText::line(80), 'min:2'],
            'zone' => ['nullable', 'string', 'max:80', 'regex:/^[a-z0-9-]+$/'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:'.self::PAR_PAGE_MAX],
            'after' => ['nullable', 'string', 'max:400', fn (string $attribut, mixed $valeur, callable $echec) => is_string($valeur) && AgencyCursor::decode($valeur) !== null ? null : $echec('Curseur invalide.')],
        ];
    }

    public function filters(): AgencyFilters
    {
        $terme = $this->filled('q') ? trim((string) $this->validated('q')) : null;

        return new AgencyFilters(
            $terme === '' ? null : $terme,
            $this->filled('zone') ? (string) $this->validated('zone') : null,
            $this->filled('per_page') ? (int) $this->validated('per_page') : self::PAR_PAGE,
            $this->filled('after') ? (string) $this->validated('after') : null,
        );
    }
}
