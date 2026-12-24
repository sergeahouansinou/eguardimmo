<?php

declare(strict_types=1);

namespace App\Modules\Leases;

use App\Modules\Leases\Actions\SupersedeSignatureRequests;
use App\Modules\Leases\Console\ExpireSignatureRequestsCommand;
use App\Modules\Leases\Console\FlagUnacknowledgedNoticesCommand;
use App\Modules\Leases\Console\VerifyLeasesCommand;
use App\Modules\Leases\Http\Middleware\PrivateResponse;
use App\Modules\Leases\Legacy\ImportLeases;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseDocument;
use App\Modules\Leases\Models\LeaseInsuranceSubmission;
use App\Modules\Leases\Models\LeaseNoticeRequest;
use App\Modules\Leases\Models\LeaseParty;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use App\Modules\Leases\Models\LeaseTerm;
use App\Modules\Leases\Models\LeaseUnit;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Legacy\LegacyImportRegistry;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Routing\Router;
use Illuminate\Support\ServiceProvider;

final class LeasesServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        $this->loadViewsFrom(__DIR__.'/Views', 'leases');
        $this->app->make(Router::class)->aliasMiddleware('leases.private', PrivateResponse::class);

        Relation::enforceMorphMap([
            'lease' => Lease::class,
            'lease_unit' => LeaseUnit::class,
            'lease_party' => LeaseParty::class,
            'lease_term' => LeaseTerm::class,
            'lease_document' => LeaseDocument::class,
            'lease_insurance_submission' => LeaseInsuranceSubmission::class,
            'lease_notice_request' => LeaseNoticeRequest::class,
            'lease_signature_request' => LeaseSignatureRequest::class,
        ]);

        Lease::saved(function (Lease $bail): void {
            if (! $bail->wasRecentlyCreated && $bail->wasChanged(['lock_version', 'status', 'archived_at'])) {
                $this->app->make(SupersedeSignatureRequests::class)->handle($bail);
            }
        });

        $this->app->make(LegacyImportRegistry::class)->register('leases', 500, fn (LegacyImport $import) => $this->app->make(ImportLeases::class)->handle($import));

        if ($this->app->runningInConsole()) {
            $this->commands([VerifyLeasesCommand::class, FlagUnacknowledgedNoticesCommand::class, ExpireSignatureRequestsCommand::class]);
        }
    }
}
