<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\NewLeadData;
use App\Modules\Listings\Enums\LeadSource;
use App\Modules\Listings\Support\PlainText;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StoreLeadRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Ni `organization_id`, ni `status`, ni `user_id`, ni `created_by` : le serveur les fixe.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'listing_id' => ['required', 'uuid'],
            'name' => PlainText::line(120, true),
            'email' => ['required', 'string', 'email', 'max:190'],
            'phone' => PlainText::line(30),
            'source' => ['required', Rule::enum(LeadSource::class)->except(LeadSource::App)],
            'requested_slot' => PlainText::line(120, true),
            'message' => PlainText::text(1000),
        ];
    }

    public function toData(): NewLeadData
    {
        $message = $this->filled('message') ? trim((string) $this->validated('message')) : null;
        $telephone = $this->filled('phone') ? trim((string) $this->validated('phone')) : null;

        return new NewLeadData(
            listingId: (string) $this->validated('listing_id'),
            name: trim((string) $this->validated('name')),
            email: trim((string) $this->validated('email')),
            phone: $telephone === '' ? null : $telephone,
            source: LeadSource::from((string) $this->validated('source')),
            requestedSlot: trim((string) $this->validated('requested_slot')),
            message: $message === '' ? null : $message,
            createdBy: (string) $this->user()?->getAuthIdentifier(),
        );
    }
}
