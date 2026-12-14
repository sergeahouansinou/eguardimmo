<?php

declare(strict_types=1);

namespace App\Modules\Rent\Queries;

use App\Modules\Accounting\Enums\ItemType;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Rent\Data\UnpaidInstallmentData;
use App\Modules\Rent\Enums\InstallmentStatus;
use App\Modules\Rent\Models\Installment;
use App\Modules\Rent\Support\Currencies;
use App\Modules\Rent\Support\Settlement;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;

final readonly class UnpaidInstallments
{
    public const int MAX_PAGE = 500;

    public function __construct(
        private CurrentOrganization $organisation,
        private Settlement $reglement,
        private LedgerReader $lecteur,
    ) {}

    /**
     * Échéances appelées, non soldées, dont la date est dépassée à $asOf (jour compris : échue le jour même ne l'est pas),
     * par identifiant croissant. $leaseId limite à un bail.
     *
     * @return list<UnpaidInstallmentData>
     */
    public function overdue(CarbonImmutable $asOf, ?string $leaseId, ?string $afterId, int $limit): array
    {
        $this->organisation->id();

        $echeances = Installment::query()
            ->whereIn('status', array_map(fn (InstallmentStatus $s): string => $s->value, InstallmentStatus::open()))
            ->where('due_date', '<', $asOf->toDateString())
            ->when($leaseId !== null, fn ($q) => $q->where('lease_id', (string) $leaseId))
            ->when($afterId !== null && Str::isUuid($afterId), fn ($q) => $q->where('id', '>', (string) $afterId))
            ->orderBy('id')
            ->limit(max(1, min($limit, self::MAX_PAGE)))
            ->get();
        $restes = $this->reglement->outstanding(array_values($echeances->all()));

        return array_values($echeances->map(fn (Installment $e): UnpaidInstallmentData => new UnpaidInstallmentData(
            $e->id,
            $e->lease_id,
            $e->party_id,
            $e->period_start->toDateString(),
            $e->period_end->toDateString(),
            $e->due_date->toDateString(),
            $e->status,
            $e->total_amount,
            $restes[$e->id],
        ))->all());
    }

    /**
     * Échéances appelées au plus tard à $asOf, échues ou non, avec le reste dû au grand livre à cette date ; une échéance
     * soldée à cette date reste dans la liste avec un reste nul, pour que la pagination par identifiant ne s'arrête pas.
     *
     * @return list<UnpaidInstallmentData>
     */
    public function calledAsOf(CarbonImmutable $asOf, ?string $afterId, int $limit): array
    {
        $this->organisation->id();

        $lendemain = $asOf->addDay()->toDateString();
        $echeances = Installment::query()
            ->where('issued_on', '<', $lendemain)
            ->where(fn ($q) => $q->whereNull('cancelled_on')->orWhere('cancelled_on', '>=', $lendemain))
            ->when($afterId !== null && Str::isUuid($afterId), fn ($q) => $q->where('id', '>', (string) $afterId))
            ->orderBy('id')
            ->limit(max(1, min($limit, self::MAX_PAGE)))
            ->get();
        $restes = [];

        foreach ($echeances->groupBy('currency') as $devise => $groupe) {
            $restes += $this->lecteur->outstandingMany(ItemType::Installment, array_values(array_map(strval(...), $groupe->modelKeys())), Currencies::of((string) $devise), $asOf);
        }

        return array_values($echeances->map(fn (Installment $e): UnpaidInstallmentData => new UnpaidInstallmentData(
            $e->id,
            $e->lease_id,
            $e->party_id,
            $e->period_start->toDateString(),
            $e->period_end->toDateString(),
            $e->due_date->toDateString(),
            $e->status,
            $e->total_amount,
            $restes[$e->id],
        ))->all());
    }
}
