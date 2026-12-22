<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Donnée du voyageur, sans organisation : la clé est le couple (compte, vidéo).
 *
 * @property string $id
 * @property string $video_id
 * @property string $user_id
 */
final class VideoShare extends Model
{
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];
}
