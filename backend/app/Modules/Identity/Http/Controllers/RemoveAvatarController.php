<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RemoveAvatar;
use App\Modules\Identity\Http\Resources\UserResource;
use App\Modules\Identity\Models\User;
use Illuminate\Http\Request;

final class RemoveAvatarController
{
    public function __invoke(Request $request, RemoveAvatar $action): UserResource
    {
        /** @var User $user */
        $user = $request->user();

        return new UserResource($action->handle($user));
    }
}
