<?php

declare(strict_types=1);

namespace App\Modules\Geography\Queries;

use App\Modules\Geography\Data\CityData;
use App\Modules\Geography\Models\City;
use Illuminate\Database\Eloquent\Builder;

final class Places
{
    public const int LIMITE = 10;

    /**
     * Correspondance par préfixe sur le nom ou le code postal ; les jokers de LIKE saisis par le client sont neutralisés.
     *
     * @return list<CityData>
     */
    public function search(string $terme, int $limite = self::LIMITE): array
    {
        $prefixe = str_replace(['!', '%', '_'], ['!!', '!%', '!_'], trim($terme)).'%';

        $villes = City::query()
            ->with('country')
            ->where(fn (Builder $q) => $q->whereRaw("name like ? escape '!'", [$prefixe])->orWhereRaw("postal_code like ? escape '!'", [$prefixe]))
            ->orderBy('name')
            ->orderBy('postal_code')
            ->limit($limite)
            ->get()
            ->map(self::data(...));

        return array_values($villes->all());
    }

    public function bySlug(string $slug): ?CityData
    {
        $ville = City::query()->with('country')->where('slug', $slug)->first();

        return $ville === null ? null : self::data($ville);
    }

    public function named(string $codePays, string $nom): ?CityData
    {
        $ville = City::query()->with('country')
            ->where('slug', str($nom)->slug()->toString())
            ->whereHas('country', fn (Builder $q) => $q->where('code', $codePays))
            ->first();

        return $ville === null ? null : self::data($ville);
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, CityData> par identifiant
     */
    public function many(array $ids): array
    {
        $resultat = [];

        foreach (City::query()->with('country')->whereIn('id', $ids)->get() as $ville) {
            $resultat[$ville->id] = self::data($ville);
        }

        return $resultat;
    }

    /**
     * @return list<string> identifiants des communes dont le centre est dans le rectangle
     */
    public function idsWithin(float $sud, float $ouest, float $nord, float $est): array
    {
        return array_values(City::query()
            ->whereBetween('latitude', [$sud, $nord])
            ->whereBetween('longitude', [$ouest, $est])
            ->pluck('id')
            ->map(fn (mixed $id): string => (string) $id)
            ->all());
    }

    private static function data(City $ville): CityData
    {
        return new CityData($ville->id, $ville->slug, $ville->name, $ville->postal_code === '' ? null : $ville->postal_code, (string) $ville->country?->code, $ville->region, (float) $ville->latitude, (float) $ville->longitude);
    }
}
