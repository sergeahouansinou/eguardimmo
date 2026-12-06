<?php

declare(strict_types=1);

namespace App\Shared\Legacy;

/**
 * Rapport de reprise : compteurs et identifiants de l'ancienne base, jamais de donnée personnelle.
 */
final class LegacyReport
{
    /** @var array<string, array{imported: int, existing: int, rejected: int}> */
    private array $counts = [];

    /** @var array<string, array<string, list<string>>> */
    private array $rejections = [];

    /** @var array<string, array<string, list<string>>> */
    private array $anomalies = [];

    public function imported(string $table, string $target): void
    {
        $this->count($table, $target, 'imported');
    }

    public function existing(string $table, string $target): void
    {
        $this->count($table, $target, 'existing');
    }

    public function rejected(string $table, string $target, int|string $sourceId, string $reason): void
    {
        $this->count($table, $target, 'rejected');
        $this->rejections[$table][$reason][] = (string) $sourceId;
    }

    public function anomaly(string $table, int|string $sourceId, string $reason): void
    {
        $this->anomalies[$table][$reason][] = (string) $sourceId;
    }

    /**
     * @return array<string, array{imported: int, existing: int, rejected: int}>
     */
    public function counts(): array
    {
        return $this->counts;
    }

    /**
     * @return array<string, array<string, list<string>>>
     */
    public function rejections(): array
    {
        return $this->rejections;
    }

    /**
     * @return array<string, array<string, list<string>>>
     */
    public function anomalies(): array
    {
        return $this->anomalies;
    }

    /**
     * @return array{counts: array<string, array{imported: int, existing: int, rejected: int}>, rejections: array<string, array<string, list<string>>>, anomalies: array<string, array<string, list<string>>>}
     */
    public function toArray(): array
    {
        return ['counts' => $this->counts, 'rejections' => $this->rejections, 'anomalies' => $this->anomalies];
    }

    /**
     * @param  'imported'|'existing'|'rejected'  $issue
     */
    private function count(string $table, string $target, string $issue): void
    {
        $cle = "{$table} → {$target}";
        $this->counts[$cle] ??= ['imported' => 0, 'existing' => 0, 'rejected' => 0];
        $this->counts[$cle][$issue]++;
    }
}
