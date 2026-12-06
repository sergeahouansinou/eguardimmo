<?php

declare(strict_types=1);

namespace App\Modules\Documents\Legacy;

use FilesystemIterator;
use RecursiveDirectoryIterator;
use RecursiveIteratorIterator;
use RuntimeException;
use SplFileInfo;

/**
 * Copie des fichiers de l'ancien serveur : storage/app dans storage-app/, public/uploads dans public-uploads/.
 */
final class LegacyFileIndex
{
    /** @var array<string, list<string>> nom de fichier => chemins relatifs */
    private array $parNom = [];

    private function __construct(private readonly string $racine)
    {
        $fichiers = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($racine, FilesystemIterator::SKIP_DOTS));

        foreach ($fichiers as $fichier) {
            if ($fichier instanceof SplFileInfo && $fichier->isFile() && ! $fichier->isLink()) {
                $this->parNom[$fichier->getFilename()][] = substr($fichier->getPathname(), strlen($racine) + 1);
            }
        }
    }

    public static function open(string $racine): self
    {
        $reel = $racine === '' ? false : realpath($racine);

        if ($reel === false || ! is_dir($reel)) {
            throw new RuntimeException("Dossier des fichiers repris introuvable : {$racine}.");
        }

        return new self($reel);
    }

    public function absolute(string $relatif): string
    {
        return $this->racine.'/'.$relatif;
    }

    /**
     * @return list<string> chemins relatifs des fichiers du dossier et de ses sous-dossiers
     */
    public function in(string $dossier): array
    {
        $trouves = [];

        foreach ($this->parNom as $chemins) {
            foreach ($chemins as $chemin) {
                if (str_starts_with($chemin, $dossier.'/')) {
                    $trouves[] = $chemin;
                }
            }
        }

        sort($trouves);

        return $trouves;
    }

    /**
     * Chemin relatif du fichier désigné par l'ancienne base : chemin exact, sinon nom unique dans les dossiers préférés, puis partout.
     *
     * @param  list<string>  $dossiers
     */
    public function locate(string $stocke, array $dossiers): ?string
    {
        $valeur = self::normaliser($stocke);

        if ($valeur === null) {
            return null;
        }

        foreach (["storage-app/{$valeur}", "storage-app/private/{$valeur}", "storage-app/public/{$valeur}", $valeur] as $candidat) {
            if (in_array($candidat, $this->parNom[basename($candidat)] ?? [], true)) {
                return $candidat;
            }
        }

        $homonymes = $this->parNom[basename($valeur)] ?? [];
        $originaux = array_values(array_filter($homonymes, fn (string $chemin): bool => ! in_array('thumbnails', explode('/', $chemin), true)));

        foreach ($dossiers as $dossier) {
            $dedans = $this->seul(array_values(array_filter($originaux, fn (string $chemin): bool => str_starts_with($chemin, $dossier.'/'))));

            if ($dedans !== null) {
                return $dedans;
            }
        }

        return $this->seul($originaux) ?? $this->seul($homonymes);
    }

    /**
     * @param  list<string>  $chemins
     */
    private function seul(array $chemins): ?string
    {
        if ($chemins === []) {
            return null;
        }

        sort($chemins);
        $empreintes = array_unique(array_map(fn (string $chemin): string => (string) hash_file('sha256', $this->absolute($chemin)), $chemins));

        return count($empreintes) === 1 ? $chemins[0] : null;
    }

    public function missingReason(string $stocke): string
    {
        $valeur = self::normaliser($stocke);

        if ($valeur === null) {
            return 'chemin invalide';
        }

        return count($this->parNom[basename($valeur)] ?? []) > 1 ? 'plusieurs fichiers du même nom : rattachement impossible' : 'fichier absent de la reprise';
    }

    private static function normaliser(string $stocke): ?string
    {
        $valeur = ltrim((string) preg_replace('#^https?://[^/]+/#i', '', trim($stocke)), '/');
        $valeur = (string) preg_replace('#^(public/)?uploads/#', 'public-uploads/', $valeur);
        $valeur = (string) preg_replace('#^storage/#', 'storage-app/public/', $valeur);

        if ($valeur === '' || str_contains($valeur, "\0") || in_array('..', explode('/', $valeur), true)) {
            return null;
        }

        return $valeur;
    }
}
