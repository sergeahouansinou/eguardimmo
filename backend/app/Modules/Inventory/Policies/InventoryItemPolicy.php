<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Policies;

use App\Modules\Identity\Models\User;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Support\StockPermissions;

final readonly class InventoryItemPolicy
{
    public function __construct(private StockPermissions $droits) {}

    public function viewAny(User $user): bool
    {
        return $this->droits->canRead($user);
    }

    public function create(User $user): bool
    {
        return $this->droits->canWrite($user);
    }

    public function view(User $user, InventoryItem $article): bool
    {
        return $this->droits->canRead($user);
    }

    public function update(User $user, InventoryItem $article): bool
    {
        return $this->droits->canWrite($user);
    }
}
