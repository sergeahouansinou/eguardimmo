<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Actions;

use App\Modules\Accounting\Data\ExportFileData;
use App\Modules\Accounting\Enums\ExportFormat;
use App\Modules\Accounting\Queries\Balances;
use App\Modules\Accounting\Support\ExportDelivery;
use App\Modules\Accounting\Support\Exports\LeaseStatementDocument;
use Carbon\CarbonImmutable;
use Money\Currency;

final readonly class ExportLeaseStatement
{
    public function __construct(
        private Balances $soldes,
        private ExportDelivery $livraison,
    ) {}

    public function handle(string $leaseId, Currency $currency, CarbonImmutable $from, CarbonImmutable $to, ExportFormat $format): ExportFileData
    {
        $this->livraison->assertPeriod($format, $from, $to);

        $situation = $this->soldes->statement($leaseId, $currency, $from, $to, ExportDelivery::maxRows());

        return $this->livraison->deliver(LeaseStatementDocument::build($situation), $format, 'lease_statement', 'situation-bail', $from, $to, ['lease_id' => $leaseId]);
    }
}
