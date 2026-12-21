<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support\Attestations;

use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Data\LeasePartyData;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Reporting\Data\NewAttestationData;
use App\Modules\Reporting\Data\RentPaidData;
use App\Modules\Reporting\Enums\AttestationType;
use App\Modules\Reporting\Enums\ErrorCode;
use Carbon\CarbonImmutable;

/**
 * Instantané d'une attestation (ADR 0022) : tout ce que la pièce affiche est copié ici, elle ne relit jamais une fiche.
 */
final readonly class AttestationSnapshot
{
    public const string TEMPLATE_VERSION = 'attestation-1';

    public function __construct(
        private LeaseParticipants $participants,
        private PartyDirectory $parties,
        private UnitDirectory $lots,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * Locataires à retenir : présents à ces dates (début et fin de période pour un loyer, la date pour un domicile).
     *
     * @param  list<string>  $dates
     * @return list<LeasePartyData>
     */
    public function tenants(string $leaseId, array $dates): array
    {
        $retenus = [];

        foreach ($dates as $date) {
            foreach ($this->participants->tenantsAt($leaseId, CarbonImmutable::parse($date)) as $ligne) {
                $retenus[$ligne->partyId] ??= $ligne;
            }
        }

        return array_values($retenus);
    }

    /**
     * Repli d'une attestation de loyer quand personne n'est présent aux deux bornes : les lignes de locataire du bail.
     *
     * @return list<LeasePartyData>
     */
    public function tenantsOfLease(string $leaseId): array
    {
        return array_values(array_filter($this->participants->partiesOf($leaseId), fn (LeasePartyData $l): bool => $l->role === LeasePartyRole::Tenant));
    }

    public function assertResident(LeaseData $bail, string $asOf): void
    {
        $present = $bail->status === LeaseStatus::Signed
            && $bail->startsOn <= $asOf
            && ($bail->endsOn === null || $bail->endsOn > $asOf);

        if (! $present || $this->tenants($bail->id, [$asOf]) === []) {
            throw ErrorCode::AttestationNotResident->problem();
        }
    }

    /**
     * @param  list<LeasePartyData>  $locataires
     * @return array<string, mixed>
     */
    public function build(LeaseData $bail, NewAttestationData $demande, array $locataires, ?RentPaidData $payes, CarbonImmutable $aujourdhui): array
    {
        $identite = $this->organisations->legalIdentity()
            ?? throw ErrorCode::IssuerIncomplete->problem('Renseignez l\'identité légale de l\'agence (raison sociale, adresse, SIREN) avant d\'émettre une attestation.');
        $fiches = $this->parties->findMany(array_map(fn (LeasePartyData $l): string => $l->partyId, $locataires));
        $lotId = $bail->units[0]->unitId ?? null;
        $lot = $lotId === null ? null : $this->lots->find($lotId);

        return [
            'template_version' => self::TEMPLATE_VERSION,
            'kind' => $demande->type->value,
            'issued_on' => $aujourdhui->toDateString(),
            'currency' => $bail->currency,
            'issuer' => [
                'legal_name' => $identite->legalName,
                'address' => $identite->address,
                'siren' => $identite->siren,
                'siret' => $identite->siret,
                'professional_card_number' => $identite->professionalCardNumber,
            ],
            'lease' => ['id' => $bail->id, 'reference' => $bail->reference, 'starts_on' => $bail->startsOn],
            'tenants' => array_map(fn (LeasePartyData $l): array => ['party_id' => $l->partyId, 'name' => ($fiches[$l->partyId] ?? throw ErrorCode::AttestationTenantUnavailable->problem())->displayName], $locataires),
            'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_name' => $lot->propertyName, 'address' => $lot->address],
            'period' => $demande->type === AttestationType::Rent ? ['start' => $demande->periodStart, 'end' => $demande->periodEnd] : null,
            'as_of' => $demande->type === AttestationType::Residence ? $demande->asOf : null,
            'totals' => $payes === null ? null : ['rent' => $payes->rent, 'charges' => $payes->charges, 'total' => $payes->total],
            'payments' => $payes->lines ?? [],
        ];
    }
}
