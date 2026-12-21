<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Queries\LeaseDetails;
use App\Modules\Leases\Support\LeaseContracts;
use App\Shared\Audit\RecordAudit;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

final class DownloadLeaseContractController
{
    public function __invoke(string $lease, Request $request, LeaseDetails $details, LeaseContracts $fiches, RecordAudit $audit): Response
    {
        /** @var User $user */
        $user = $request->user();
        $vue = $details->get($lease);
        $pdf = $fiches->pdf($vue);

        DB::transaction(fn () => $audit->handle('leases.lease.contract_downloaded', $user->id, [], $vue->lease));

        return new Response($pdf, 200, [
            'Content-Type' => 'application/pdf',
            'Content-Disposition' => 'inline; filename="'.LeaseContracts::filename($vue->lease->reference).'"',
        ]);
    }
}
