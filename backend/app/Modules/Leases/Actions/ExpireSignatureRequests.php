<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Queries\SignatureRequests;
use App\Modules\Leases\Support\SignatureJournal;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

final readonly class ExpireSignatureRequests
{
    public function __construct(
        private SignatureJournal $journal,
        private SignatureRequests $demandes,
        private CurrentOrganization $contexte,
    ) {}

    /**
     * Rejouable : seule une demande encore ouverte et échue est close.
     */
    public function handle(CarbonImmutable $now): int
    {
        $closes = 0;
        $organisations = $this->demandes->organizationsWithExpired($now);

        foreach ($organisations as $organisation) {
            $this->contexte->run($organisation, function () use ($now, &$closes): void {
                LeaseSignatureRequest::query()
                    ->where('status', SignatureRequestStatus::Pending->value)
                    ->where('expires_at', '<=', $now)
                    ->lazyById(100)
                    ->each(function (LeaseSignatureRequest $demande) use ($now, &$closes): void {
                        DB::transaction(function () use ($demande, $now, &$closes): void {
                            $verrouillee = LeaseSignatureRequest::query()->whereKey($demande->id)->lockForUpdate()->firstOrFail();

                            if ($verrouillee->status !== SignatureRequestStatus::Pending || $verrouillee->expires_at->greaterThan($now)) {
                                return;
                            }

                            $verrouillee->forceFill(['status' => SignatureRequestStatus::Expired, 'closed_at' => now()])->save();
                            $this->journal->record($verrouillee, SignatureEventKind::Expired, null, null, $verrouillee->document_sha256);
                            $closes++;
                        });
                    });
            });
        }

        return $closes;
    }
}
