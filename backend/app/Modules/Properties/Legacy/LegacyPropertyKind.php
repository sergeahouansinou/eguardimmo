<?php

declare(strict_types=1);

namespace App\Modules\Properties\Legacy;

use App\Modules\Properties\Enums\PropertyType;
use Illuminate\Support\Str;

final readonly class LegacyPropertyKind
{
    private const array CORRESPONDANCES = [
        'appartement' => [PropertyType::Building, 'apartment'],
        'apartment' => [PropertyType::Building, 'apartment'],
        'studio' => [PropertyType::Building, 'studio'],
        'loft' => [PropertyType::Building, 'apartment'],
        'boutique' => [PropertyType::Building, 'commercial_premises'],
        'shop' => [PropertyType::Building, 'commercial_premises'],
        'restaurant' => [PropertyType::Building, 'commercial_premises'],
        'hotel' => [PropertyType::Building, 'commercial_premises'],
        'villa' => [PropertyType::House, 'house'],
        'maison' => [PropertyType::House, 'house'],
        'maison individuelle' => [PropertyType::House, 'house'],
        'house' => [PropertyType::House, 'house'],
        'terrain' => [PropertyType::Building, 'land'],
        'land' => [PropertyType::Building, 'land'],
        'immeuble' => [PropertyType::Building, 'apartment', 'immeuble sans type de lot connu : lots repris en appartements, à vérifier'],
        'building' => [PropertyType::Building, 'apartment', 'immeuble sans type de lot connu : lots repris en appartements, à vérifier'],
    ];

    private function __construct(
        public PropertyType $type,
        public string $unitTypeKey,
        public ?string $warning,
    ) {}

    /**
     * Le libellé de l'ancien référentiel est un objet JSON par langue ; le français prime.
     */
    public static function fromLabel(string $libelle): ?self
    {
        $langues = json_decode($libelle, true);
        $candidats = is_array($langues) ? [$langues['fr'] ?? null, $langues['en'] ?? null] : [$libelle];

        foreach ($candidats as $candidat) {
            $correspondance = is_string($candidat) ? self::CORRESPONDANCES[Str::lower(Str::squish(Str::ascii($candidat)))] ?? null : null;

            if ($correspondance !== null) {
                return new self($correspondance[0], $correspondance[1], $correspondance[2] ?? null);
            }
        }

        return null;
    }
}
