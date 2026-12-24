<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Modules\Organizations\Enums\OwnershipTransferEventKind;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Models\OrganizationOwnershipTransferEvent;
use App\Shared\Audit\RecordAudit;
use App\Shared\Http\ConsoleRelay;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

final readonly class OwnershipTransferJournal
{
    public function __construct(private Request $requete, private RecordAudit $audit) {}

    public function record(OrganizationOwnershipTransfer $transfert, OwnershipTransferEventKind $genre, ?string $acteur): void
    {
        $ip = $acteur === null ? null : ConsoleRelay::ipClient($this->requete);
        $agent = $acteur === null ? null : $this->requete->userAgent();

        OrganizationOwnershipTransferEvent::query()->create([
            'transfer_id' => $transfert->id,
            'kind' => $genre,
            'actor_user_id' => $acteur,
            'ip_hash' => $ip === null || $ip === '' ? null : $this->audit->fingerprint($ip),
            'user_agent' => $agent === null || $agent === '' ? null : Str::limit($agent, 120, ''),
            'occurred_at' => now(),
        ]);
    }
}
