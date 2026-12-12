<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Actions\UnmatchLedgerLines;
use Illuminate\Http\Response;

final class DestroyLedgerMatchController
{
    public function __invoke(string $match, UnmatchLedgerLines $delettrer): Response
    {
        $delettrer->handle($match);

        return response()->noContent();
    }
}
