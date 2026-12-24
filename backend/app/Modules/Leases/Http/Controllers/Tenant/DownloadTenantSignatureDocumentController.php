<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Tenant;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Data\ProofContext;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Queries\TenantSignatureRequests;
use App\Modules\Leases\Support\ProofContexts;
use App\Modules\Leases\Support\SignatureDocuments;
use App\Modules\Leases\Support\SignatureJournal;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

final class DownloadTenantSignatureDocumentController
{
    public function __invoke(string $signature, Request $request, TenantSignatureRequests $demandes, SignatureDocuments $documents, SignatureJournal $journal, ProofContexts $contextes, CurrentOrganization $contexte, RecordAudit $audit): Response
    {
        /** @var User $user */
        $user = $request->user();
        $demande = $demandes->find($user->id, $signature) ?? throw ErrorCode::SignatureRequestNotFound->problem();
        $statut = $demandes->effectiveStatuses([$demande])[$demande->id];

        if (! in_array($statut, [SignatureRequestStatus::Pending, SignatureRequestStatus::Signed], true)) {
            throw ErrorCode::SignatureClosed->problem();
        }

        $contenu = $contexte->run($demande->organization_id, function () use ($demande, $documents, $journal, $request, $user, $audit, $statut): string {
            return DB::transaction(function () use ($demande, $documents, $journal, $request, $user, $audit, $statut): string {
                $pdf = $documents->verified($demande->document_file_id, $demande->document_sha256);

                if ($statut === SignatureRequestStatus::Pending) {
                    $journal->record($demande, SignatureEventKind::Viewed, $user->id, new ProofContext($request->ip(), $request->userAgent(), null), $demande->document_sha256);
                }

                $audit->handle('leases.signature_request.document_viewed', $user->id, [], $demande);

                return $pdf;
            });
        });

        return new Response($contenu, 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'inline; filename="'.preg_replace('/[^A-Za-z0-9._-]+/', '-', $demande->document_name).'"',
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
