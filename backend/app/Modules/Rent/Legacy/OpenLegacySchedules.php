<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Rent\Models\RentSchedule;
use App\Modules\Rent\Support\BillingCalendar;
use App\Shared\Legacy\LegacyImport;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use stdClass;

/**
 * Échéancier de chaque bail repris : la génération ne démarre qu'après la dernière période de l'ancienne application.
 * Suppose le contexte de l'organisation du bail.
 */
final readonly class OpenLegacySchedules
{
    /**
     * @param  list<stdClass>  $avis  anciens avis du bail
     */
    public function handle(LegacyImport $import, LegacyRentLease $bail, array $avis, CarbonImmutable $today): void
    {
        DB::transaction(function () use ($import, $bail, $avis, $today): void {
            if (RentSchedule::query()->where('lease_id', $bail->lease->id)->exists()) {
                return;
            }

            $depart = CarbonImmutable::parse($bail->lease->startsOn)->startOfDay();
            $depart = BillingCalendar::firstOfMonth($depart->greaterThan($today) ? $depart : $today);
            $fins = array_filter(array_map(fn (stdClass $a): ?string => LegacyRentValues::date($a->month_end) ?? LegacyRentValues::date($a->month_start), $avis));

            if ($fins !== []) {
                $suite = CarbonImmutable::parse(max($fins))->addDay()->startOfDay();
                $mois = BillingCalendar::firstOfMonth($suite);

                if (! $mois->equalTo($suite)) {
                    $mois = $mois->addMonthNoOverflow();

                    if ($mois->greaterThan($depart)) {
                        $import->anomaly('user_announce', $bail->legacyId, 'Périodes décalées du mois civil : les jours avant le prochain 1er du mois ne seront pas appelés.');
                    }
                }

                $depart = $mois->greaterThan($depart) ? $mois : $depart;
            }

            $date = now()->format('Y-m-d H:i:s.u');

            DB::table('rent_schedules')->insert([
                'id' => (string) Str::uuid7(),
                'organization_id' => $bail->organizationId,
                'lease_id' => $bail->lease->id,
                'billing_from' => $depart->toDateString(),
                'created_at' => $date,
                'updated_at' => $date,
            ]);
        });
    }
}
