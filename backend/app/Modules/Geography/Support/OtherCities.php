<?php

declare(strict_types=1);

namespace App\Modules\Geography\Support;

/**
 * Villes hors de France (référentiel de départ) : pays, nom, région, latitude, longitude du centre (OpenStreetMap). Sans code postal.
 */
final class OtherCities
{
    /**
     * @return list<array{string, string, string, string, string}>
     */
    public static function all(): array
    {
        return [
            ['BJ', 'Cotonou', 'Littoral', '6.367695', '2.425251'],
            ['BJ', 'Abomey-Calavi', 'Atlantique', '6.453864', '2.354245'],
            ['BJ', 'Porto-Novo', 'Ouémé', '6.499072', '2.625336'],
            ['BJ', 'Parakou', 'Borgou', '9.340016', '2.627826'],
            ['BJ', 'Ouidah', 'Atlantique', '6.360467', '2.084257'],
            ['BJ', 'Bohicon', 'Zou', '7.181633', '2.069568'],
            ['BJ', 'Abomey', 'Zou', '7.182001', '1.993632'],
            ['BJ', 'Djougou', 'Donga', '9.710668', '1.665161'],
            ['BJ', 'Natitingou', 'Atacora', '10.305151', '1.380855'],
            ['BJ', 'Kandi', 'Alibori', '11.131103', '2.932232'],
            ['BJ', 'Lokossa', 'Mono', '6.645852', '1.717140'],
            ['BJ', 'Allada', 'Atlantique', '6.665841', '2.151188'],
            ['BJ', 'Zè', 'Atlantique', '6.730784', '2.332907'],
            ['BJ', 'Tori-Bossito', 'Atlantique', '6.502478', '2.144170'],
            ['BJ', 'Sèmè-Kpodji', 'Ouémé', '6.381468', '2.604457'],
            ['BJ', 'Grand-Popo', 'Mono', '6.276375', '1.806720'],
            ['BJ', 'Savalou', 'Collines', '7.929732', '1.978095'],
            ['TG', 'Lomé', 'Maritime', '6.130419', '1.215829'],
            ['TG', 'Sokodé', 'Centrale', '8.983433', '1.143765'],
            ['TG', 'Kpalimé', 'Plateaux', '6.910657', '0.632398'],
            ['CM', 'Yaoundé', 'Centre', '3.868987', '11.521334'],
            ['CM', 'Douala', 'Littoral', '4.042939', '9.706202'],
            ['CI', 'Abidjan', 'Abidjan', '5.320357', '-4.016107'],
            ['CI', 'Bouaké', 'Vallée du Bandama', '7.689021', '-5.028355'],
            ['CA', 'Montréal', 'Québec', '45.503182', '-73.569807'],
        ];
    }
}
