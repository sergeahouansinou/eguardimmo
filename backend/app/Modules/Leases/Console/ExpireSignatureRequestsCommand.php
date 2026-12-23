<?php

declare(strict_types=1);

namespace App\Modules\Leases\Console;

use App\Modules\Leases\Actions\ExpireSignatureRequests;
use Carbon\CarbonImmutable;
use Illuminate\Console\Command;

final class ExpireSignatureRequestsCommand extends Command
{
    protected $signature = 'leases:expire-signature-requests';

    protected $description = 'Clôt les demandes de signature de bail dont la validité est échue';

    public function handle(ExpireSignatureRequests $expirer): int
    {
        $this->info($expirer->handle(CarbonImmutable::now()).' demande(s) de signature expirée(s).');

        return self::SUCCESS;
    }
}
