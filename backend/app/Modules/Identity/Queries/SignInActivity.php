<?php

declare(strict_types=1);

namespace App\Modules\Identity\Queries;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Models\UserDevice;
use App\Shared\Audit\AuditLog;
use App\Shared\Audit\RecordAudit;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;

final readonly class SignInActivity
{
    public const FENETRE_JOURS = 30;

    private const int CACHE_SECONDES = 300;

    public function __construct(private RecordAudit $audit) {}

    /**
     * @return array{failed_attempts: int, last_new_device_at: ?string, password_changed_at: ?string}
     */
    public function of(User $user): array
    {
        $depuis = CarbonImmutable::now()->subDays(self::FENETRE_JOURS);
        // Un mot de passe refusé n'a pas d'auteur au journal : il se retrouve par l'empreinte de l'adresse.
        $motsDePasse = (int) Cache::remember('identity:sign-in-failures:'.$user->id, self::CACHE_SECONDES, fn (): int => AuditLog::query()
            ->where('action', 'auth.login.failed')->where('occurred_at', '>=', $depuis)
            ->where('metadata->email_hmac', $this->audit->fingerprint($user->email))->count());
        $codes = AuditLog::query()->where('actor_user_id', $user->id)->where('occurred_at', '>=', $depuis)
            ->where('action', 'auth.two_factor.failed')->count();
        $change = AuditLog::query()->where('actor_user_id', $user->id)->whereIn('action', ['auth.password.updated', 'auth.password.reset'])
            ->latest('occurred_at')->first();
        $premier = UserDevice::query()->where('user_id', $user->id)->oldest()->orderBy('id')->first();
        $nouveau = $premier === null ? null : UserDevice::query()->where('user_id', $user->id)->whereKeyNot($premier->id)->latest()->first();

        return [
            'failed_attempts' => $motsDePasse + $codes,
            'last_new_device_at' => $nouveau?->created_at?->toIso8601String(),
            'password_changed_at' => $change?->occurred_at->toIso8601String(),
        ];
    }
}
