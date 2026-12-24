<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Organizations\Data\PublicAgencyData;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationLegalIdentity;
use App\Modules\Organizations\Models\OrganizationPublicProfile;
use App\Modules\Organizations\Support\AgencyRef;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;

/**
 * Agences visibles du public : organisation de type agence, non suspendue, fiche publique activée et identité légale renseignée.
 */
final readonly class PublicAgencies
{
    /**
     * @param  list<string>  $organizationIds
     * @return array<string, string> référence par identifiant d'organisation ; les organisations sans fiche publique sont absentes
     */
    public function refs(array $organizationIds): array
    {
        $ids = $this->validIds($organizationIds);

        if ($ids === []) {
            return [];
        }

        $refs = [];

        foreach ($this->visible($ids) as $agence) {
            $refs[$agence->organizationId] = $agence->ref;
        }

        return $refs;
    }

    /**
     * @param  list<string>  $organizationIds
     * @return list<PublicAgencyData> triées par nom puis référence
     */
    public function among(array $organizationIds, ?string $name): array
    {
        $ids = $this->validIds($organizationIds);
        $agences = $ids === [] ? [] : $this->visible($ids);

        if ($name !== null && $name !== '') {
            $terme = self::fold($name);
            $agences = array_values(array_filter($agences, fn (PublicAgencyData $a): bool => str_contains(self::fold($a->name), $terme)));
        }

        usort($agences, fn (PublicAgencyData $a, PublicAgencyData $b): int => strcmp($a->sortKey(), $b->sortKey()));

        return $agences;
    }

    public function find(string $ref): ?PublicAgencyData
    {
        if (! AgencyRef::isValid($ref)) {
            return null;
        }

        $profil = AcrossOrganizations::query(OrganizationPublicProfile::class)->where('public_ref', $ref)->where('listed', true)->first();

        return $profil === null ? null : ($this->visible([$profil->organization_id])[0] ?? null);
    }

    public static function fold(string $texte): string
    {
        return mb_strtolower(Str::ascii($texte));
    }

    /**
     * @param  list<string>  $organizationIds
     * @return list<string>
     */
    private function validIds(array $organizationIds): array
    {
        return array_values(array_unique(array_filter($organizationIds, fn (string $id): bool => Str::isUuid($id))));
    }

    /**
     * @param  list<string>  $ids
     * @return list<PublicAgencyData>
     */
    private function visible(array $ids): array
    {
        $profils = AcrossOrganizations::query(OrganizationPublicProfile::class)->whereIn('organization_id', $ids)->where('listed', true)->get()->keyBy('organization_id');

        if ($profils->isEmpty()) {
            return [];
        }

        $organisations = Organization::query()
            ->whereIn('id', $profils->keys()->all())
            ->where('kind', OrganizationKind::Agency->value)
            ->whereNull('suspended_at')
            ->get()
            ->keyBy('id');
        $identites = AcrossOrganizations::query(OrganizationLegalIdentity::class)->whereIn('organization_id', $organisations->keys()->all())->get()->keyBy('organization_id');
        $resultat = [];

        foreach ($organisations as $organisation) {
            $profil = $profils->get($organisation->id);
            $identite = $identites->get($organisation->id);

            if (! $profil instanceof OrganizationPublicProfile || ! $identite instanceof OrganizationLegalIdentity) {
                continue;
            }

            $telephone = $profil->show_phone && $identite->phone !== null && $identite->phone !== '' ? $identite->phone : null;
            $courriel = $profil->show_email && $identite->contact_email !== null && $identite->contact_email !== '' ? $identite->contact_email : null;
            $carte = $identite->professional_card_number !== null && trim($identite->professional_card_number) !== '' ? trim($identite->professional_card_number) : null;

            $resultat[] = new PublicAgencyData(
                organizationId: $organisation->id,
                ref: $profil->public_ref,
                name: $organisation->name,
                legalName: $identite->legal_name,
                siren: $identite->siren,
                professionalCard: $carte,
                addressLine: $identite->address['line1'],
                postalCode: $identite->address['postal_code'],
                city: $identite->address['city'],
                country: $identite->address['country'],
                verified: $profil->verified_at !== null,
                memberSince: CarbonImmutable::instance($organisation->created_at),
                phone: $telephone,
                email: $courriel,
            );
        }

        return $resultat;
    }
}
