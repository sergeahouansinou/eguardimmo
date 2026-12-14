<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Data\FundsMandantData;
use App\Modules\Reporting\Support\MandateState;
use Carbon\CarbonImmutable;

/**
 * Identité, mandats en cours et date de reversement des mandants, en un nombre constant de requêtes.
 */
final readonly class FundsMandants
{
    public function __construct(private MandateDirectory $mandats, private PartyDirectory $parties) {}

    /**
     * Tous les mandants qui ont un mandat hors brouillon.
     *
     * @return array<string, FundsMandantData> par identifiant de partie, triés par nom
     */
    public function all(CarbonImmutable $today): array
    {
        $parMandant = [];

        foreach ($this->mandats->records() as $mandat) {
            if (MandateState::of($mandat, $today) !== 'draft') {
                $parMandant[$mandat->mandantPartyId][] = $mandat;
            }
        }

        if ($parMandant === []) {
            return [];
        }

        $cartes = $this->parties->contactCards(array_keys($parMandant));
        $resultat = [];

        foreach ($parMandant as $id => $mandats) {
            $enCours = array_values(array_filter($mandats, fn (MandateRecordData $m): bool => MandateState::isRunning($m, $today)));
            $lots = [];
            $jours = [];
            $aRenouveler = false;

            foreach ($enCours as $mandat) {
                foreach (MandateState::unitIds($mandat, $today) as $lot) {
                    $lots[$lot] = $lot;
                }

                $jour = MandateState::term($mandat, $today)?->payoutDay;
                $jour === null || $jours[] = $jour;
                $aRenouveler = $aRenouveler || MandateState::of($mandat, $today) === 'to_renew';
            }

            $resultat[$id] = new FundsMandantData(
                $cartes[$id],
                array_map(fn (MandateRecordData $m): array => ['id' => $m->id, 'reference' => $m->reference], $enCours === [] ? $mandats : $enCours),
                array_values($lots),
                $jours === [] ? null : MandateState::nextPayout(min($jours), $today),
                $aRenouveler,
            );
        }

        uasort($resultat, fn (FundsMandantData $a, FundsMandantData $b): int => strnatcasecmp($a->party->displayName, $b->party->displayName));

        return $resultat;
    }
}
