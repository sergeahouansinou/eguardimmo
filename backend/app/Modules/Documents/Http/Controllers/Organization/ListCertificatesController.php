<?php

declare(strict_types=1);

namespace App\Modules\Documents\Http\Controllers\Organization;

use App\Modules\Documents\Http\Requests\ListCertificatesRequest;
use App\Modules\Documents\Http\Resources\CertificateResource;
use App\Modules\Documents\Models\Certificate;
use App\Modules\Documents\Queries\Certificates;
use App\Modules\Documents\Support\IssuerNames;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListCertificatesController
{
    public function __invoke(ListCertificatesRequest $request, Certificates $pieces, IssuerNames $emetteurs): AnonymousResourceCollection
    {
        $page = $pieces->list($request->filters(), $request->perPage());
        $emetteurs->prime(array_values(array_filter(array_map(fn (Certificate $piece): ?string => $piece->issuer_party_id, $page->items()))));

        return CertificateResource::collection($page);
    }
}
