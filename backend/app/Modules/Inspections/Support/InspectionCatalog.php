<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Support;

use App\Modules\Inspections\Data\CatalogEntryData;
use App\Modules\Inspections\Enums\CatalogKind;
use Illuminate\Support\Str;

/**
 * Catalogue de base des suggestions de saisie : défini ici, identique pour toutes les organisations, jamais modifiable.
 */
final class InspectionCatalog
{
    private const ZONES = [
        'Entrée' => 0, 'Salon' => 0, 'Cuisine' => 0, 'Chambre 1' => 1, 'Salle de bain' => 1, 'Cave' => -1,
        'Chambre 2' => 1, 'WC' => 0, 'Couloir' => 0, 'Balcon ou terrasse' => 0, 'Garage' => -1,
    ];

    private const TYPES = [
        'Murs', 'Sol', 'Plafond', 'Fenêtres', 'Porte d\'entrée', 'Évier', 'Plaque de cuisson', 'Prise électrique',
        'Compteur d\'eau', 'Compteur d\'électricité', 'Compteur de gaz', 'Clés remises',
    ];

    public const SYSTEM_PREFIX = 'system:';

    /**
     * @return list<CatalogEntryData>
     */
    public static function entries(CatalogKind $kind): array
    {
        if ($kind === CatalogKind::Zone) {
            $zones = [];

            foreach (self::ZONES as $nom => $etage) {
                $zones[] = new CatalogEntryData(self::SYSTEM_PREFIX.Str::slug($nom), $kind, $nom, $etage, true);
            }

            return $zones;
        }

        return array_map(fn (string $nom): CatalogEntryData => new CatalogEntryData(self::SYSTEM_PREFIX.Str::slug($nom), $kind, $nom, null, true), self::TYPES);
    }

    public static function isSystemId(string $id): bool
    {
        return str_starts_with($id, self::SYSTEM_PREFIX);
    }

    public static function systemId(string $id, CatalogKind $kind): bool
    {
        foreach (self::entries($kind) as $entree) {
            if ($entree->id === $id) {
                return true;
            }
        }

        return false;
    }

    /**
     * Clé de comparaison des noms : sans accent, sans casse, espaces réduits (la collation MySQL fait de même).
     */
    public static function key(string $nom): string
    {
        return Str::of($nom)->squish()->ascii()->lower()->toString();
    }

    public static function nameTaken(CatalogKind $kind, string $nom): bool
    {
        $cle = self::key($nom);

        foreach (self::entries($kind) as $entree) {
            if (self::key($entree->name) === $cle) {
                return true;
            }
        }

        return false;
    }
}
