<?php

declare(strict_types=1);

namespace App\Modules\Parties\Http\Controllers\Account;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Actions\AcceptReceivedInvitation;
use App\Modules\Parties\Http\Requests\AcceptReceivedInvitationRequest;
use Illuminate\Http\JsonResponse;

final class AcceptReceivedInvitationController
{
    public function __invoke(AcceptReceivedInvitationRequest $request, string $invitation, AcceptReceivedInvitation $accepter): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $code = $request->input('code');
        $resultat = $accepter->handle($user, $invitation, $request->boolean('consent'), is_string($code) ? $code : null);

        return new JsonResponse(['data' => [
            'kind' => $resultat->kind->value,
            'organization_id' => $resultat->organizationId,
            'role' => $resultat->role,
        ]]);
    }
}
