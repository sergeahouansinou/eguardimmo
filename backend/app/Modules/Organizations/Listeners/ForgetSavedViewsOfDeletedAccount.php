<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Listeners;

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Organizations\Actions\DeleteSavedView;
use App\Modules\Organizations\Queries\SavedViews;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class ForgetSavedViewsOfDeletedAccount
{
    public function __construct(
        private SavedViews $vues,
        private CurrentOrganization $organisation,
        private DeleteSavedView $supprimer,
    ) {}

    public function handle(AccountDeleted $evenement): void
    {
        foreach ($this->vues->privateViewsEverywhere($evenement->userId) as $vue) {
            $this->organisation->run($vue->organization_id, fn () => $this->supprimer->handle($vue));
        }
    }
}
