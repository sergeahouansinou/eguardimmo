<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Console;

use App\Modules\Maintenance\Actions\ExpireContracts;
use Carbon\CarbonImmutable;
use Illuminate\Console\Command;

final class ExpireContractsCommand extends Command
{
    protected $signature = 'maintenance:expire-contracts';

    protected $description = 'Expire les contrats fournisseur échus, ou les reconduit tacitement d\'un an lorsqu\'ils le prévoient';

    public function handle(ExpireContracts $expiration): int
    {
        $bilan = $expiration->handle(CarbonImmutable::today());

        $this->info("{$bilan['expired']} contrat(s) expiré(s), {$bilan['renewed']} reconduit(s).");

        foreach ($bilan['failures'] as $echec) {
            $this->error($echec);
        }

        return $bilan['failures'] === [] ? self::SUCCESS : self::FAILURE;
    }
}
