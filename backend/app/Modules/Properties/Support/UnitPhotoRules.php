<?php

declare(strict_types=1);

namespace App\Modules\Properties\Support;

final class UnitPhotoRules
{
    public const int MAX_PER_UNIT = 12;

    public const int MAX_KILOBYTES = 8192;

    public const int CAPTION_LENGTH = 160;

    public const array TYPES = ['image/jpeg', 'image/png', 'image/webp'];
}
