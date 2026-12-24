<?php

declare(strict_types=1);

namespace Tests\Feature\Listings;

use App\Modules\Organizations\Enums\VatRegime;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationLegalIdentity;
use App\Modules\Organizations\Models\OrganizationPublicProfile;
use App\Modules\Organizations\Support\AgencyRef;
use Tests\Feature\Properties\PropertiesContext as C;

final class AgencyContext
{
    /**
     * Agence complète : identité légale, fiche publique activée et, par défaut, une annonce publiée.
     *
     * @param  array<string, mixed>  $adresse
     * @param  array<string, mixed>  $identite
     * @param  array<string, mixed>  $profil
     */
    public static function agence(string $nom, array $adresse = [], array $identite = [], array $profil = [], int $annonces = 1): Organization
    {
        $organisation = C::organisation();
        $organisation->forceFill(['name' => $nom])->save();

        C::dans($organisation, function () use ($adresse, $identite, $profil): void {
            OrganizationLegalIdentity::query()->create([
                'legal_name' => 'SAS Immobilière des Lilas',
                'address' => ['line1' => '12 rue des Lilas', 'postal_code' => '94450', 'city' => 'Limeil-Brévannes', 'country' => 'FR', ...$adresse],
                'siren' => '552100554',
                'currency' => 'EUR',
                'vat_regime' => VatRegime::Normal,
                'vat_on_debits' => false,
                'professional_card_number' => 'CPI 9401 2016 000 012 345',
                ...$identite,
            ]);

            (new OrganizationPublicProfile)->forceFill([
                'public_ref' => AgencyRef::generate(),
                'listed' => true,
                'show_phone' => false,
                'show_email' => false,
                ...$profil,
            ])->save();
        });

        for ($i = 0; $i < $annonces; $i++) {
            MarketplaceContext::annonce($organisation);
        }

        return $organisation;
    }

    public static function profil(Organization $organisation): OrganizationPublicProfile
    {
        return C::dans($organisation, fn (): OrganizationPublicProfile => OrganizationPublicProfile::query()->firstOrFail());
    }
}
