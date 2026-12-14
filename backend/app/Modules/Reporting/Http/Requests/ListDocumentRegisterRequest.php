<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Documents\Enums\LibraryKind;
use App\Modules\Documents\Enums\SubjectType;
use App\Modules\Reporting\Data\DocumentRegisterFilters;
use App\Modules\Reporting\Queries\Registers\DocumentRegister;
use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListDocumentRegisterRequest extends FormRequest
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
            ...$this->windowRules(DocumentRegister::SORTS),
            'search_in' => ['nullable', Rule::in(DocumentRegister::SEARCH_FIELDS)],
            'view' => ['nullable', Rule::in(DocumentRegister::VIEWS)],
            'kind' => ['nullable', Rule::enum(LibraryKind::class)],
            'subject_type' => ['nullable', Rule::in(SubjectType::values()), 'required_with:subject_id'],
            'subject_id' => ['nullable', 'uuid', 'required_with:subject_type'],
            'filed_from' => ['nullable', 'date_format:Y-m-d'],
            'filed_to' => ['nullable', 'date_format:Y-m-d'],
            'sharing' => ['nullable', Rule::in(DocumentRegister::SHARINGS)],
        ];
    }

    public function filters(): DocumentRegisterFilters
    {
        $this->validated();
        $tri = $this->text('sort') ?? 'filed_on';

        return new DocumentRegisterFilters(
            search: $this->text('q'),
            searchIn: $this->text('search_in') ?? 'all',
            view: $this->text('view') ?? 'active',
            kind: $this->text('kind'),
            subjectType: $this->text('subject_type'),
            subjectId: $this->text('subject_id'),
            filedFrom: $this->text('filed_from'),
            filedTo: $this->text('filed_to'),
            sharing: $this->text('sharing'),
            sort: $tri,
            descending: ($this->text('direction') ?? ($tri === 'filed_on' ? 'desc' : 'asc')) === 'desc',
            page: $this->pageNumber(),
            perPage: $this->perPage(),
        );
    }
}
