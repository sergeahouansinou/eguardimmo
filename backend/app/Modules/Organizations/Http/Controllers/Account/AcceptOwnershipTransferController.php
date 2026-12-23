<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Account;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Actions\AcceptOwnershipTransfer;
use App\Modules\Organizations\Http\Requests\AcceptOwnershipTransferRequest;
use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use App\Shared\Http\ConsoleRelay;

final class AcceptOwnershipTransferController
{
    public function __invoke(AcceptOwnershipTransferRequest $request, string $transfer, AcceptOwnershipTransfer $accepter, OwnershipTransfers $transferts): OwnershipTransferResource
    {
        /** @var User $user */
        $user = $request->user();

        $accepte = $accepter->handle($user, $transfer, (string) $request->string('password'), ConsoleRelay::ipClient($request));

        return new OwnershipTransferResource($transferts->data([$accepte])[0]);
    }
}
