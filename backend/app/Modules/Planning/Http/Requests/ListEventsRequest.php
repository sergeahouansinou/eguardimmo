<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use App\Modules\Planning\Data\EventFilters;
use App\Modules\Planning\Enums\EventKind;
use App\Modules\Planning\Enums\VisitStatus;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListEventsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Période semi-ouverte [from, to).
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'from' => ['required', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'to' => ['required', 'date_format:Y-m-d', 'after:from', 'before:2100-01-02'],
            'kind' => ['nullable', Rule::enum(EventKind::class)],
            'visit_status' => ['nullable', Rule::enum(VisitStatus::class)],
            'collaborator' => ['nullable', 'string', 'regex:/^(me|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$/i'],
            'property' => ['nullable', 'uuid'],
            'unit' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:100'],
            'search_in' => ['nullable', Rule::in(['all', 'title', 'property', 'person'])],
        ];
    }

    public function from(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->validated('from'), 'UTC');
    }

    public function filters(string $userId): EventFilters
    {
        $collaborateur = $this->filled('collaborator') ? (string) $this->validated('collaborator') : null;

        return new EventFilters(
            kind: $this->filled('kind') ? EventKind::from((string) $this->validated('kind')) : null,
            collaboratorUserId: $collaborateur === 'me' ? $userId : $collaborateur,
            propertyId: $this->filled('property') ? (string) $this->validated('property') : null,
            unitId: $this->filled('unit') ? (string) $this->validated('unit') : null,
            search: $this->filled('q') ? trim((string) $this->validated('q')) : null,
            searchIn: $this->filled('search_in') ? (string) $this->validated('search_in') : 'all',
            visitStatus: $this->filled('visit_status') ? VisitStatus::from((string) $this->validated('visit_status')) : null,
        );
    }

    public function to(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->validated('to'), 'UTC');
    }
}
