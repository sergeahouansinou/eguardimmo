<?php

declare(strict_types=1);

namespace App\Modules\Messaging\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Messaging\Http\Requests\ListExternalConversationsRequest;
use App\Modules\Messaging\Support\UnifiedInbox;
use Illuminate\Http\JsonResponse;

final class ListExternalConversationsController
{
    public function __invoke(ListExternalConversationsRequest $request, UnifiedInbox $boite): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return $boite->list($user, $request->filters());
    }
}
