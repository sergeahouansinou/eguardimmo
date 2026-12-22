<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ContractStatus;
use App\Modules\Maintenance\Queries\DueContracts;
use App\Modules\Maintenance\Support\ContractLocks;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Throwable;

final readonly class ExpireContracts
{
    public function __construct(
        private CurrentOrganization $contexte,
        private DueContracts $echus,
        private ContractLocks $verrous,
        private RecordAudit $audit,
    ) {}

    /**
     * Tâche quotidienne : un contrat actif dont la fin est passée est reconduit tacitement par périodes d'un an (jusqu'à dépasser le jour) s'il le prévoit, sinon il expire.
     * Rejouable : un contrat déjà traité n'est plus échu. Une organisation en échec n'arrête pas les autres.
     *
     * @return array{expired: int, renewed: int, failures: list<string>}
     */
    public function handle(CarbonImmutable $jour): array
    {
        $bilan = ['expired' => 0, 'renewed' => 0, 'failures' => []];

        foreach ($this->echus->organizations($jour) as $organisation) {
            try {
                $this->contexte->run($organisation, function () use ($jour, &$bilan): void {
                    foreach ($this->echus->ids($jour) as $id) {
                        match ($this->traiter($id, $jour)) {
                            'expired' => $bilan['expired']++,
                            'renewed' => $bilan['renewed']++,
                            default => null,
                        };
                    }
                });
            } catch (Throwable $erreur) {
                report($erreur);
                $bilan['failures'][] = "{$organisation} : {$erreur->getMessage()}";
            }
        }

        return $bilan;
    }

    private function traiter(string $id, CarbonImmutable $jour): string
    {
        return DB::transaction(function () use ($id, $jour): string {
            $contrat = $this->verrous->contract($id);

            if ($contrat->status !== ContractStatus::Active || $contrat->ends_on === null || $contrat->ends_on->toDateString() >= $jour->toDateString()) {
                return 'ignored';
            }

            if ($contrat->auto_renew) {
                $fin = CarbonImmutable::parse($contrat->ends_on->toDateString())->addYear();

                while ($fin->lessThan($jour)) {
                    $fin = $fin->addYear();
                }

                $contrat->forceFill(['ends_on' => $fin->toDateString(), 'lock_version' => $contrat->lock_version + 1])->save();
                $this->audit->handle('maintenance.contract.auto_renewed', subject: $contrat, metadata: ['ends_on' => $fin->toDateString()]);

                return 'renewed';
            }

            $contrat->forceFill(['status' => ContractStatus::Expired, 'lock_version' => $contrat->lock_version + 1])->save();
            $this->audit->handle('maintenance.contract.expired', subject: $contrat);

            return 'expired';
        });
    }
}
