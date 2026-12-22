<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Enums;

use App\Shared\Http\ApiProblem;

enum ErrorCode: string
{
    case ItemNotFound = 'inventory_item_not_found';
    case ItemInactive = 'inventory_item_inactive';
    case InsufficientStock = 'insufficient_stock';
    case LinkInvalid = 'inventory_link_invalid';
    case RangeInvalid = 'inventory_range_invalid';
    case QuantityTooLarge = 'inventory_quantity_too_large';

    public function problem(): ApiProblem
    {
        return new ApiProblem($this->value, $this->status(), $this->title(), $this->detail());
    }

    public function status(): int
    {
        return match ($this) {
            self::ItemNotFound => 404,
            self::ItemInactive => 409,
            self::InsufficientStock, self::LinkInvalid, self::RangeInvalid, self::QuantityTooLarge => 422,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::ItemNotFound => 'Article introuvable',
            self::ItemInactive => 'Article désactivé',
            self::InsufficientStock => 'Stock insuffisant',
            self::LinkInvalid => 'Lien invalide',
            self::RangeInvalid => 'Seuils incohérents',
            self::QuantityTooLarge => 'Quantité trop élevée',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::ItemNotFound => 'Cet article n\'existe pas dans votre organisation.',
            self::ItemInactive => 'Un article désactivé n\'accepte plus de mouvement : réactivez-le d\'abord.',
            self::InsufficientStock => 'La quantité demandée dépasse le stock disponible.',
            self::LinkInvalid => 'Le fournisseur, le bien ou le lot indiqué n\'existe pas dans votre organisation, ou ne correspond pas aux autres liens.',
            self::RangeInvalid => 'Le stock maximum doit être supérieur ou égal au stock minimum.',
            self::QuantityTooLarge => 'Le stock d\'un article ne peut pas dépasser 1 000 000 d\'unités.',
        };
    }
}
