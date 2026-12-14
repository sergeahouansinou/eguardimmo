<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Resources;

use App\Modules\Recovery\Enums\ReminderOutcome;
use App\Modules\Recovery\Models\RecoveryReminderBatch;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property RecoveryReminderBatch $resource
 */
final class ReminderBatchResource extends JsonResource
{
    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_map(fn (array $r): array => [
            'lease_id' => $r['lease_id'],
            'party_id' => $r['party_id'],
            'status' => $r['status'],
            'reminded_on' => $r['reminded_on'],
            'case_id' => $r['case_id'],
        ], $this->resource->results);
    }

    /**
     * @return array<string, mixed>
     */
    public function with(Request $request): array
    {
        $compte = array_fill_keys(array_map(fn (ReminderOutcome $o): string => $o->value, ReminderOutcome::cases()), 0);

        foreach ($this->resource->results as $resultat) {
            $compte[$resultat['status']]++;
        }

        return ['meta' => $compte];
    }
}
