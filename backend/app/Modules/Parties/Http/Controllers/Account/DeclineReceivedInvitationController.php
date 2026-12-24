<?php

declare(strict_types=1);

namespace App\Modules\Parties\Http\Controllers\Account;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Actions\DeclineReceivedInvitation;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DeclineReceivedInvitationController
{
    public function __invoke(Request $request, string $invitation, DeclineReceivedInvitation $refuser): Response
    {
        /** @var User $user */
        $user = $request->user();
        $refuser->handle($user, $invitation);

        return new Response(status: 204);
    }
}
