<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Documents\PublicApi\DocumentStore;
use App\Modules\Reporting\Enums\ErrorCode;
use App\Modules\Reporting\Models\LeaseAttestation;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Str;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class DownloadAttestationPdfController
{
    public function __invoke(string $attestation, DocumentStore $fichiers, RecordAudit $audit): StreamedResponse
    {
        $trouvee = (Str::isUuid($attestation) ? LeaseAttestation::query()->whereKey($attestation)->first() : null) ?? throw ErrorCode::AttestationNotFound->problem();
        $audit->handle('reporting.attestation.downloaded', subject: $trouvee, metadata: ['number' => $trouvee->number]);

        return $fichiers->stream($trouvee->stored_file_id);
    }
}
