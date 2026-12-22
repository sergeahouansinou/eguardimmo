<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class SendInspectionReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return ['email' => ['required', 'string', 'email:rfc', 'max:254']];
    }

    public function address(): string
    {
        return (string) $this->validated('email');
    }
}
