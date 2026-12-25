<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Models\User;
use Illuminate\Contracts\Session\Session;

final readonly class RequestWebEmailCode
{
    public const CLE_LIAISON = 'identity.email_code_binding';

    public function __construct(private SendSecondFactorEmailCode $envoi) {}

    public function handle(User $user, Session $session): void
    {
        $liaison = $session->get(self::CLE_LIAISON);

        if (! is_string($liaison)) {
            $liaison = bin2hex(random_bytes(32));
            $session->put(self::CLE_LIAISON, $liaison);
        }

        $this->envoi->handle($user, LoginChannel::Web, $liaison);
    }
}
