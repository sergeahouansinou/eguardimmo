<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Data\MapBounds;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Http\Concerns\FiltersListings;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

final class MapListingsRequest extends FormRequest
{
    use FiltersListings;

    public const float SPAN_LATITUDE_MAX = 10.0;

    public const float SPAN_LONGITUDE_MAX = 15.0;

    private const string DEGRES = '/^-?\d{1,3}(\.\d{1,6})?$/D';

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            ...$this->filterRules(),
            'south' => ['required', 'string', 'regex:'.self::DEGRES, 'numeric', 'between:-90,90'],
            'north' => ['required', 'string', 'regex:'.self::DEGRES, 'numeric', 'between:-90,90'],
            'west' => ['required', 'string', 'regex:'.self::DEGRES, 'numeric', 'between:-180,180'],
            'east' => ['required', 'string', 'regex:'.self::DEGRES, 'numeric', 'between:-180,180'],
        ];
    }

    /**
     * Rectangle non vide et surface plafonnée : la carte n'est pas un moyen d'aspirer le catalogue.
     *
     * @return list<callable(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validateur): void {
            if ($validateur->errors()->hasAny(['south', 'north', 'west', 'east'])) {
                return;
            }

            $zone = $this->bounds();

            if ($zone->south >= $zone->north) {
                $validateur->errors()->add('south', 'Le sud doit être strictement au sud du nord.');
            } elseif ($zone->west >= $zone->east) {
                $validateur->errors()->add('west', 'L\'ouest doit être strictement à l\'ouest de l\'est.');
            } elseif ($zone->north - $zone->south > self::SPAN_LATITUDE_MAX || $zone->east - $zone->west > self::SPAN_LONGITUDE_MAX) {
                $validateur->errors()->add('north', 'La zone demandée est trop étendue : zoomez sur la carte.');
            }
        }];
    }

    public function bounds(): MapBounds
    {
        return new MapBounds(
            (float) $this->input('south'),
            (float) $this->input('west'),
            (float) $this->input('north'),
            (float) $this->input('east'),
        );
    }

    public function filters(): ListingFilters
    {
        return $this->listingFilters(ListingSort::Recent, 1, null);
    }
}
