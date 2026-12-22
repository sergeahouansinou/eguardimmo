<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Concerns;

use App\Modules\Maintenance\Data\ContractInputData;
use App\Modules\Maintenance\Enums\ContractFrequency;
use Carbon\CarbonImmutable;
use Illuminate\Validation\Rule;

trait ContractInput
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function contractRules(): array
    {
        return [
            'title' => ['required', 'string', 'min:1', 'max:160'],
            'description' => ['nullable', 'string', 'max:1000'],
            'property_id' => ['nullable', 'uuid'],
            'amount_minor' => ['required', 'integer', 'min:1', 'max:99999999999'],
            'frequency' => ['required', Rule::enum(ContractFrequency::class)],
            'starts_on' => ['required', 'date_format:Y-m-d'],
            'ends_on' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:starts_on'],
            'auto_renew' => ['nullable', 'boolean'],
            'renewal_notice_days' => ['nullable', 'integer', 'min:0', 'max:365'],
            'contact_name' => ['nullable', 'string', 'max:120'],
        ];
    }

    public function toData(): ContractInputData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new ContractInputData(
            trim((string) $v['title']),
            isset($v['description']) ? trim((string) $v['description']) : null,
            isset($v['property_id']) ? (string) $v['property_id'] : null,
            (int) $v['amount_minor'],
            ContractFrequency::from((string) $v['frequency']),
            CarbonImmutable::parse((string) $v['starts_on']),
            isset($v['ends_on']) ? CarbonImmutable::parse((string) $v['ends_on']) : null,
            (bool) ($v['auto_renew'] ?? false),
            isset($v['renewal_notice_days']) ? (int) $v['renewal_notice_days'] : null,
            isset($v['contact_name']) ? trim((string) $v['contact_name']) : null,
        );
    }
}
