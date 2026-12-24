<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

/**
 * En-tête `Range` d'une lecture vidéo : une seule plage d'octets, bornée à CHUNK_BYTES pour qu'une lecture ne monopolise pas un processus.
 */
final readonly class VideoRange
{
    private function __construct(public int $start, public int $end) {}

    public function length(): int
    {
        return $this->end - $this->start + 1;
    }

    /**
     * Null sans en-tête : le fichier entier est servi. Une plage multiple, mal formée ou hors du fichier est insatisfaisable.
     *
     * @return self|false|null false quand la plage ne peut pas être servie
     */
    public static function parse(?string $entete, int $taille): self|false|null
    {
        if ($entete === null || trim($entete) === '') {
            return null;
        }

        if (preg_match('/^bytes=(\d*)-(\d*)$/D', trim($entete), $m) !== 1 || ($m[1] === '' && $m[2] === '') || $taille < 1) {
            return false;
        }

        if ($m[1] === '') {
            $suffixe = (int) $m[2];

            if ($suffixe < 1) {
                return false;
            }

            $debut = max(0, $taille - $suffixe);
            $fin = $taille - 1;
        } else {
            $debut = (int) $m[1];
            $fin = $m[2] === '' ? $taille - 1 : min((int) $m[2], $taille - 1);
        }

        if ($debut >= $taille || $fin < $debut) {
            return false;
        }

        return new self($debut, min($fin, $debut + VideoRules::CHUNK_BYTES - 1));
    }
}
