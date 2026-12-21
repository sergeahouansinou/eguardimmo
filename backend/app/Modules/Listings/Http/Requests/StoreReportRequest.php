<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\NewReportData;
use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportTarget;
use App\Modules\Listings\Support\PlainText;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class StoreReportRequest extends FormRequest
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
        return [
            'target' => ['required', Rule::enum(ReportTarget::class)],
            'reason' => ['required', Rule::enum(ReportReason::class)],
            'details' => PlainText::text(1000),
        ];
    }

    /**
     * @return list<callable(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validateur): void {
            if ($this->input('reason') === ReportReason::Other->value && $this->details() === null && ! $validateur->errors()->has('details')) {
                $validateur->errors()->add('details', 'Précisez le motif du signalement.');
            }
        }];
    }

    public function toData(): NewReportData
    {
        return new NewReportData(
            ReportTarget::from((string) $this->validated('target')),
            ReportReason::from((string) $this->validated('reason')),
            $this->details(),
        );
    }

    private function details(): ?string
    {
        $details = is_string($this->input('details')) ? trim($this->input('details')) : '';

        return $details === '' ? null : $details;
    }
}
