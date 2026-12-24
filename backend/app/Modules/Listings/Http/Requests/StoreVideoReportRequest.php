<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\NewVideoReportData;
use App\Modules\Listings\Enums\VideoReportReason;
use App\Modules\Listings\Support\PlainText;
use App\Modules\Listings\Support\VideoRules;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StoreVideoReportRequest extends FormRequest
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
            'reason' => ['required', Rule::enum(VideoReportReason::class)],
            'details' => PlainText::text(VideoRules::DETAILS_MAX),
        ];
    }

    public function toData(): NewVideoReportData
    {
        $details = is_string($this->input('details')) ? trim($this->input('details')) : '';

        return new NewVideoReportData(VideoReportReason::from((string) $this->validated('reason')), $details === '' ? null : $details);
    }
}
