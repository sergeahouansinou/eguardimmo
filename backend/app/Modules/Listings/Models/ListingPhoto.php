<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use App\Modules\Listings\Database\Factories\ListingPhotoFactory;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * Appartient à une annonce : l'accès passe toujours par l'annonce, publiée côté public, de l'organisation côté agence.
 *
 * @property string $id
 * @property string $listing_id
 * @property string $path
 * @property int $position
 */
#[UseFactory(ListingPhotoFactory::class)]
final class ListingPhoto extends Model
{
    /** @use HasFactory<ListingPhotoFactory> */
    use HasFactory;

    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];

    protected function casts(): array
    {
        return ['position' => 'integer'];
    }
}
