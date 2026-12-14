<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\Lettering;
use App\Modules\Accounting\Enums\LineOrder;
use App\Modules\Accounting\Enums\LineSearchField;
use App\Modules\Accounting\Enums\Side;
use Carbon\CarbonImmutable;

final readonly class LineFilters
{
    /**
     * @param  non-empty-string  $currency
     * @param  list<Journal>  $journals
     */
    public function __construct(
        public string $currency,
        public LineOrder $order = LineOrder::Date,
        public ?string $accountId = null,
        public ?string $partyId = null,
        public ?string $leaseId = null,
        public ?CarbonImmutable $from = null,
        public ?CarbonImmutable $to = null,
        public array $journals = [],
        public Lettering $lettering = Lettering::All,
        public ?Side $side = null,
        public ?int $amountMin = null,
        public ?int $amountMax = null,
        public ?string $search = null,
        public LineSearchField $searchField = LineSearchField::All,
        public bool $debtorsOnly = false,
        public bool $thirdPartyOnly = false,
        public int $page = 1,
        public int $perPage = 25,
    ) {}

    public function withAccount(string $accountId): self
    {
        return new self(...[...get_object_vars($this), 'accountId' => $accountId]);
    }
}
