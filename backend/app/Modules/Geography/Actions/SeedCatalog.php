<?php

declare(strict_types=1);

namespace App\Modules\Geography\Actions;

use App\Modules\Geography\Models\City;
use App\Modules\Geography\Models\Country;
use App\Modules\Geography\Support\FrenchCities;
use App\Modules\Geography\Support\FrenchDepartments;
use App\Modules\Geography\Support\OtherCities;
use App\Shared\Countries\CountryRegistry;
use Illuminate\Support\Facades\DB;

final class SeedCatalog
{
    public function handle(): void
    {
        DB::transaction(function (): void {
            foreach (CountryRegistry::all() as $pays) {
                Country::query()->updateOrCreate(['code' => $pays->code], ['name' => $pays->nameFr, 'labels' => $pays->labels()]);
            }

            $france = Country::query()->where('code', 'FR')->firstOrFail();

            foreach (FrenchCities::all() as [$nom, $codePostal, $latitude, $longitude]) {
                City::query()->updateOrCreate(
                    ['country_id' => $france->id, 'slug' => str($nom)->slug()->toString()],
                    ['name' => $nom, 'postal_code' => $codePostal, 'region' => FrenchDepartments::nameOfPostalCode($codePostal), 'latitude' => $latitude, 'longitude' => $longitude],
                );
            }

            $pays = Country::query()->pluck('id', 'code');

            foreach (OtherCities::all() as [$code, $nom, $region, $latitude, $longitude]) {
                City::query()->updateOrCreate(
                    ['country_id' => $pays[$code], 'slug' => str($nom)->slug()->toString()],
                    ['name' => $nom, 'postal_code' => '', 'region' => $region, 'latitude' => $latitude, 'longitude' => $longitude],
                );
            }
        });
    }
}
