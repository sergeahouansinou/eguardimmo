<?php

declare(strict_types=1);

namespace App\Modules\Listings\Legacy;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Enums\Amenity;
use App\Modules\Listings\Enums\CancellationPolicy;
use App\Modules\Listings\Enums\ListingCategory;
use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Legacy\LegacyAmounts;
use App\Shared\Legacy\LegacyImport;
use Illuminate\Support\Str;
use stdClass;

/**
 * Champs d'une ancienne annonce dans le vocabulaire et les bornes de SeBook ; suppose le contexte d'organisation.
 */
final readonly class LegacyListingFields
{
    private const int VENTE = 1;

    private const int COLOCATION = 3;

    private const array CATEGORIES = [
        1 => ListingCategory::House,
        2 => ListingCategory::Apartment,
        4 => ListingCategory::Apartment,
        5 => ListingCategory::Apartment,
        11 => ListingCategory::House,
        12 => ListingCategory::Studio,
        13 => ListingCategory::Apartment,
    ];

    private const array CATEGORIES_APPROCHEES = [4, 5];

    private const array DUREES = [
        'mois' => ListingKind::LongTerm,
        'month' => ListingKind::LongTerm,
        'nuitée' => ListingKind::ShortStay,
        'day' => ListingKind::ShortStay,
    ];

    private const array EQUIPEMENTS = [
        'wifi' => Amenity::Wifi,
        'have_fibre_wifi' => Amenity::Wifi,
        'have_fully_equipped_kitchen' => Amenity::Kitchen,
        'have_washing_machine' => Amenity::Washer,
        'have_air_conditioning' => Amenity::AirConditioning,
        'have_parking' => Amenity::Parking,
        'free_parking' => Amenity::Parking,
        'have_terrace' => Amenity::Terrace,
        'has_pool' => Amenity::Pool,
        'have_flat_screen_tv' => Amenity::Tv,
        'have_dedicated_workspace' => Amenity::Workspace,
        'pets_allowed' => Amenity::PetsAllowed,
    ];

    private const int MONTANT_MAX = 100_000_000;

    public function __construct(private CityDirectory $villes, private OrganizationDirectory $organisations) {}

    /**
     * @return array<string, mixed>|null null après avoir signalé un rejet
     */
    public function of(LegacyImport $import, stdClass $annonce): ?array
    {
        $id = (int) $annonce->id;
        $type = (int) $annonce->type_announce_id;
        $bien = (int) $annonce->type_immovable_id;

        if ($type === self::VENTE) {
            return $import->reject('announces', $id, 'listing', 'annonce de vente : SeBook ne publie que des locations');
        }

        $categorie = $type === self::COLOCATION ? ListingCategory::Shared : (self::CATEGORIES[$bien] ?? null);

        if ($categorie === null) {
            return $import->reject('announces', $id, 'listing', 'type de bien sans catégorie dans SeBook');
        }

        $duree = self::DUREES[Str::lower(trim((string) $annonce->paid_per))] ?? null;

        if ($duree === null) {
            return $import->reject('announces', $id, 'listing', 'périodicité du prix inconnue');
        }

        if ($type !== self::COLOCATION && in_array($bien, self::CATEGORIES_APPROCHEES, true)) {
            $import->anomaly('announces', $id, 'immeuble ou hôtel publié comme appartement : à vérifier');
        }

        if ((float) $annonce->charges > 0) {
            $import->anomaly('announces', $id, 'charges non reprises : SeBook n\'affiche que le prix');
        }

        [$ville, $quartier] = $this->lieu($import, $annonce);

        return [
            'kind' => $duree,
            'category' => $categorie,
            'title' => $this->texte($import, $id, 'titre', Str::squish((string) $annonce->title), 120),
            'description' => $this->texte($import, $id, 'description', (string) $annonce->description, 4000),
            'city_id' => $ville,
            'neighbourhood' => $quartier === null ? null : $this->texte($import, $id, 'quartier', $quartier, 80),
            'price_minor' => $this->montant($import, $id, 'prix', $annonce->price),
            'currency' => $this->organisations->currency()->getCode(),
            'price_unit' => $duree->priceUnit(),
            'capacity' => $this->capacite($import, $annonce, $categorie),
            'area_m2' => $this->entier($import, $id, 'surface', (int) round((float) $annonce->superficie), 5000),
            'rooms' => $this->entier($import, $id, 'nombre de pièces', (int) $annonce->room_number, 50),
            'amenities' => $this->equipements($annonce),
            'min_nights' => 1,
            'cancellation_policy' => CancellationPolicy::Moderate,
            'deposit_minor' => $this->montant($import, $id, 'dépôt de garantie', $annonce->security_deposit),
        ];
    }

    /**
     * Le quartier est la localité la plus fine quand la commune vient de l'échelon supérieur ; ni rue ni nom d'emplacement ne deviennent publics.
     *
     * @return array{?string, ?string} identifiant de la commune, quartier
     */
    private function lieu(LegacyImport $import, stdClass $annonce): array
    {
        /** @var stdClass|null $adresse */
        $adresse = $import->source('addresses')->where('id', $annonce->address_id)->first();
        $lire = fn (string $colonne): string => Str::squish((string) ($adresse->{$colonne} ?? ''));
        $pays = Str::upper($lire('iso_country_code'));
        $pays = preg_match('/^[A-Z]{2}$/', $pays) === 1 ? $pays : $this->organisations->country();
        $localite = $lire('locality');
        $quartier = $lire('sub_locality');

        foreach ([$localite, $lire('sub_administrative_area')] as $nom) {
            $ville = $nom === '' ? null : $this->villes->findByName($pays, $nom);

            if ($ville !== null) {
                $quartier = $quartier === '' && $nom !== $localite ? $localite : $quartier;

                return [$ville->id, $quartier === '' ? null : $quartier];
            }
        }

        $import->anomaly('announces', (int) $annonce->id, 'commune absente du référentiel ou de l\'adresse');

        return [null, $quartier === '' ? null : $quartier];
    }

    /**
     * L'ancienne application ne portait pas la capacité : deux personnes par chambre, une seule en colocation.
     */
    private function capacite(LegacyImport $import, stdClass $annonce, ListingCategory $categorie): ?int
    {
        $chambres = $this->entier($import, (int) $annonce->id, 'nombre de chambres', (int) $annonce->bedroom_number, 25);

        if ($chambres === null) {
            return null;
        }

        $import->anomaly('announces', (int) $annonce->id, 'capacité déduite du nombre de chambres : à vérifier par l\'agence');

        return $categorie === ListingCategory::Shared ? $chambres : $chambres * 2;
    }

    /**
     * @return list<string>
     */
    private function equipements(stdClass $annonce): array
    {
        $presents = array_filter(self::EQUIPEMENTS, fn (string $colonne): bool => (bool) ($annonce->{$colonne} ?? false), ARRAY_FILTER_USE_KEY);

        return array_values(array_unique(array_map(fn (Amenity $equipement): string => $equipement->value, $presents)));
    }

    private function montant(LegacyImport $import, int $id, string $nom, mixed $valeur): ?int
    {
        $montant = LegacyAmounts::convert($valeur ?? 0, $this->organisations->currency()->getCode());

        if ($montant === null || $montant->minor < 0 || $montant->minor > self::MONTANT_MAX) {
            $import->anomaly('announces', $id, "{$nom} hors limites : non repris");

            return null;
        }

        if ($montant->rounded) {
            $import->anomaly('announces', $id, "{$nom} à décimales arrondi à la précision de la devise");
        }

        return $montant->minor === 0 ? null : $montant->minor;
    }

    private function entier(LegacyImport $import, int $id, string $nom, int $valeur, int $maximum): ?int
    {
        if ($valeur > $maximum) {
            $import->anomaly('announces', $id, "{$nom} hors limites : non repris");
        }

        return $valeur >= 1 && $valeur <= $maximum ? $valeur : null;
    }

    private function texte(LegacyImport $import, int $id, string $nom, string $valeur, int $maximum): ?string
    {
        $propre = str_replace(["\r\n", "\r", "\t"], ["\n", "\n", ' '], $valeur);
        $propre = trim((string) preg_replace('/<\/?[a-z][^>]*>|[<>]|[^\P{Cc}\n]|\p{Cf}/iu', '', $propre));

        if (mb_strlen($propre) > $maximum) {
            $import->anomaly('announces', $id, "{$nom} tronqué à {$maximum} caractères");
            $propre = rtrim(mb_substr($propre, 0, $maximum));
        }

        return $propre === '' ? null : $propre;
    }
}
