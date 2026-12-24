<?php

declare(strict_types=1);

namespace App\Modules\Parties\Http\Controllers\Account;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Actions\DismissReceivedInvitation;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DismissReceivedInvitationController
{
    public function __invoke(Request $request, string $invitation, DismissReceivedInvitation $masquer): Response
    {
        /** @var User $user */
        $user = $request->user();
        $masquer->handle($user, $invitation);

        return new Response(status: 204);
    }
}
