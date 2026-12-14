<?php

declare(strict_types=1);

namespace App\Modules\Leases\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Enums\ErrorCode;
use App\Modules\Leases\Queries\Leases;
use App\Shared\Http\ApiProblem;

final readonly class RemindLeaseInsurances
{
    public function __construct(private Leases $baux, private RemindLeaseInsurance $relance) {}

    /**
     * Tous les baux sont résolus avant le premier envoi : un identifiant inconnu n'envoie rien. Un bail déjà relancé ou non
     * signé est écarté avec son motif ; chaque envoi garde sa propre transaction.
     *
     * @param  list<string>  $leaseIds
     * @return array{sent: list<string>, skipped: list<array{lease_id: string, code: string}>}
     */
    public function handle(array $leaseIds, User $acteur): array
    {
        $baux = array_map($this->baux->get(...), $leaseIds);
        $resultat = ['sent' => [], 'skipped' => []];

        foreach ($baux as $bail) {
            try {
                $this->relance->handle($bail, $acteur);
                $resultat['sent'][] = $bail->id;
            } catch (ApiProblem $probleme) {
                $code = ErrorCode::tryFrom($probleme->problemCode);

                if ($code !== ErrorCode::InsuranceReminderTooSoon && $code !== ErrorCode::InsuranceSubmissionNotAllowed) {
                    throw $probleme;
                }

                $resultat['skipped'][] = ['lease_id' => $bail->id, 'code' => $code->value];
            }
        }

        return $resultat;
    }
}
