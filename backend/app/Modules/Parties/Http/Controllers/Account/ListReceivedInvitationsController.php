<?php

declare(strict_types=1);

namespace App\Modules\Parties\Http\Controllers\Account;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Http\Resources\ReceivedInvitationResource;
use App\Modules\Parties\Queries\ReceivedInvitations;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListReceivedInvitationsController
{
    public function __invoke(Request $request, ReceivedInvitations $invitations): AnonymousResourceCollection
    {
        /** @var User $user */
        $user = $request->user();

        return ReceivedInvitationResource::collection($invitations->listFor($user))
            ->additional(['meta' => ['two_factor_enabled' => $user->hasConfirmedTwoFactor()]]);
    }
}
