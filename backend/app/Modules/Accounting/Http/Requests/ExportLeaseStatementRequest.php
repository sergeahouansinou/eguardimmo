<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use App\Modules\Accounting\Http\Support\ReadsExportParameters;
use Illuminate\Foundation\Http\FormRequest;

final class ExportLeaseStatementRequest extends FormRequest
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
        return $this->exportRules();
    }
}
