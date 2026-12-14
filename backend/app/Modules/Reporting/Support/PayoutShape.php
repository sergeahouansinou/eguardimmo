<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use App\Modules\OwnerFunds\Data\MandantPayoutData;

final class PayoutShape
{
    /**
     * @return array<string, mixed>
     */
    public static function of(MandantPayoutData $reversement): array
    {
        return [
            'id' => $reversement->id,
            'batch' => ['id' => $reversement->batchId, 'number' => $reversement->batchNumber],
            'status' => $reversement->status,
            'execution_on' => $reversement->executionOn,
            'executed_on' => $reversement->executedOn,
            'net' => Amount::of($reversement->net),
            'fees_settled' => Amount::of($reversement->feesSettled),
            'bank_last4' => $reversement->bankLast4,
        ];
    }
}
