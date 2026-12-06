<?php

declare(strict_types=1);

namespace App\Modules\Leases\Legacy;

use App\Modules\Catalog\Enums\UnitTypeSemantic;
use App\Modules\Leases\Jurisdictions\Fr\CommonLawRegime;
use App\Modules\Leases\Jurisdictions\Fr\FurnishedResidentialRegime;
use App\Modules\Leases\Jurisdictions\Fr\MobilityLeaseRegime;
use App\Modules\Leases\Jurisdictions\Fr\UnfurnishedResidentialRegime;
use App\Modules\Leases\PublicApi\LegacyAmounts;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ApiProblem;
use App\Shared\Legacy\LegacyImport;
use Carbon\CarbonImmutable;
use stdClass;

/**
 * Traduit un ancien bail sous le contexte de son organisation, sans rien écrire.
 */
final readonly class PlanLegacyLease
{
    private const int COLOCATION = 3;

    public function __construct(
        private OrganizationDirectory $organisations,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
    ) {}

    /**
     * @return LegacyLeasePlan|string le bail à écrire, ou le motif du rejet
     */
    public function handle(LegacyImport $import, stdClass $ligne, LegacyLeaseSchedule $voisinage): LegacyLeasePlan|string
    {
        if ($ligne->deleted_at !== null) {
            return 'Bail supprimé dans l\'ancienne application.';
        }

        $anomalies = [];
        $debut = LegacyValues::date($ligne->start_date);

        if ($debut === null) {
            $debut = LegacyValues::date($ligne->enter_date);

            if ($debut === null) {
                return 'Aucune date de début ni d\'entrée.';
            }

            $anomalies[] = 'Date de début absente : la date d\'entrée est retenue.';
        }

        $lot = $this->unit($import, $ligne);

        if ($lot === null) {
            return 'Lot non repris dans cette organisation.';
        }

        $locataires = $this->tenants($import, $ligne, $anomalies);

        if ($locataires === []) {
            return 'Locataire non repris dans cette organisation.';
        }

        $temps = LegacyLeaseTiming::of($ligne, $debut, $voisinage, CarbonImmutable::today());

        if (is_string($temps)) {
            return $temps;
        }

        $devise = $this->organisations->currency()->getCode();
        $annonce = $import->source('announces')->where('id', $ligne->announce_id)->first();
        $montants = $this->amounts($ligne, $annonce, $devise, $anomalies);

        if ($montants === null) {
            return 'Loyer, charges ou dépôt illisible ou négatif.';
        }

        $pays = strtoupper($lot->address['country']);

        if (preg_match('/^[A-Z]{2}$/D', $pays) !== 1) {
            $pays = $this->organisations->country();
            $anomalies[] = 'Pays du bien illisible : le pays de l\'organisation est retenu.';
        } elseif ($pays !== $this->organisations->country()) {
            $anomalies[] = 'Bien situé hors du pays de l\'organisation : devise de l\'organisation, juridiction du bien.';
        }

        if (LegacyValues::text($ligne->garant_lastname) !== null || LegacyValues::text($ligne->garant_firstname) !== null) {
            $anomalies[] = 'Garant non repris : l\'ancienne application n\'en tenait pas de fiche.';
        }

        $creeLe = LegacyValues::moment($ligne->created_at) ?? CarbonImmutable::parse($debut);
        $anomalies[] = 'Date de signature inconnue : la date de création, au plus tard le début du bail, est retenue.';
        $anomalies[] = 'Terme à échoir retenu par défaut.';

        return new LegacyLeasePlan(
            createdAt: $creeLe,
            updatedAt: LegacyValues::moment($ligne->updated_at) ?? $creeLe,
            jurisdiction: $pays,
            regimeKey: $this->regime($pays, $ligne, $lot, $anomalies),
            status: $temps->status,
            startsOn: $debut,
            endsOn: $temps->endsOn,
            durationMonths: $temps->durationMonths,
            tacitRenewal: $temps->tacitRenewal,
            dueDay: $temps->dueDay,
            currency: $devise,
            unitId: $lot->id,
            tenantPartyIds: $locataires,
            amounts: $montants,
            notice: $temps->notice,
            note: $this->note($ligne),
            authorId: $ligne->added_by === null ? null : $import->find('users', (int) $ligne->added_by, 'user'),
            anomalies: [...$anomalies, ...$temps->anomalies],
        );
    }

    private function unit(LegacyImport $import, stdClass $ligne): ?UnitData
    {
        $identifiant = $ligne->announce_unit_id !== null
            ? $import->find('announce_units', (int) $ligne->announce_unit_id, 'unit')
            : $import->find('announces', (int) $ligne->announce_id, 'unit');

        if ($identifiant === null) {
            return null;
        }

        try {
            return $this->lots->find($identifiant);
        } catch (ApiProblem $probleme) {
            if ($probleme->problemCode !== 'unit_not_found') {
                throw $probleme;
            }

            return null;
        }
    }

    /**
     * @param  list<string>  $anomalies
     * @return list<string> vide quand le locataire principal manque
     */
    private function tenants(LegacyImport $import, stdClass $ligne, array &$anomalies): array
    {
        $principal = $ligne->tenant_id === null ? null : $this->party($import, (int) $ligne->tenant_id);

        if ($principal === null) {
            return [];
        }

        $parties = [$principal];

        foreach ($import->source('user_announce_cotenants')->where('user_announce_id', $ligne->id)->orderBy('id')->get() as $colocataire) {
            $partie = $this->party($import, (int) $colocataire->tenant_id);

            if ($partie === null) {
                $anomalies[] = 'Co-locataire non repris dans cette organisation.';
            } elseif (! in_array($partie, $parties, true)) {
                $parties[] = $partie;
            }
        }

        return $parties;
    }

    private function party(LegacyImport $import, int $tenantId): ?string
    {
        $identifiant = $import->find('tenants', $tenantId, 'party');

        if ($identifiant === null) {
            return null;
        }

        try {
            return $this->parties->find($identifiant)->id;
        } catch (ApiProblem $probleme) {
            if ($probleme->problemCode !== 'party_not_found') {
                throw $probleme;
            }

            return null;
        }
    }

    /**
     * @param  non-empty-string  $devise
     * @param  list<string>  $anomalies
     * @return array<string, int>|null
     */
    private function amounts(stdClass $ligne, ?object $annonce, string $devise, array &$anomalies): ?array
    {
        $montants = [];

        foreach (['rent' => $ligne->rent, 'charges_provision' => $ligne->charges, 'deposit' => $ligne->security_deposit] as $cle => $valeur) {
            $montant = LegacyAmounts::convert($valeur ?? 0, $devise);

            if ($montant === null || $montant->minor < 0) {
                return null;
            }

            if ($montant->rounded) {
                $anomalies[] = 'Montant du bail à décimales arrondi à la précision de la devise.';
            }

            $montants[$cle] = $montant->minor;
        }

        if ((int) (((array) $annonce)['type_announce_id'] ?? 0) === self::COLOCATION) {
            $chambres = max(1, (int) $ligne->bedroom_number);
            $montants['rent'] *= $chambres;

            if ($chambres > 1) {
                $anomalies[] = 'Colocation : loyer repris multiplié par le nombre de chambres.';
            }
        }

        if ($montants['rent'] === 0) {
            $anomalies[] = 'Loyer nul.';
        }

        return array_filter($montants, fn (int $montant, string $cle): bool => $cle === 'rent' || $montant > 0, ARRAY_FILTER_USE_BOTH);
    }

    /**
     * Hors de France aucun régime n'est implémenté : la clé `{pays}.legacy` se lit, et toute action légale est refusée.
     *
     * @param  list<string>  $anomalies
     */
    private function regime(string $pays, stdClass $ligne, UnitData $lot, array &$anomalies): string
    {
        if ($pays !== 'FR') {
            $anomalies[] = 'Aucune règle légale pour ce pays : bail repris sans régime, lecture et suivi des loyers seulement.';

            return strtolower($pays).'.legacy';
        }

        if ($lot->unitTypeSemantic !== null && $lot->unitTypeSemantic !== UnitTypeSemantic::Residential) {
            $anomalies[] = 'Lot non résidentiel : bail repris en droit commun.';

            return CommonLawRegime::KEY;
        }

        return match ($ligne->bail_type) {
            'meuble' => FurnishedResidentialRegime::KEY,
            'mobilite' => MobilityLeaseRegime::KEY,
            default => UnfurnishedResidentialRegime::KEY,
        };
    }

    private function note(stdClass $ligne): ?string
    {
        $lignes = array_filter([
            'Référence de l\'ancienne application' => LegacyValues::text($ligne->reference),
            'Référence agence de l\'ancienne application' => LegacyValues::text($ligne->reference_agency),
            'Motif de fin' => LegacyValues::text($ligne->termination_reason),
            'Préavis envoyé le' => LegacyValues::date($ligne->notice_sent_date),
            'Fin de préavis prévue le' => LegacyValues::date($ligne->notice_due_date),
            'Note' => LegacyValues::text($ligne->note),
            'Autres conditions' => LegacyValues::text($ligne->other_conditions),
        ], fn (?string $valeur): bool => $valeur !== null);

        if ($lignes === []) {
            return null;
        }

        return implode("\n", array_map(fn (string $titre, string $valeur): string => "{$titre} : {$valeur}", array_keys($lignes), $lignes));
    }
}
