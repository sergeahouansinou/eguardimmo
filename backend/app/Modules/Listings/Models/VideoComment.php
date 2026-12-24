<?php

declare(strict_types=1);

namespace App\Modules\Listings\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

/**
 * Donnée du voyageur, sans organisation : un commentaire supprimé reste en base, masqué, avec ses réponses.
 *
 * @property string $id
 * @property string $video_id
 * @property string $user_id
 * @property string|null $parent_id
 * @property string $body
 * @property Carbon $created_at
 */
final class VideoComment extends Model
{
    use HasUuids;
    use SoftDeletes;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id'];
}
