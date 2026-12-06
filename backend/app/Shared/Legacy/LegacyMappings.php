<?php

declare(strict_types=1);

namespace App\Shared\Legacy;

use Illuminate\Support\Facades\DB;

final class LegacyMappings
{
    private const string TABLE = 'legacy_mappings';

    public function find(string $sourceTable, int|string $sourceId, string $target): ?string
    {
        $cible = DB::table(self::TABLE)
            ->where('source_table', $sourceTable)
            ->where('source_id', (string) $sourceId)
            ->where('target', $target)
            ->value('target_id');

        return is_string($cible) ? $cible : null;
    }

    public function remember(string $module, string $sourceTable, int|string $sourceId, string $target, string $targetId): void
    {
        DB::table(self::TABLE)->insert([
            'source_table' => $sourceTable,
            'source_id' => (string) $sourceId,
            'target' => $target,
            'target_id' => $targetId,
            'module' => $module,
            'imported_at' => now(),
        ]);
    }
}
