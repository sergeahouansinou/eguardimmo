<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum ActivityGroup: string
{
    case Money = 'money';
    case Rights = 'rights';
    case Documents = 'documents';

    /**
     * @return list<ActivityType>
     */
    public function types(): array
    {
        return match ($this) {
            self::Money => [ActivityType::Payment],
            self::Rights => [ActivityType::Rights, ActivityType::Security],
            self::Documents => [ActivityType::Document, ActivityType::Export],
        };
    }
}
