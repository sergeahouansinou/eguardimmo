<?php

declare(strict_types=1);

namespace App\Modules\Planning\Support;

use App\Modules\Planning\Data\PersonData;

final class PersonPayload
{
    /**
     * @return array{user_id: string, name: string|null, active: bool}
     */
    public static function of(PersonData $p): array
    {
        return ['user_id' => $p->userId, 'name' => $p->name, 'active' => $p->active];
    }
}
