<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Support;

use App\Modules\Catalog\Enums\InterventionNatureSemantic;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Maintenance\Enums\EquipmentCategory;
use App\Modules\Maintenance\Enums\ErrorCode;

/**
 * Nature d'intervention d'une intervention générée : le sens système qui correspond à la catégorie de l'équipement, sinon « autre ».
 */
final class PlanNatures
{
    /** @var array<string, string> */
    private array $memo = [];

    public function __construct(private readonly TermDirectory $termes) {}

    public function termId(EquipmentCategory $categorie): string
    {
        $sens = match ($categorie) {
            EquipmentCategory::Plumbing => InterventionNatureSemantic::Plumbing,
            EquipmentCategory::Electrical => InterventionNatureSemantic::Electrical,
            EquipmentCategory::Hvac => InterventionNatureSemantic::Heating,
            default => InterventionNatureSemantic::Other,
        };

        return $this->memo[$sens->value] ??= $this->resolve($sens) ?? $this->resolve(InterventionNatureSemantic::Other) ?? throw ErrorCode::PlanNatureUnavailable->problem();
    }

    private function resolve(InterventionNatureSemantic $sens): ?string
    {
        return $this->termes->bySemanticKey(VocabularyKey::InterventionNature, $sens->value)[0]->id ?? null;
    }
}
