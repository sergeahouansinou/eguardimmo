<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Data\ContractFilters;
use App\Modules\Maintenance\Enums\ContractStatus;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListContractsRequest extends FormRequest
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
            'status' => ['nullable', Rule::enum(ContractStatus::class)],
            'supplier_id' => ['nullable', 'uuid'],
            'q' => ['nullable', 'string', 'max:100'],
        ];
    }

    public function toFilters(): ContractFilters
    {
        $terme = $this->filled('q') ? trim((string) $this->validated('q')) : '';

        return new ContractFilters(
            $this->filled('status') ? ContractStatus::from((string) $this->validated('status')) : null,
            $this->filled('supplier_id') ? (string) $this->validated('supplier_id') : null,
            $terme === '' ? null : $terme,
            $this->filled('cursor') ? (string) $this->validated('cursor') : null,
            $this->perPage(),
        );
    }
}
