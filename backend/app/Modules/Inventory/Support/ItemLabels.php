<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Support;

use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;

/**
 * Noms des fournisseurs, biens et lots des articles, en un nombre de requêtes constant.
 */
final readonly class ItemLabels
{
    public function __construct(
        private PartyDirectory $parties,
        private UnitDirectory $lots,
    ) {}

    /**
     * @param  list<InventoryItem>  $articles
     * @return array{suppliers: array<string, string>, properties: array<string, string>, units: array<string, string>}
     */
    public function of(array $articles): array
    {
        $fournisseurs = $this->ids($articles, 'supplier_party_id');
        $biens = $this->ids($articles, 'property_id');
        $lots = $this->ids($articles, 'unit_id');

        return [
            'suppliers' => $fournisseurs === [] ? [] : array_map(fn ($fiche): string => $fiche->displayName, $this->parties->contactCards($fournisseurs)),
            'properties' => $biens === [] ? [] : $this->lots->propertyNames($biens),
            'units' => $lots === [] ? [] : array_map(fn ($lot): string => $lot->reference, $this->lots->findMany($lots)),
        ];
    }

    /**
     * @param  list<string|null>  $ids
     * @return array<string, string>
     */
    public function properties(array $ids): array
    {
        $ids = array_values(array_unique(array_filter($ids)));

        return $ids === [] ? [] : $this->lots->propertyNames($ids);
    }

    /**
     * @param  list<InventoryItem>  $articles
     * @return list<string>
     */
    private function ids(array $articles, string $colonne): array
    {
        return array_values(array_unique(array_filter(array_map(fn (InventoryItem $a): ?string => $a->{$colonne}, $articles))));
    }
}
