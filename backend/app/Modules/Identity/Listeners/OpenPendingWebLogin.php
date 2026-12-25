<?php

declare(strict_types=1);

namespace App\Modules\Identity\Listeners;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\PendingWebChallenge;
use Illuminate\Http\Request;
use Laravel\Fortify\Events\TwoFactorAuthenticationChallenged;

final readonly class OpenPendingWebLogin
{
    public function __construct(private Request $request) {}

    public function handle(TwoFactorAuthenticationChallenged $evenement): void
    {
        $user = data_get($evenement, 'user');

        if ($user instanceof User && $this->request->hasSession()) {
            PendingWebChallenge::open($this->request->session(), $user);
        }
    }
}
