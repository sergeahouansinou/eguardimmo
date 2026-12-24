<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Enums;

enum ApplicationFileRole: string
{
    case IdentityDocument = 'identity_document';
    case IdentityPhoto = 'identity_photo';
    case Logo = 'logo';
    case RegistrationDocument = 'registration_document';

    public function required(): bool
    {
        return in_array($this, [self::IdentityDocument, self::Logo], true);
    }

    /**
     * @return list<string>
     */
    public function types(): array
    {
        return match ($this) {
            self::IdentityDocument, self::RegistrationDocument => ['application/pdf', 'image/jpeg', 'image/png', 'image/webp'],
            self::IdentityPhoto, self::Logo => ['image/jpeg', 'image/png', 'image/webp'],
        };
    }

    public function maxBytes(): int
    {
        return match ($this) {
            self::IdentityDocument, self::RegistrationDocument => 5 * 1024 * 1024,
            self::IdentityPhoto => 3 * 1024 * 1024,
            self::Logo => 2 * 1024 * 1024,
        };
    }
}
