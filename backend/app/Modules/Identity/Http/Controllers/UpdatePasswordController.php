<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\ChangeAccountPassword;
use App\Modules\Identity\Http\Requests\UpdatePasswordRequest;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Illuminate\Http\Response;

final class UpdatePasswordController
{
    public function __invoke(UpdatePasswordRequest $request, ChangeAccountPassword $action): Response
    {
        /** @var User $user */
        $user = $request->user();
        $jeton = $user->currentAccessToken();

        $action->handle(
            $user,
            $request->currentPassword(),
            $request->newPassword(),
            $request->hasSession() ? $request->session()->getId() : null,
            $jeton instanceof PersonalAccessToken ? (string) $jeton->id : null,
        );

        return response()->noContent();
    }
}
