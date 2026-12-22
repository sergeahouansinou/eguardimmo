<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Support\VideoRules;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;

final class ListVideosRequest extends FormRequest
{
    use PaginatesWithCursor;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Le curseur se nomme `after`, comme sur la recherche d'annonces.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        $regles = $this->paginationRules(['id' => 'uuid']);

        return [
            'per_page' => ['nullable', 'integer', 'min:1', 'max:'.VideoRules::FEED_PER_PAGE_MAX],
            'after' => $regles['cursor'],
        ];
    }

    public function limit(): int
    {
        return $this->filled('per_page') ? (int) $this->validated('per_page') : VideoRules::FEED_PER_PAGE;
    }

    public function cursor(): ?string
    {
        return $this->filled('after') ? (string) $this->validated('after') : null;
    }
}
