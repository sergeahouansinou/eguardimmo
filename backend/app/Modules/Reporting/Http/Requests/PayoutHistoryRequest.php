<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;

final class PayoutHistoryRequest extends FormRequest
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
        return [...$this->paginationRules(['id' => 'uuid']), 'mandant' => ['nullable', 'uuid']];
    }

    public function mandant(): ?string
    {
        $mandant = $this->validated('mandant');

        return is_string($mandant) ? $mandant : null;
    }

    public function cursorValue(): ?string
    {
        $curseur = $this->validated('cursor');

        return is_string($curseur) ? $curseur : null;
    }
}
