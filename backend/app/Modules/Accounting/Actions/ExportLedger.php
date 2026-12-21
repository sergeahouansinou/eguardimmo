<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Actions;

use App\Modules\Accounting\Data\ExportFileData;
use App\Modules\Accounting\Enums\ExportFormat;
use App\Modules\Accounting\Queries\AccountLedger;
use App\Modules\Accounting\Support\ExportDelivery;
use App\Modules\Accounting\Support\Exports\LedgerDocument;
use Carbon\CarbonImmutable;
use Money\Currency;

final readonly class ExportLedger
{
    public function __construct(
        private AccountLedger $livre,
        private ExportDelivery $livraison,
    ) {}

    public function handle(string $accountId, Currency $currency, CarbonImmutable $from, CarbonImmutable $to, ?string $partyId, ExportFormat $format): ExportFileData
    {
        $this->livraison->assertPeriod($format, $from, $to);

        $donnees = $this->livre->of($accountId, $currency, $from, $to, $partyId, ExportDelivery::maxRows());

        return $this->livraison->deliver(LedgerDocument::build($donnees), $format, 'ledger', 'grand-livre', $from, $to, ['account_id' => $accountId, 'party_id' => $partyId]);
    }
}
