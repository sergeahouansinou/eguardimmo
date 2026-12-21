<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use App\Modules\Leases\Enums\BillingTiming;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\PaymentMethod;
use App\Modules\Leases\Enums\Periodicity;
use App\Modules\Leases\Http\Support\ApiShapes;
use App\Modules\Leases\Jurisdictions\LeaseRegimes;
use App\Modules\Leases\Models\LeaseParty;
use App\Modules\Leases\Models\LeaseTerm;
use App\Modules\Leases\Models\LeaseUnit;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;

/**
 * Données de la fiche de synthèse d'un bail : ce que la vue montre, rien de plus. La note du bail, les plafonds de garantie
 * et les coordonnées des parties n'y figurent jamais.
 */
final readonly class LeaseContractSheet
{
    public function __construct(
        private OrganizationDirectory $organisations,
        private LeaseRegimes $regimes,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(LeaseView $vue, CarbonInterface $jour): array
    {
        $bail = $vue->lease;
        $regime = $this->regimes->supports($bail->jurisdiction, $bail->regime_key) ? $this->regimes->for($bail->jurisdiction, $bail->regime_key)->label() : $bail->regime_key;
        $fin = ApiShapes::endDate($bail->ends_on);

        return [
            'organization_name' => $this->organisations->names([$bail->organization_id])[$bail->organization_id] ?? '',
            'reference' => $bail->reference,
            'status_label' => self::statut($bail->status),
            'regime_label' => $regime,
            'jurisdiction' => $bail->jurisdiction,
            'starts_on' => self::date($bail->starts_on),
            'ends_on' => $fin === null ? null : self::date($fin),
            'duration_months' => $bail->duration_months,
            'tacit_renewal' => $bail->tacit_renewal,
            'periodicity_label' => self::periodicite($bail->periodicity),
            'billing_label' => $bail->billing_timing === BillingTiming::Advance ? 'à échoir (début de période)' : 'à terme échu (fin de période)',
            'due_day' => $bail->due_day,
            'payment_method_label' => $bail->payment_method === null ? null : self::moyen($bail->payment_method),
            'units' => array_map(fn (LeaseUnit $ligne): array => $this->lot($vue, $ligne), $vue->units),
            'parties' => $this->parties($vue),
            'terms' => $this->composantes($vue),
            'signature' => $this->signature($vue),
            'generated_on' => $jour->format('d/m/Y'),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function lot(LeaseView $vue, LeaseUnit $ligne): array
    {
        $lot = $vue->unitData[$ligne->unit_id] ?? null;
        $adresse = $lot === null ? [] : array_filter([$lot->address['line1'], $lot->address['line2'] ?? null, trim($lot->address['postal_code'].' '.$lot->address['city'])]);

        return [
            'property_name' => $lot?->propertyName,
            'reference' => $lot?->reference,
            'address' => implode(', ', $adresse),
            'is_main' => $ligne->is_main,
            'period' => self::periode($ligne->valid_from, ApiShapes::endDate($ligne->valid_to)),
        ];
    }

    /**
     * @return list<array{label: string, people: list<array{name: string, period: string}>}>
     */
    private function parties(LeaseView $vue): array
    {
        $groupes = [];

        foreach ([[LeasePartyRole::Tenant, 'Locataires'], [LeasePartyRole::Guarantor, 'Garants'], [LeasePartyRole::Occupant, 'Occupants']] as [$role, $libelle]) {
            $personnes = [];

            foreach ($vue->parties as $ligne) {
                if ($ligne->role === $role) {
                    $personnes[] = $this->personne($vue, $ligne);
                }
            }

            if ($personnes !== []) {
                $groupes[] = ['label' => $libelle, 'people' => $personnes];
            }
        }

        return $groupes;
    }

    /**
     * @return array{name: string, period: string}
     */
    private function personne(LeaseView $vue, LeaseParty $ligne): array
    {
        return [
            'name' => isset($vue->partyData[$ligne->party_id]) ? $vue->partyData[$ligne->party_id]->displayName : '',
            'period' => self::periode($ligne->valid_from, ApiShapes::endDate($ligne->valid_to)),
        ];
    }

    /**
     * @return list<array{label: string, amount: string, vat: string|null, indexed: bool}>
     */
    private function composantes(LeaseView $vue): array
    {
        $lignes = [];

        foreach ($vue->terms as $terme) {
            if (! $vue->termIsInForce($terme)) {
                continue;
            }

            $lignes[] = $this->composante($vue, $terme);
        }

        return $lignes;
    }

    /**
     * @return array{label: string, amount: string, vat: string|null, indexed: bool}
     */
    private function composante(LeaseView $vue, LeaseTerm $terme): array
    {
        $composante = $vue->components[$terme->component_term_id] ?? null;

        return [
            'label' => $composante === null ? '' : $composante->label(),
            'amount' => MoneyText::fr($terme->amount),
            'vat' => $terme->vat_bp === 0 ? null : rtrim(rtrim(number_format($terme->vat_bp / 100, 2, ',', ''), '0'), ',').' %',
            'indexed' => $terme->indexed,
        ];
    }

    private function signature(LeaseView $vue): ?string
    {
        $bail = $vue->lease;

        if ($bail->signed_on === null) {
            return null;
        }

        return 'Bail signé le '.self::date($bail->signed_on).($bail->signed_file_id === null ? '.' : ' ; la pièce signée est conservée au dossier.');
    }

    private static function date(CarbonInterface|string $date): string
    {
        return ($date instanceof CarbonInterface ? $date : CarbonImmutable::parse($date))->format('d/m/Y');
    }

    private static function periode(CarbonInterface $debut, ?string $finIncluse): string
    {
        return 'depuis le '.self::date($debut).($finIncluse === null ? '' : ' jusqu\'au '.self::date($finIncluse));
    }

    private static function statut(LeaseStatus $statut): string
    {
        return match ($statut) {
            LeaseStatus::Draft => 'Brouillon',
            LeaseStatus::Signed => 'Signé',
            LeaseStatus::Terminated => 'Résilié',
            LeaseStatus::Cancelled => 'Annulé',
        };
    }

    private static function periodicite(Periodicity $periodicite): string
    {
        return match ($periodicite) {
            Periodicity::Monthly => 'Mensuelle',
            Periodicity::Quarterly => 'Trimestrielle',
            Periodicity::Semiannual => 'Semestrielle',
            Periodicity::Annual => 'Annuelle',
        };
    }

    private static function moyen(PaymentMethod $moyen): string
    {
        return match ($moyen) {
            PaymentMethod::Transfer => 'Virement',
            PaymentMethod::DirectDebit => 'Prélèvement',
            PaymentMethod::Card => 'Carte bancaire',
            PaymentMethod::Cheque => 'Chèque',
            PaymentMethod::Cash => 'Espèces',
        };
    }
}
