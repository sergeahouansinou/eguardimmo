<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Data\ContactRegisterFilters;
use App\Modules\Reporting\Queries\Registers\ContactRegister;
use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListContactRegisterRequest extends FormRequest
{
    use ReadsListWindow;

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
            ...$this->windowRules(ContactRegister::SORTS),
            'search_in' => ['nullable', Rule::in(ContactRegister::SEARCH_FIELDS)],
            'scope' => ['nullable', Rule::in(ContactRegister::SCOPES)],
            'view' => ['nullable', Rule::in(ContactRegister::VIEWS)],
            'status' => ['nullable', Rule::in(ContactRegister::STATUSES)],
            'category' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
            'profession' => ['nullable', 'string', 'max:120'],
        ];
    }

    public function filters(): ContactRegisterFilters
    {
        $this->validated();

        return new ContactRegisterFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            scope: $this->text('scope') ?? 'directory',
            view: $this->text('view') ?? 'all',
            status: $this->text('status') ?? 'active',
            categoryId: $this->text('category'),
            propertyId: $this->text('property'),
            profession: $this->text('profession'),
            sort: $this->text('sort') ?? 'name',
            descending: $this->text('direction') === 'desc',
            page: $this->pageNumber(),
            perPage: $this->perPage(),
        );
    }
}
