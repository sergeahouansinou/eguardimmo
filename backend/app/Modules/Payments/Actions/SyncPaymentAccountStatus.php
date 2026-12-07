<?php

declare(strict_types=1);

namespace App\Modules\Payments\Actions;

use App\Modules\Payments\Enums\PaymentAccountStatus;
use App\Modules\Payments\Models\PaymentAccount;
use App\Modules\Payments\Queries\PaymentAccounts;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

final readonly class SyncPaymentAccountStatus
{
    public function __construct(
        private PaymentAccounts $comptes,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    /**
     * État du compte connecté tel que le PSP le notifie : seule source qui ouvre ou ferme le paiement en ligne de l'organisation. Un compte
     * inconnu (créé hors eGuardImmo) est ignoré.
     */
    public function handle(string $provider, string $accountId, PaymentAccountStatus $statut): void
    {
        $compte = $this->comptes->byProviderAccount($provider, $accountId);

        if ($compte === null) {
            return;
        }

        $this->contexte->run($compte->organization_id, fn () => DB::transaction(function () use ($compte, $statut): void {
            $verrouille = PaymentAccount::query()->whereKey($compte->id)->lockForUpdate()->firstOrFail();
            $etaitPret = $verrouille->status === PaymentAccountStatus::Ready;

            if ($verrouille->status === $statut) {
                return;
            }

            $verrouille->forceFill([
                'status' => $statut,
                'onboarded_at' => $statut === PaymentAccountStatus::Ready ? ($verrouille->onboarded_at ?? now()) : $verrouille->onboarded_at,
            ])->save();

            if ($statut === PaymentAccountStatus::Ready) {
                $this->audit->handle('payments.account.onboarded', null, ['provider' => $verrouille->provider], $verrouille);
            } elseif ($etaitPret) {
                $this->audit->handle('payments.account.restricted', null, ['provider' => $verrouille->provider, 'status' => $statut->value], $verrouille);
            }
        }));
    }
}
