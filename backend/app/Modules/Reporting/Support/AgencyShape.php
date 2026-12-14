<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Parties\Enums\PartyKind;
use App\Modules\Reporting\Data\AgencyDebtData;
use App\Modules\Reporting\Data\AgencyUnitData;

/**
 * Formes communes des réponses mandants et mandats.
 */
final class AgencyShape
{
    public const array TYPES = ['individual', 'civil_company', 'joint_ownership', 'company'];

    /**
     * « Type de mandant » : particulier, société civile, indivision ou autre société.
     */
    public static function type(PartyContactCardData $partie): string
    {
        return match (true) {
            $partie->kind === PartyKind::Person => 'individual',
            $partie->legalFormKey === 'joint_ownership' => 'joint_ownership',
            $partie->legalFormKey === 'sci', $partie->legalFormKey === 'sc' => 'civil_company',
            default => 'company',
        };
    }

    /**
     * @return array<string, mixed>
     */
    public static function mandant(PartyContactCardData $partie): array
    {
        return [
            'id' => $partie->id,
            'display_name' => $partie->displayName,
            'type' => self::type($partie),
            'legal_form' => $partie->legalFormKey === null ? null : ['key' => $partie->legalFormKey, 'label' => $partie->legalFormLabel],
            'email' => $partie->email,
            'is_archived' => $partie->isArchived,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public static function unit(AgencyUnitData $lot): array
    {
        return [
            'id' => $lot->unit->id,
            'reference' => $lot->unit->reference,
            'property' => ['id' => $lot->unit->propertyId, 'name' => $lot->unit->propertyName],
            'address' => $lot->unit->address,
            'unit_type' => ['key' => $lot->unit->unitTypeKey, 'semantic_key' => $lot->unit->unitTypeSemantic?->value],
            'surface_hundredths' => $lot->unit->surfaceHundredths,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public static function letting(AgencyUnitData $lot): array
    {
        return [
            'unit' => self::unit($lot),
            'lease' => $lot->leaseId === null ? null : ['id' => $lot->leaseId, 'reference' => $lot->leaseReference],
            'tenants' => self::tenants($lot),
            'rent_total' => $lot->rent === null ? null : Amount::of($lot->rent),
            'state' => match (true) {
                $lot->leaseId === null => 'vacant',
                $lot->debt !== null => 'debt',
                default => 'up_to_date',
            },
            'debt' => self::debt($lot->debt),
        ];
    }

    /**
     * @return list<array{id: string, display_name: string}>
     */
    public static function tenants(AgencyUnitData $lot): array
    {
        return array_map(fn (string $id, string $nom): array => ['id' => $id, 'display_name' => $nom], array_keys($lot->tenants), array_values($lot->tenants));
    }

    /**
     * @return array{amount: array{amount: int, currency: string}, oldest_due_date: string, days_late: int, installments: int}|null
     */
    public static function debt(?AgencyDebtData $dette): ?array
    {
        return $dette === null ? null : [
            'amount' => Amount::of($dette->amount),
            'oldest_due_date' => $dette->oldestDueDate,
            'days_late' => $dette->daysLate,
            'installments' => $dette->installments,
        ];
    }
}
