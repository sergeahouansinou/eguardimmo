<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Queries;

use App\Modules\Subscriptions\Data\UsageLineData;
use App\Modules\Subscriptions\Enums\Feature;

/**
 * Consommation des quotas du plan effectif d'une organisation. Une fonction sans compteur est omise.
 */
final readonly class SubscriptionUsage
{
    private const OCTETS_PAR_MEGAOCTET = 1024 * 1024;

    public function __construct(private EffectiveEntitlements $droits, private UsageReading $lecture) {}

    /**
     * @return list<UsageLineData>|null null tant que l'organisation n'a aucun abonnement
     */
    public function of(string $organizationId): ?array
    {
        $droits = $this->droits->of($organizationId);

        if ($droits === null) {
            return null;
        }

        $lignes = [];

        foreach (Feature::cases() as $fonction) {
            $droit = $droits[$fonction->value] ?? null;
            $consomme = $fonction->isQuota() ? $this->lecture->of($fonction, $organizationId) : null;

            if ($droit === null || $consomme === null) {
                continue;
            }

            $megaoctets = $fonction === Feature::Storage;

            $lignes[] = new UsageLineData(
                $fonction->value,
                $megaoctets ? intdiv($consomme + self::OCTETS_PAR_MEGAOCTET - 1, self::OCTETS_PAR_MEGAOCTET) : $consomme,
                $droit->enabled ? $droit->limit : 0,
                $megaoctets ? 'megabytes' : 'count',
            );
        }

        return $lignes;
    }
}
