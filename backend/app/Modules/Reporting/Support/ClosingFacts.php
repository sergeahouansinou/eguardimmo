<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use Carbon\CarbonImmutable;

/**
 * Faits de la liste de clôture, lus en SQL : des comptes, jamais un montant.
 */
final readonly class ClosingFacts
{
    public function __construct(private Reading $lecture) {}

    /**
     * @return array{called: int, upcoming: int} échéances du mois
     */
    public function installments(CarbonImmutable $month): array
    {
        $lues = $this->lecture->table('installments')
            ->where('due_date', '>=', $month->toDateString())->where('due_date', '<', $month->addMonth()->toDateString())
            ->where('status', '!=', 'cancelled')
            ->selectRaw('status, count(*) as total')->groupBy('status')->get();
        $appelees = 0;
        $aVenir = 0;

        foreach ($lues as $ligne) {
            if ((string) $ligne->status === 'upcoming') {
                $aVenir += (int) $ligne->total;
            } else {
                $appelees += (int) $ligne->total;
            }
        }

        return ['called' => $appelees, 'upcoming' => $aVenir];
    }

    /**
     * Retards à ce jour et suites engagées.
     *
     * @return array{tenants_late: int, leases_late: int, leases_without_case: int, recovery_cases: int, formal_notices: int}
     */
    public function arrears(CarbonImmutable $today): array
    {
        $retards = $this->lecture->table('installments')
            ->whereIn('status', ['issued', 'partially_paid'])->where('due_date', '<', $today->toDateString())
            ->select(['lease_id', 'party_id'])->distinct()->get();
        $baux = $retards->pluck('lease_id')->unique()->values()->all();
        $dossiers = $this->lecture->table('recovery_cases')->whereIn('status', ['open', 'in_plan'])->select(['id', 'lease_id'])->get();
        $mises = $dossiers->isEmpty() ? 0 : $this->lecture->table('recovery_acts')
            ->whereIn('case_id', $dossiers->pluck('id')->all())->where('type', 'formal_notice')
            ->distinct()->count('case_id');

        return [
            'tenants_late' => $retards->map(fn ($l): string => (string) ($l->party_id ?? $l->lease_id))->unique()->count(),
            'leases_late' => count($baux),
            'leases_without_case' => count(array_diff($baux, $dossiers->pluck('lease_id')->all())),
            'recovery_cases' => $dossiers->count(),
            'formal_notices' => $mises,
        ];
    }

    public function unmatchedStatementLines(CarbonImmutable $month): int
    {
        return $this->lecture->table('bank_statement_lines')
            ->where('state', 'unmatched')->where('booking_date', '<', $month->addMonth()->toDateString())
            ->count();
    }
}
