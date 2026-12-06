<?php

declare(strict_types=1);

namespace App\Modules\Leases\Legacy;

use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Leases\Enums\BillingTiming;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Enums\Periodicity;
use App\Modules\Leases\Enums\TermChangeReason;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Support\LeaseSequence;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Écriture directe, sans les actions de création et de signature : elles émettraient événements et notifications et
 * imposeraient la date du jour. À appeler dans la transaction de la correspondance.
 */
final readonly class WriteLegacyLease
{
    public function __construct(
        private CurrentOrganization $organisation,
        private LeaseSequence $sequence,
        private TermDirectory $termes,
        private RecordAudit $audit,
    ) {}

    public function handle(LegacyLeasePlan $plan, int $legacyId): string
    {
        $id = (string) Str::uuid7($plan->createdAt);
        $dates = [
            'created_at' => $plan->createdAt->format('Y-m-d H:i:s.u'),
            'updated_at' => $plan->updatedAt->format('Y-m-d H:i:s.u'),
        ];
        $commun = ['organization_id' => $this->organisation->id(), 'lease_id' => $id];
        $fin = $plan->status === LeaseStatus::Terminated ? $plan->endsOn : null;

        DB::table('leases')->insert([
            'id' => $id,
            'organization_id' => $this->organisation->id(),
            'reference' => $this->sequence->next($plan->createdAt->year),
            'jurisdiction' => $plan->jurisdiction,
            'regime_key' => $plan->regimeKey,
            'status' => $plan->status->value,
            'starts_on' => $plan->startsOn,
            'duration_months' => $plan->durationMonths,
            'tacit_renewal' => $plan->tacitRenewal,
            'ends_on' => $plan->endsOn,
            'due_day' => $plan->dueDay,
            'periodicity' => Periodicity::Monthly->value,
            'billing_timing' => BillingTiming::Advance->value,
            'currency' => $plan->currency,
            'signed_on' => $plan->status === LeaseStatus::Cancelled ? null : min($plan->createdAt->toDateString(), $plan->startsOn),
            'notice_received_on' => $plan->notice['received'] ?? null,
            'notice_given_by' => isset($plan->notice) ? $plan->notice['by']->value : null,
            'notice_departure_on' => $plan->notice['departure'] ?? null,
            'termination_reason' => $plan->notice['reason'] ?? null,
            'jurisdiction_data' => '{}',
            'custom_fields' => '{}',
            'note' => $plan->note,
            'lock_version' => 1,
            'created_by_user_id' => $plan->authorId,
            ...$dates,
        ]);

        DB::table('lease_units')->insert([
            'id' => (string) Str::uuid7($plan->createdAt),
            ...$commun,
            'unit_id' => $plan->unitId,
            'is_main' => true,
            'valid_from' => $plan->startsOn,
            'valid_to' => $fin,
            ...$dates,
        ]);

        foreach ($plan->tenantPartyIds as $partie) {
            DB::table('lease_parties')->insert([
                'id' => (string) Str::uuid7($plan->createdAt),
                ...$commun,
                'party_id' => $partie,
                'role' => LeasePartyRole::Tenant->value,
                'joint_liability' => false,
                'valid_from' => $plan->startsOn,
                'valid_to' => $fin,
                ...$dates,
            ]);
        }

        foreach ($plan->amounts as $cle => $montant) {
            DB::table('lease_terms')->insert([
                'id' => (string) Str::uuid7($plan->createdAt),
                ...$commun,
                'component_term_id' => $this->component($cle),
                'amount' => $montant,
                'currency' => $plan->currency,
                'vat_bp' => 0,
                'indexed' => false,
                'valid_from' => $plan->startsOn,
                'valid_to' => $fin,
                'reason' => TermChangeReason::Initial->value,
                'created_by_user_id' => $plan->authorId,
                ...$dates,
            ]);
        }

        $this->audit->handle('leases.lease.imported', metadata: ['legacy_id' => $legacyId], subject: Lease::query()->findOrFail($id));

        return $id;
    }

    private function component(string $cle): string
    {
        foreach ($this->termes->list(VocabularyKey::LeaseComponent) as $terme) {
            if ($terme->isPlatform && $terme->key === $cle) {
                return $terme->id;
            }
        }

        throw new RuntimeException("Composante de bail absente du référentiel de plateforme : {$cle}.");
    }
}
