<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Maintenance\Data\InterventionSheetData;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Carbon\CarbonImmutable;

final readonly class InterventionSheet
{
    public function __construct(
        private UnitDirectory $lots,
        private MandateDirectory $mandats,
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private PartyDirectory $parties,
        private DocumentStore $documents,
    ) {}

    public function of(Intervention $intervention, CarbonImmutable $today): InterventionSheetData
    {
        // Une intervention saisie par l'équipe n'a pas de bail : le locataire est alors celui qui occupe le lot ce jour.
        $bail = $intervention->lease_id
            ?? ($intervention->unit_id === null ? null : ($this->baux->occupancyAt([$intervention->unit_id], $today)[0] ?? null)?->leaseId);

        return new InterventionSheetData(
            $this->address($intervention),
            $this->mandate($intervention->mandate_id),
            $bail === null ? [] : $this->tenants($bail, $today),
            $this->supplierContact($intervention->supplier_party_id),
            $intervention->files->isEmpty() ? [] : $this->documents->findMany(array_values($intervention->files->pluck('stored_file_id')->all())),
        );
    }

    /**
     * @return list<array{id: string, name: string, phone: string|null, email: string|null, lease_id: string}>
     */
    public function tenants(string $leaseId, CarbonImmutable $date): array
    {
        $ids = array_map(fn ($ligne): string => $ligne->partyId, $this->participants->tenantsAt($leaseId, $date));
        $fiches = $ids === [] ? [] : $this->parties->contactCards($ids);

        return array_values(array_map(fn ($fiche): array => ['id' => $fiche->id, 'name' => $fiche->displayName, 'phone' => $fiche->phone, 'email' => $fiche->email, 'lease_id' => $leaseId], $fiches));
    }

    /**
     * Parties communes : l'adresse du bien est celle que portent ses lots.
     *
     * @return array{line1: string, line2?: string|null, postal_code: string, city: string, country: string}|null
     */
    private function address(Intervention $intervention): ?array
    {
        if ($intervention->unit_id !== null) {
            return $this->lots->find($intervention->unit_id)->address;
        }

        $lots = $intervention->property_id === null ? [] : $this->lots->ofProperty($intervention->property_id);

        return $lots === [] ? null : $lots[0]->address;
    }

    /**
     * @return array{id: string, reference: string}|null
     */
    private function mandate(?string $id): ?array
    {
        return $id === null ? null : ['id' => $id, 'reference' => $this->mandats->find($id)->reference];
    }

    /**
     * @return array{name: string, phone: string|null, email: string|null}|null
     */
    private function supplierContact(?string $partyId): ?array
    {
        $fiche = $partyId === null ? null : ($this->parties->contactCards([$partyId])[$partyId] ?? null);

        return $fiche === null ? null : ['name' => $fiche->displayName, 'phone' => $fiche->phone, 'email' => $fiche->email];
    }
}
