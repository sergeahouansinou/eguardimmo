<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Console;

use App\Modules\Organizations\Actions\ExpireOwnershipTransfers;
use Illuminate\Console\Command;

final class ExpireOwnershipTransfersCommand extends Command
{
    protected $signature = 'organizations:expire-ownership-transfers';

    protected $description = 'Passe à « expiré » les transferts de propriété restés sans réponse après leur échéance';

    public function handle(ExpireOwnershipTransfers $expirer): int
    {
        $this->info($expirer->handle().' transfert(s) de propriété expiré(s).');

        return self::SUCCESS;
    }
}
