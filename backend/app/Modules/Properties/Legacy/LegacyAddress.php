<?php

declare(strict_types=1);

namespace App\Modules\Properties\Legacy;

use App\Shared\Countries\CountryRegistry;
use App\Shared\Legacy\LegacyImport;
use Illuminate\Support\Str;
use stdClass;

final class LegacyAddress
{
    private const string INCONNUE = 'Non renseignée';

    /**
     * Les coordonnées de l'ancienne base ne sont jamais reprises : une partie est factice.
     *
     * @return array{line1: string, line2: null, postal_code: string, city: string, country: string}
     */
    public function of(LegacyImport $import, stdClass $annonce, string $paysAgence): array
    {
        $ancienId = (int) $annonce->id;

        /** @var stdClass|null $adresse */
        $adresse = $import->source('addresses')->where('id', $annonce->address_id)->first();
        $lire = fn (string $colonne): string => Str::squish((string) ($adresse->{$colonne} ?? ''));

        $voie = implode(' ', array_unique(array_filter([$lire('sub_thoroughfare'), $lire('thoroughfare')], fn (string $v): bool => $v !== '')));
        $rue = $this->premier([$lire('street'), $voie, $lire('name')]);
        $ville = $this->premier([$lire('locality'), $lire('sub_administrative_area'), $lire('administrative_area')]);
        $pays = Str::upper($lire('iso_country_code'));
        $pays = preg_match('/^[A-Z]{2}$/', $pays) === 1 ? $pays : $paysAgence;
        $codePostal = $lire('postal_code');

        if (in_array(Str::upper($codePostal), ['N/A', 'NA', '-'], true) || mb_strlen($codePostal) > 20) {
            $codePostal = '';
        }

        if ($rue === '') {
            $import->anomaly('announces', $ancienId, 'rue absente : adresse à compléter');
        }

        if ($ville === '') {
            $import->anomaly('announces', $ancienId, 'ville absente : adresse à compléter');
        }

        if ($codePostal === '') {
            $import->anomaly('announces', $ancienId, 'code postal absent ou factice : à compléter');
        }

        if (preg_match('/^Emplacement\b/iu', $lire('name')) === 1) {
            $import->anomaly('announces', $ancienId, 'adresse générée automatiquement par l\'ancienne application : à vérifier');

            if ($pays !== $paysAgence) {
                $import->anomaly('announces', $ancienId, 'pays d\'une adresse générée différent de celui de l\'agence : à vérifier');
            }
        }

        if (CountryRegistry::find($pays) === null) {
            $import->anomaly('announces', $ancienId, 'pays du bien non ouvert dans la nouvelle application : à vérifier');
        }

        return [
            'line1' => $this->borner($import, $ancienId, $rue === '' ? self::INCONNUE : $rue, 200),
            'line2' => null,
            'postal_code' => $codePostal,
            'city' => $this->borner($import, $ancienId, $ville === '' ? self::INCONNUE : $ville, 100),
            'country' => $pays,
        ];
    }

    /**
     * @param  list<string>  $valeurs
     */
    private function premier(array $valeurs): string
    {
        foreach ($valeurs as $valeur) {
            if ($valeur !== '') {
                return $valeur;
            }
        }

        return '';
    }

    private function borner(LegacyImport $import, int $ancienId, string $valeur, int $maximum): string
    {
        if (mb_strlen($valeur) <= $maximum) {
            return $valeur;
        }

        $import->anomaly('announces', $ancienId, 'adresse tronquée à la longueur permise');

        return rtrim(mb_substr($valeur, 0, $maximum));
    }
}
