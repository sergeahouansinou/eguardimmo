<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Support;

use App\Modules\Recovery\Data\DebtRowData;
use Carbon\CarbonImmutable;

final class DebtRowShape
{
    /**
     * @return array<string, mixed>
     */
    public static function of(DebtRowData $r, CarbonImmutable $today): array
    {
        $ligne = $r->line;
        $suivi = $r->followUp;

        return [
            'party' => ['id' => $ligne->partyId, 'name' => $r->partyName],
            'lease' => ['id' => $ligne->leaseId, 'reference' => $r->leaseReference],
            'unit' => $r->unit === null ? null : [
                'id' => $r->unit->id,
                'reference' => $r->unit->reference,
                'address' => $r->unit->address,
                'property' => ['id' => $r->unit->propertyId, 'name' => $r->unit->propertyName],
            ],
            'mandant' => $r->mandantPartyId === null ? null : ['party_id' => $r->mandantPartyId, 'name' => $r->mandantName],
            'outstanding' => ApiShapes::money($ligne->outstanding),
            'items' => count($ligne->receivables),
            'oldest_due_date' => $ligne->oldestDueDate,
            'days_overdue' => $ligne->caseId !== null || $ligne->oldestDueDate === null ? null : Aging::days($ligne->oldestDueDate, $today),
            'has_account' => $r->hasAccount,
            'reminders' => ['count' => $suivi->reminders, 'last_on' => $suivi->lastReminderOn],
            'next_step' => $suivi->nextStep?->value,
            'case' => $suivi->caseId === null ? null : [
                'id' => $suivi->caseId,
                'number' => $suivi->caseNumber,
                'status' => $suivi->caseStatus?->value,
                'closed_on' => $suivi->closedOn,
                'procedure' => $suivi->procedure,
            ],
        ];
    }
}
