<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Resources;

use App\Modules\Organizations\Data\OwnershipTransferData;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * `stats` reste null : le nombre de biens et de locataires relève de modules que Organizations n'appelle pas (ADR 0047).
 *
 * @property OwnershipTransferData $resource
 */
final class OwnershipTransferResource extends JsonResource
{
    public static $wrap = 'data';

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $transfert = $this->resource;
        $moi = (string) $request->user()?->getAuthIdentifier();
        $destinataire = $transfert->toUserId === $moi;

        return [
            'id' => $transfert->id,
            'status' => $transfert->status->value,
            'viewer' => $destinataire ? 'recipient' : 'owner',
            'can_respond' => $destinataire && $transfert->status === OwnershipTransferStatus::Pending,
            'organization' => [
                'id' => $transfert->organizationId,
                'name' => $transfert->organizationName,
                'logo' => $transfert->organizationLogoUrl,
                'stats' => null,
            ],
            'from' => ['name' => $transfert->fromName, 'email' => $transfert->fromEmail],
            'to' => ['name' => $transfert->toName, 'email' => $transfert->toEmail],
            'reason' => $transfert->reason,
            'refusal_reason' => $transfert->refusalReason,
            'initiated_at' => $transfert->initiatedAt->toIso8601String(),
            'expires_at' => $transfert->expiresAt->toIso8601String(),
            'responded_at' => $transfert->respondedAt?->toIso8601String(),
        ];
    }
}
