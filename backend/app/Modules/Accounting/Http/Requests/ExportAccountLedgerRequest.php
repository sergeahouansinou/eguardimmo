<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use App\Modules\Accounting\Http\Support\ReadsExportParameters;
use Illuminate\Foundation\Http\FormRequest;

final class ExportAccountLedgerRequest extends FormRequest
{
    use ReadsExportParameters;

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
            'account' => ['required', 'uuid'],
            'party' => ['sometimes', 'uuid'],
            ...$this->exportRules(),
        ];
    }

    public function account(): string
    {
        return (string) $this->string('account');
    }

    public function party(): ?string
    {
        return $this->filled('party') ? (string) $this->string('party') : null;
    }
}
