<?php

declare(strict_types=1);

namespace Tests\Feature\Listings;

use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingVideo;
use App\Modules\Listings\Support\VideoRules;
use App\Modules\Organizations\Models\Organization;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Properties\PropertiesContext as C;

/**
 * Petits conteneurs valides construits octet par octet : assez pour être reconnus (libmagic) et lus (durée), sans vidéo binaire en fixture.
 */
final class VideoContext
{
    public static function box(string $type, string $contenu): string
    {
        return pack('N', 8 + strlen($contenu)).$type.$contenu;
    }

    public static function mp4(int $secondes = 12, string $marque = 'isom', int $charge = 2048): string
    {
        $mvhd = self::box('mvhd', pack('N', 0).pack('N', 0).pack('N', 0).pack('N', 1000).pack('N', $secondes * 1000).str_repeat("\0", 80));

        return self::box('ftyp', $marque.pack('N', 0).$marque.'isom').self::box('moov', $mvhd).self::box('mdat', str_repeat("\x01", $charge));
    }

    public static function mp4SansDuree(): string
    {
        return self::box('ftyp', 'isom'.pack('N', 0).'isom').self::box('mdat', str_repeat("\x01", 512));
    }

    public static function webm(?float $secondes = 8.0): string
    {
        $element = fn (string $id, string $contenu): string => $id.pack('N', 0x10000000 | strlen($contenu)).$contenu;
        $info = $element("\x2A\xD7\xB1", pack('N', 1_000_000)).($secondes === null ? '' : $element("\x44\x89", pack('E', $secondes * 1000)));
        $entete = $element("\x1A\x45\xDF\xA3", "\x42\x82\x84webm");

        return $entete.$element("\x18\x53\x80\x67", $element("\x15\x49\xA9\x66", $info).$element("\xEC", str_repeat("\x01", 512)));
    }

    /**
     * WebM à la façon d'un enregistreur : segment et cluster de taille inconnue, titre dans `Info`, tags avant et après le cluster.
     */
    public static function webmAvecMetadonnees(string $secret): string
    {
        $element = fn (string $id, string $contenu): string => $id.pack('N', 0x10000000 | strlen($contenu)).$contenu;
        $inconnue = "\x01\xFF\xFF\xFF\xFF\xFF\xFF\xFF";
        $info = $element("\xBF", 'crc!').$element("\x7B\xA9", $secret).$element("\x44\x89", pack('E', 8000.0));
        $tags = $element("\x12\x54\xC3\x67", $element("\x73\x73", $secret));
        $cluster = "\x1F\x43\xB6\x75".$inconnue.$element("\xA3", 'image-conservee');

        return $element("\x1A\x45\xDF\xA3", "\x42\x82\x84webm")
            ."\x18\x53\x80\x67".$inconnue.$element("\x15\x49\xA9\x66", $info).$tags.$cluster.$tags;
    }

    public static function envoi(string $contenu, string $nom = 'visite.mp4'): UploadedFile
    {
        $chemin = (string) tempnam(sys_get_temp_dir(), 'vid');
        file_put_contents($chemin, $contenu);

        return new UploadedFile($chemin, $nom, null, null, true);
    }

    /**
     * Vidéo en base avec son fichier sur le disque factice, comme après un dépôt réel.
     *
     * @param  array<string, mixed>  $attributs
     */
    public static function deposee(Organization $organisation, Listing $annonce, array $attributs = [], ?string $contenu = null): ListingVideo
    {
        $contenu ??= self::mp4(30, 'isom', 10_000);

        $video = C::dans($organisation, fn (): ListingVideo => ListingVideo::factory()->create([
            'listing_id' => $annonce->id,
            'uploaded_by' => $organisation->created_by_user_id,
            'size_bytes' => strlen($contenu),
            ...$attributs,
        ]));
        Storage::disk(VideoRules::DISK)->put($video->path, $contenu);

        return $video;
    }
}
