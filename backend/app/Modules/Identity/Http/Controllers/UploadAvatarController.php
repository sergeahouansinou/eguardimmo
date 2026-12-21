<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\ReplaceAvatar;
use App\Modules\Identity\Http\Requests\UploadAvatarRequest;
use App\Modules\Identity\Http\Resources\UserResource;
use App\Modules\Identity\Models\User;

final class UploadAvatarController
{
    public function __invoke(UploadAvatarRequest $request, ReplaceAvatar $action): UserResource
    {
        /** @var User $user */
        $user = $request->user();

        return new UserResource($action->handle($user, (string) $request->avatar()->getRealPath()));
    }
}
