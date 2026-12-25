<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RequestWebEmailCode;
use App\Modules\Identity\Actions\VerifySecondFactorEmailCode;
use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Http\Requests\WebEmailCodeRequest;
use App\Modules\Identity\Support\PendingWebChallenge;
use Illuminate\Contracts\Auth\StatefulGuard;
use Illuminate\Validation\ValidationException;
use Laravel\Fortify\Contracts\TwoFactorLoginResponse;

final class VerifyWebEmailCodeController
{
    public function __invoke(WebEmailCodeRequest $request, VerifySecondFactorEmailCode $verification, StatefulGuard $garde): TwoFactorLoginResponse
    {
        $session = $request->session();
        $user = PendingWebChallenge::user($session);
        $liaison = $session->get(RequestWebEmailCode::CLE_LIAISON);

        if (! $verification->handle($user, LoginChannel::Web, is_string($liaison) ? $liaison : '', (string) $request->string('email_code'))) {
            throw ValidationException::withMessages(['email_code' => ['Code invalide ou expiré.']]);
        }

        $seSouvenir = (bool) $session->get('login.remember', false);
        PendingWebChallenge::close($session);
        $session->forget(RequestWebEmailCode::CLE_LIAISON);
        $garde->login($user, $seSouvenir);
        $session->regenerate();

        return app(TwoFactorLoginResponse::class);
    }
}
