<?php

declare(strict_types=1);

namespace App\Shared\Countries;

final readonly class Country
{
    /**
     * @param  non-empty-string  $currency
     */
    public function __construct(
        public string $code,
        public string $nameFr,
        public string $nameEn,
        public string $currency,
        public string $timezone,
        public string $dialingCode,
        public bool $trunkZero = false,
    ) {}

    /**
     * @return array{fr: string, en: string}
     */
    public function labels(): array
    {
        return ['fr' => $this->nameFr, 'en' => $this->nameEn];
    }
}
