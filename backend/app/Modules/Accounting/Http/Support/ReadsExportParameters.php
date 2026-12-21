<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Support;

use App\Modules\Accounting\Enums\ExportFormat;
use Carbon\CarbonImmutable;
use Illuminate\Validation\Rule;
use LogicException;
use Money\Currencies\ISOCurrencies;
use Money\Currency;

trait ReadsExportParameters
{
    /**
     * @return array<string, list<mixed>>
     */
    protected function exportRules(): array
    {
        $devises = array_map(fn (Currency $devise): string => $devise->getCode(), iterator_to_array(new ISOCurrencies));

        return [
            'currency' => ['required', 'string', Rule::in($devises)],
            'from' => ['required', 'date_format:Y-m-d'],
            'to' => ['required', 'date_format:Y-m-d', 'after_or_equal:from'],
            'format' => ['required', 'string', Rule::enum(ExportFormat::class)],
        ];
    }

    public function exportFormat(): ExportFormat
    {
        return ExportFormat::from((string) $this->string('format'));
    }

    public function currency(): Currency
    {
        $code = (string) $this->string('currency');

        return array_find(iterator_to_array(new ISOCurrencies), fn (Currency $devise): bool => $devise->getCode() === $code)
            ?? throw new LogicException('Devise non validée.');
    }

    public function from(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->string('from'))->startOfDay();
    }

    public function to(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->string('to'))->startOfDay();
    }
}
