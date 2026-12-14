<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use Carbon\CarbonImmutable;
use Illuminate\Validation\Rule;
use LogicException;
use Money\Currencies\ISOCurrencies;
use Money\Currency;

trait ReadsLedgerCurrency
{
    /**
     * @return list<mixed>
     */
    private function currencyRules(): array
    {
        $devises = array_map(fn (Currency $devise): string => $devise->getCode(), iterator_to_array(new ISOCurrencies));

        return ['required', 'string', Rule::in($devises)];
    }

    /**
     * @return non-empty-string
     */
    public function currencyCode(): string
    {
        $code = (string) $this->string('currency');

        return $code !== '' ? $code : throw new LogicException('Devise non validée.');
    }

    private function day(string $cle): ?CarbonImmutable
    {
        return $this->filled($cle) ? CarbonImmutable::parse((string) $this->string($cle))->startOfDay() : null;
    }

    private function texte(string $cle): ?string
    {
        return $this->filled($cle) ? trim((string) $this->string($cle)) : null;
    }
}
