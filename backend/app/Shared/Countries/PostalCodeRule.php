<?php

declare(strict_types=1);

namespace App\Shared\Countries;

use Illuminate\Validation\Rule;

final class PostalCodeRule
{
    /**
     * Le code postal n'est exigé que si l'adresse est fournie et que son pays en utilise un.
     *
     * @return list<mixed>
     */
    public static function for(mixed $address): array
    {
        $country = is_array($address) ? ($address['country'] ?? null) : null;
        $required = is_array($address) && $address !== [] && CountryRegistry::requiresPostalCode(is_string($country) ? $country : '');

        return [Rule::requiredIf($required), 'nullable', 'string', 'max:20'];
    }
}
