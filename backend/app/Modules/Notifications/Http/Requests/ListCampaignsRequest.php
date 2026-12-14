<?php

declare(strict_types=1);

namespace App\Modules\Notifications\Http\Requests;

use App\Modules\Notifications\Data\CampaignFilters;
use App\Modules\Notifications\Enums\CampaignAudience;
use App\Modules\Notifications\Enums\CampaignStatus;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListCampaignsRequest extends FormRequest
{
    use PaginatesWithCursor;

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
            ...$this->paginationRules(['id' => 'uuid']),
            'status' => ['nullable', Rule::enum(CampaignStatus::class)],
            'search' => ['nullable', 'string', 'max:100'],
            'building' => ['nullable', 'uuid'],
            'period' => ['nullable', Rule::in(['all', 'month', 'quarter', 'year'])],
            'audience' => ['nullable', Rule::enum(CampaignAudience::class)],
            'search_in' => ['nullable', Rule::in(['all', 'subject', 'body'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000', 'prohibits:cursor'],
            'sort' => ['nullable', Rule::in(['subject', 'status']), 'prohibits:cursor'],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
        ];
    }

    public function toData(): CampaignFilters
    {
        $recherche = trim((string) $this->string('search'));
        $periode = (string) $this->string('period', 'all');
        $dans = (string) $this->string('search_in');
        $tri = (string) $this->string('sort');
        $tri = in_array($tri, ['subject', 'status'], true) ? $tri : null;

        return new CampaignFilters(
            $this->filled('status') ? CampaignStatus::from((string) $this->string('status')) : null,
            $recherche === '' ? null : $recherche,
            $this->filled('building') ? (string) $this->string('building') : null,
            in_array($periode, ['month', 'quarter', 'year'], true) ? $periode : 'all',
            $this->filled('audience') ? CampaignAudience::from((string) $this->string('audience')) : null,
            in_array($dans, ['all', 'body'], true) ? $dans : 'subject',
            $this->filled('page') ? $this->integer('page') : ($tri === null ? null : 1),
            $tri,
            (string) $this->string('direction') === 'desc',
        );
    }

    public function cursor(): ?string
    {
        return $this->filled('cursor') ? (string) $this->string('cursor') : null;
    }
}
