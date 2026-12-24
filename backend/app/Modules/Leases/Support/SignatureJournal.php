<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Models\LeaseSignatureEvent;
use App\Modules\Leases\Models\LeaseSignatureRequest;

/**
 * Écrit le journal de preuve de la signature d'un bail ; à appeler dans la transaction de l'acte.
 */
final class SignatureJournal
{
    /**
     * @param  array<string, mixed>|null  $data  jamais de motif libre ni de nom : empreintes, versions, issue
     */
    public function record(LeaseSignatureRequest $demande, SignatureEventKind $genre, ?string $acteurId, ?ProofContext $contexte = null, ?string $empreinte = null, ?array $data = null): void
    {
        LeaseSignatureEvent::query()->create([
            'signature_request_id' => $demande->id,
            'kind' => $genre,
            'actor_user_id' => $acteurId,
            'ip' => $contexte?->ip,
            'user_agent' => $contexte?->userAgent === null ? null : mb_substr($contexte->userAgent, 0, 255),
            'reauth_method' => $contexte?->reauthMethod,
            'document_sha256' => $empreinte,
            'data' => $data,
            'occurred_at' => now(),
        ]);
    }
}
