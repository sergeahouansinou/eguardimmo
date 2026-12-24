<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Modules\Documents\PublicApi\AttachmentInspector;
use App\Modules\Documents\PublicApi\ImageScrubber;
use App\Modules\Organizations\Enums\ApplicationFileRole;
use App\Modules\Organizations\Enums\ErrorCode;
use finfo;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Throwable;

/**
 * Pièces d'une demande d'espace professionnel (pièce d'identité, logo, Kbis) : disque privé hors racine web, type lu sur le
 * contenu, nom régénéré, images réencodées sans EXIF. Aucune route ne les sert : seule l'équipe habilitée les consulte.
 */
final readonly class ApplicationFiles
{
    public const string DISK = 'organization_applications';

    private const array EXTENSIONS = [
        'application/pdf' => 'pdf',
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
    ];

    public function __construct(private AttachmentInspector $inspecteur, private ImageScrubber $nettoyeur) {}

    public static function typeOf(UploadedFile $fichier): ?string
    {
        $chemin = $fichier->getRealPath();
        $type = $chemin === false ? false : (new finfo(FILEINFO_MIME_TYPE))->file($chemin);

        return is_string($type) ? $type : null;
    }

    /**
     * @return string|null message de refus, null pour une pièce acceptée
     */
    public function refusal(ApplicationFileRole $role, UploadedFile $fichier): ?string
    {
        $chemin = $fichier->getRealPath();
        $type = self::typeOf($fichier);

        if ($chemin === false || $type === null || ! in_array($type, $role->types(), true)) {
            return 'Ce fichier n\'est pas une pièce acceptée.';
        }

        if ((int) $fichier->getSize() > $role->maxBytes()) {
            return 'Ce fichier est trop volumineux.';
        }

        if ($this->inspecteur->problem($chemin) !== null) {
            return 'Ce fichier n\'est pas une pièce acceptée.';
        }

        if ($type !== 'application/pdf') {
            $taille = @getimagesize($chemin);

            if ($taille === false || min($taille[0], $taille[1]) < 16 || max($taille[0], $taille[1]) > 4096) {
                return 'Cette image est illisible ou ses dimensions ne sont pas acceptées.';
            }
        }

        return null;
    }

    /**
     * @return array{path: string, original_name: string, mime_type: string, size_bytes: int, sha256: string}
     */
    public function put(UploadedFile $fichier, string $applicationId): array
    {
        $type = self::typeOf($fichier) ?? throw ErrorCode::ApplicationFileInvalid->problem();
        $source = (string) $fichier->getRealPath();
        $nettoye = $this->nettoyeur->applies($type) ? $this->nettoyeur->clean($source, $type) : null;
        $lu = $nettoye ?? $source;

        try {
            $chemin = $applicationId.'/'.Str::uuid7()->toString().'.'.self::EXTENSIONS[$type];
            $flux = fopen($lu, 'rb');

            if ($flux === false) {
                throw ErrorCode::ApplicationFileInvalid->problem();
            }

            try {
                Storage::disk(self::DISK)->put($chemin, $flux);
            } finally {
                fclose($flux);
            }

            return [
                'path' => $chemin,
                'original_name' => $this->inspecteur->displayName($fichier->getClientOriginalName(), $type),
                'mime_type' => $type,
                'size_bytes' => (int) filesize($lu),
                'sha256' => (string) hash_file('sha256', $lu),
            ];
        } finally {
            if ($nettoye !== null) {
                @unlink($nettoye);
            }
        }
    }

    /**
     * @param  list<string>  $chemins
     */
    public function discard(array $chemins): void
    {
        foreach ($chemins as $chemin) {
            try {
                Storage::disk(self::DISK)->delete($chemin);
            } catch (Throwable $erreur) {
                report($erreur);
            }
        }
    }
}
