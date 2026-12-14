<?php

declare(strict_types=1);

namespace App\Modules\Messaging\Http\Requests;

use App\Modules\Messaging\Data\InboxFilters;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListExternalConversationsRequest extends FormRequest
{
    public const array ONGLETS = ['all', 'unread', 'owner', 'tenant'];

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
            'tab' => ['nullable', Rule::in(self::ONGLETS)],
            'q' => ['nullable', 'string', 'max:100'],
            'mandant' => ['nullable', 'uuid'],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(): InboxFilters
    {
        $recherche = trim((string) $this->string('q'));

        return new InboxFilters(
            tab: $this->filled('tab') ? (string) $this->string('tab') : 'all',
            search: $recherche === '' ? null : $recherche,
            mandantPartyId: $this->filled('mandant') ? strtolower((string) $this->string('mandant')) : null,
            page: $this->integer('page', 1),
            perPage: $this->integer('per_page', 25),
        );
    }
}
