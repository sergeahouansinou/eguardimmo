<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

/**
 * Responsables et état de la liste de contrôle lus une fois pour toute une page de plans.
 */
final readonly class PlanLookups
{
    /**
     * @param  array<string, string>  $assignees  nom par identifiant de compte
     * @param  array<string, array<int, bool>>  $done  par plan, état de chaque position dans la dernière intervention générée
     */
    public function __construct(
        public array $assignees,
        public array $done,
    ) {}
}
