<?php

declare(strict_types=1);

namespace App\Shared\Legacy;

use Closure;
use LogicException;

/**
 * Registre des reprises de l'ancienne application (ADR 0009) : chaque module reprend ses propres tables.
 */
final class LegacyImportRegistry
{
    /** @var array<string, array{order: int, optional: bool, importer: Closure(LegacyImport): void}> */
    private array $modules = [];

    /**
     * Une reprise optionnelle ne fait pas partie de « all » : elle se demande par son nom.
     *
     * @param  Closure(LegacyImport): void  $importer
     */
    public function register(string $module, int $order, Closure $importer, bool $optional = false): void
    {
        $this->modules[$module] = ['order' => $order, 'optional' => $optional, 'importer' => $importer];
    }

    /**
     * @return list<string>
     */
    public function modules(bool $withOptional = true): array
    {
        $retenus = array_filter($this->modules, fn (array $module): bool => $withOptional || ! $module['optional']);
        uasort($retenus, fn (array $a, array $b): int => $a['order'] <=> $b['order']);

        return array_keys($retenus);
    }

    public function run(string $module, LegacyImport $import): void
    {
        ($this->modules[$module]['importer'] ?? throw new LogicException("Aucune reprise enregistrée pour le module {$module}."))($import);
    }
}
