<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\User;
use Illuminate\Contracts\Session\Session;
use Illuminate\Validation\ValidationException;

/**
 * Connexion web en attente du second facteur (`login.id`), ouverte par le mot de passe (Fortify) ou par le retour Google/Apple.
 */
final class PendingWebChallenge
{
    public const CLE = 'identity.pending_login';

    public const DUREE_MAX_SECONDES = 1800;

    public static function open(Session $session, User $user): void
    {
        $session->put(self::CLE, [
            'user_id' => $user->id,
            'empreinte' => PasswordFingerprint::of($user),
            'expire' => now()->getTimestamp() + self::DUREE_MAX_SECONDES,
        ]);
    }

    public static function user(Session $session, bool $verrouiller = false): User
    {
        $id = $session->get('login.id');
        $attente = $session->get(self::CLE);
        $user = is_string($id) ? User::query()->when($verrouiller, fn ($requete) => $requete->lockForUpdate())->find($id) : null;

        if ($user === null || ! $user->hasConfirmedTwoFactor() || ! is_array($attente)
            || ($attente['user_id'] ?? null) !== $user->id
            || ! is_int($attente['expire'] ?? null) || $attente['expire'] <= now()->getTimestamp()
            || ! is_string($attente['empreinte'] ?? null) || ! hash_equals($attente['empreinte'], PasswordFingerprint::of($user))) {
            self::close($session);

            throw ValidationException::withMessages(['challenge' => ['Connexion expirée. Reconnectez-vous.']]);
        }

        if ($user->isSuspended()) {
            self::close($session);

            throw ErrorCode::AccountSuspended->problem();
        }

        return $user;
    }

    public static function close(Session $session): void
    {
        $session->forget(['login.id', 'login.remember', self::CLE]);
    }
}
