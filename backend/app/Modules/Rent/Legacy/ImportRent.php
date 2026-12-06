<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Support\Currencies;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use stdClass;

/**
 * Reprise des loyers (`receipts`, `payments`, ADR 0009) : les appels et encaissements sont rejoués au grand livre dans
 * l'ordre chronologique, sans événement, notification ni document.
 */
final readonly class ImportRent
{
    public function __construct(
        private CurrentOrganization $organisation,
        private LeaseDirectory $baux,
        private OpenLegacySchedules $echeanciers,
        private ImportLegacyReceipt $avis,
        private ImportLegacyPayment $paiements,
        private CompareLegacyBalance $soldes,
    ) {}

    public function handle(LegacyImport $import): void
    {
        $today = CarbonImmutable::today();
        /** @var array<int, stdClass> $avis */
        $avis = $import->source('receipts')->orderBy('id')->get()->keyBy('id')->all();
        /** @var list<stdClass> $paiements */
        $paiements = $import->source('payments')->orderBy('id')->get()->all();
        $baux = $this->leases($import);
        $parBail = [];

        foreach ($avis as $ligne) {
            $parBail[(int) $ligne->user_announce_id][] = $ligne;
        }

        foreach ($baux as $bail) {
            $this->organisation->run($bail->organizationId, fn () => $this->echeanciers->handle($import, $bail, $parBail[$bail->legacyId] ?? [], $today));
        }

        $appeles = $this->replay($import, $baux, $avis, $paiements);
        $this->checkSettlements($import, $appeles);

        foreach ($baux as $bail) {
            $this->organisation->run($bail->organizationId, fn () => $this->soldes->handle($import, $bail, $today));
        }
    }

    /**
     * @return array<int, LegacyRentLease> par identifiant de l'ancien bail
     */
    private function leases(LegacyImport $import): array
    {
        $baux = [];

        foreach ($import->source('user_announce')->orderBy('id')->get() as $ligne) {
            $id = (int) $ligne->id;
            $bail = $import->find('user_announce', $id, 'lease');
            $agence = $ligne->agency_id ?? $import->source('announces')->where('id', $ligne->announce_id)->value('agency_id');
            $organisation = $agence === null ? null : $import->find('agencies', (int) $agence, 'organization');

            if ($bail === null || $organisation === null) {
                continue;
            }

            $donnees = $this->organisation->run($organisation, fn () => $this->baux->find($bail));
            $baux[$id] = new LegacyRentLease($id, $organisation, $donnees, Currencies::of($donnees->currency));
        }

        return $baux;
    }

    /**
     * @param  array<int, LegacyRentLease>  $baux
     * @param  array<int, stdClass>  $avis
     * @param  list<stdClass>  $paiements
     * @return array<int, array{lease: LegacyRentLease, installment: string, paid: bool}> avis appelés par ce passage
     */
    private function replay(LegacyImport $import, array $baux, array $avis, array $paiements): array
    {
        $depots = array_values($import->source('payment_reasons')->whereIn('code', ImportLegacyPayment::DEPOSIT_REASONS)->pluck('id')
            ->map(fn (mixed $id): int => (int) $id)->all());
        $actives = [];

        foreach ($avis as $ligne) {
            if ($ligne->cancelled_at === null && ! (bool) $ligne->is_opening_balance) {
                $actives[$this->period($ligne)] = true;
            }
        }

        $appeles = [];

        foreach (LegacyRentTimeline::of($avis, $paiements, $depots) as $evenement) {
            $ligne = $evenement->row;
            $id = (int) $ligne->id;
            [$table, $cible] = $evenement->isPayment ? ['payments', 'payment'] : ['receipts', 'installment'];
            $lie = $evenement->isPayment && $ligne->receipt_id !== null ? ($avis[(int) $ligne->receipt_id] ?? null) : null;
            $ancienBail = $ligne->user_announce_id ?? $lie?->user_announce_id;
            $bail = $ancienBail === null ? null : ($baux[(int) $ancienBail] ?? null);

            if ($bail === null) {
                $import->reject($table, $id, $cible, match (true) {
                    $ancienBail !== null => 'Bail non repris.',
                    $evenement->isPayment => 'Paiement sans bail.',
                    default => 'Avis sans bail.',
                });

                continue;
            }

            if ($evenement->isPayment) {
                $this->organisation->run($bail->organizationId, fn (): ?string => $import->once($table, $id, $cible, function () use ($import, $bail, $ligne, $lie, $id): ?string {
                    if ($lie !== null && $lie->user_announce_id !== null && (int) $lie->user_announce_id !== $bail->legacyId) {
                        $import->anomaly('payments', $id, 'Paiement rattaché à l\'avis d\'un autre bail : lien ignoré.');
                        $lie = null;
                    }

                    return $this->paiements->handle($import, $bail, $ligne, $lie);
                }));

                continue;
            }

            if ($import->find($table, $id, $cible) !== null) {
                $import->report->existing($table, $cible);

                continue;
            }

            $echeance = $this->organisation->run($bail->organizationId, fn (): ?string => $import->once($table, $id, $cible, fn (): ?string => $this->avis->handle(
                $import,
                $bail,
                $evenement->row,
                CarbonImmutable::parse($evenement->date),
                isset($actives[$this->period($evenement->row)]),
            )));

            if ($echeance === null) {
                continue;
            }

            if ($evenement->early) {
                $import->anomaly('receipts', $id, 'Paiement antérieur à la saisie de l\'avis : appel daté du premier paiement.');
            }

            if ($bail->lease->status === LeaseStatus::Cancelled) {
                $import->anomaly('receipts', $id, 'Avis rattaché à un bail repris comme annulé.');
            }

            if ($ligne->cancelled_at === null) {
                $appeles[$id] = ['lease' => $bail, 'installment' => $echeance, 'paid' => (bool) $ligne->is_paid];
            }
        }

        return $appeles;
    }

    private function period(stdClass $avis): string
    {
        return $avis->user_announce_id.'|'.LegacyRentValues::date($avis->month_start);
    }

    /**
     * @param  array<int, array{lease: LegacyRentLease, installment: string, paid: bool}>  $appeles
     */
    private function checkSettlements(LegacyImport $import, array $appeles): void
    {
        foreach ($appeles as $id => ['lease' => $bail, 'installment' => $echeance, 'paid' => $payee]) {
            $soldee = $this->organisation->run(
                $bail->organizationId,
                fn (): bool => Installment::query()->findOrFail($echeance)->status === InstallmentStatus::Paid,
            );

            if ($payee && ! $soldee) {
                $import->anomaly('receipts', $id, 'Avis marqué payé sans paiements suffisants : un reste dû est repris.');
            } elseif (! $payee && $soldee) {
                $import->anomaly('receipts', $id, 'Avis non marqué payé mais soldé par les paiements repris.');
            }
        }
    }
}
