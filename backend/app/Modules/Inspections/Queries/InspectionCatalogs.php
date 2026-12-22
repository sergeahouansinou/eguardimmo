<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Queries;

use App\Modules\Inspections\Data\CatalogEntryData;
use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Enums\ErrorCode;
use App\Modules\Inspections\Models\InspectionCatalogEntry;
use App\Modules\Inspections\Support\InspectionCatalog;
use Illuminate\Support\Str;

final readonly class InspectionCatalogs
{
    /**
     * Le catalogue de base, puis les entrées de l'organisation dans l'ordre de leur création.
     *
     * @return list<CatalogEntryData>
     */
    public function list(CatalogKind $kind): array
    {
        $propres = InspectionCatalogEntry::query()->where('kind', $kind->value)->orderBy('created_at')->orderBy('id')->get()
            ->map(fn (InspectionCatalogEntry $e): CatalogEntryData => self::data($e))->all();

        return [...InspectionCatalog::entries($kind), ...$propres];
    }

    /**
     * Une entrée de base répond 409 (immuable), une entrée inconnue ou d'une autre organisation 404.
     */
    public function custom(CatalogKind $kind, string $id): InspectionCatalogEntry
    {
        if (InspectionCatalog::isSystemId($id)) {
            throw InspectionCatalog::systemId($id, $kind) ? ErrorCode::InspectionCatalogSystem->problem() : ErrorCode::InspectionCatalogNotFound->problem();
        }

        return (Str::isUuid($id) ? InspectionCatalogEntry::query()->where('kind', $kind->value)->find($id) : null) ?? throw ErrorCode::InspectionCatalogNotFound->problem();
    }

    public function count(): int
    {
        return InspectionCatalogEntry::query()->count();
    }

    public function nameTaken(CatalogKind $kind, string $nom, ?string $exceptId = null): bool
    {
        $cle = InspectionCatalog::key($nom);

        return InspectionCatalog::nameTaken($kind, $nom)
            || InspectionCatalogEntry::query()->where('kind', $kind->value)->where('name_key', $cle)->when($exceptId !== null, fn ($q) => $q->whereKeyNot($exceptId))->exists();
    }

    public static function data(InspectionCatalogEntry $entree): CatalogEntryData
    {
        return new CatalogEntryData($entree->id, $entree->kind, $entree->name, $entree->floor, false);
    }
}
