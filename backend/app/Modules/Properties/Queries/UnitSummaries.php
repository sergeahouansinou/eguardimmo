<?php

declare(strict_types=1);

namespace App\Modules\Properties\Queries;

use App\Modules\Catalog\Enums\UnitTypeSemantic;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Properties\Data\PortfolioUnitData;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\Enums\ErrorCode;
use App\Modules\Properties\Models\Property;
use App\Modules\Properties\Models\Unit;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Support\Str;

final readonly class UnitSummaries
{
    public function __construct(
        private Units $units,
        private TermDirectory $termes,
    ) {}

    public function one(string $id): UnitData
    {
        return $this->toData([$this->units->get($id)])[0];
    }

    /**
     * @return list<PortfolioUnitData>
     */
    public function portfolio(): array
    {
        return $this->withMedia($this->units->allActive());
    }

    public function portfolioUnit(string $id): PortfolioUnitData
    {
        return $this->withMedia([$this->units->get($id, withPhotos: true)])[0];
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, UnitData> par identifiant
     */
    public function many(array $ids): array
    {
        $ids = array_values(array_unique($ids));

        if ($ids === []) {
            return [];
        }

        if (array_filter($ids, fn (string $id): bool => ! Str::isUuid($id)) !== []) {
            throw ErrorCode::UnitNotFound->problem();
        }

        $unites = Unit::query()->with('property')->whereIn('id', $ids)->get()->keyBy('id');

        $resultat = [];

        foreach ($this->toData(array_map(fn (string $id): Unit => $unites->get($id) ?? throw ErrorCode::UnitNotFound->problem(), $ids)) as $donnee) {
            $resultat[$donnee->id] = $donnee;
        }

        return $resultat;
    }

    /**
     * Tous les lots du bien, archivés compris : un lot archivé a pu être occupé pendant la période. Lève property_not_found hors de l'organisation courante.
     *
     * @return list<UnitData>
     */
    public function ofProperty(string $propertyId): array
    {
        if (! Str::isUuid($propertyId) || ! Property::query()->whereKey($propertyId)->exists()) {
            throw ErrorCode::PropertyNotFound->problem();
        }

        return $this->toData(array_values(Unit::query()->with('property')->where('property_id', $propertyId)->orderBy('reference')->orderBy('id')->get()->all()));
    }

    /**
     * @param  list<Unit>  $unites  chargés avec leurs photos résumées
     * @return list<PortfolioUnitData>
     */
    private function withMedia(array $unites): array
    {
        $donnees = $this->toData($unites);
        $types = $this->termes->findMany(array_map(fn (Unit $unite): string => $unite->unit_type_term_id, $unites), VocabularyKey::UnitType);

        return array_map(fn (Unit $unite, UnitData $donnee): PortfolioUnitData => new PortfolioUnitData(
            unit: $donnee,
            unitTypeLabel: $types[$unite->unit_type_term_id]->label(),
            characteristics: $unite->characteristics,
            coverPhotoId: $unite->cover_photo_id,
            photoCount: $unite->photos_count,
        ), $unites, $donnees);
    }

    /**
     * @param  list<Unit>  $unites
     * @return list<UnitData>
     */
    private function toData(array $unites): array
    {
        (new Collection($unites))->loadMissing('property');
        $types = $this->termes->findMany(array_map(fn (Unit $unite): string => $unite->unit_type_term_id, $unites), VocabularyKey::UnitType);

        return array_map(function (Unit $unite) use ($types): UnitData {
            $type = $types[$unite->unit_type_term_id];

            return new UnitData(
                id: $unite->id,
                propertyId: $unite->property_id,
                propertyName: $unite->property->name,
                address: $unite->property->address,
                reference: $unite->reference,
                unitTypeTermId: $type->id,
                unitTypeKey: $type->key,
                unitTypeSemantic: $type->semanticKey === null ? null : UnitTypeSemantic::tryFrom($type->semanticKey),
                floor: $unite->floor,
                surfaceHundredths: $unite->surface_hundredths,
                parentUnitId: $unite->parent_unit_id,
                isArchived: $unite->archived_at !== null,
            );
        }, $unites);
    }
}
