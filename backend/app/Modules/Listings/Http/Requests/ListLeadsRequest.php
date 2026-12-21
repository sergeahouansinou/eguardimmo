<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Enums\LeadStatus;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListLeadsRequest extends FormRequest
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
            'status' => ['nullable', Rule::enum(LeadStatus::class)],
            'listing_id' => ['nullable', 'uuid'],
        ];
    }

    public function status(): ?LeadStatus
    {
        return $this->filled('status') ? LeadStatus::from((string) $this->validated('status')) : null;
    }

    public function listingId(): ?string
    {
        return $this->filled('listing_id') ? (string) $this->validated('listing_id') : null;
    }

    public function cursorValue(): ?string
    {
        return $this->filled('cursor') ? (string) $this->validated('cursor') : null;
    }
}
