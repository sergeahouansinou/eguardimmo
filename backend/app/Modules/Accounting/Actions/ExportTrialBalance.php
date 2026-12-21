<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Actions;

use App\Modules\Accounting\Data\ExportFileData;
use App\Modules\Accounting\Enums\ExportFormat;
use App\Modules\Accounting\Queries\AccountOverview;
use App\Modules\Accounting\Support\ExportDelivery;
use App\Modules\Accounting\Support\Exports\TrialBalanceDocument;
use Carbon\CarbonImmutable;
use Money\Currency;

final readonly class ExportTrialBalance
{
    public function __construct(
        private AccountOverview $comptes,
        private ExportDelivery $livraison,
    ) {}

    public function handle(Currency $currency, CarbonImmutable $from, CarbonImmutable $to, ExportFormat $format): ExportFileData
    {
        $this->livraison->assertPeriod($format, $from, $to);

        $document = TrialBalanceDocument::build($this->comptes->all($to, $from), $currency, $from, $to);

        return $this->livraison->deliver($document, $format, 'trial_balance', 'balance', $from, $to);
    }
}
