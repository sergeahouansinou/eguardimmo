<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use Illuminate\Database\Query\Builder;
use Illuminate\Database\Query\JoinClause;

/**
 * Références lues pour le journal d'activité : jamais un nom de personne ni un montant.
 */
final readonly class AuditLabels
{
    public const array TYPES = ['lease', 'unit', 'property', 'mandate', 'invoice', 'intervention', 'expense', 'recovery_case', 'management_report', 'rent_receipt', 'rent_notice', 'installment', 'rent_payment', 'lease_attestation'];

    private const int MATCHES_MAX = 500;

    private const array DIRECT = [
        'lease' => ['leases', 'reference', 'Bail '],
        'property' => ['properties', 'name', ''],
        'mandate' => ['mandates', 'reference', 'Mandat '],
        'invoice' => ['invoices', 'number', 'Facture '],
        'intervention' => ['interventions', 'reference', 'Intervention '],
        'expense' => ['expenses', 'reference', 'Dépense '],
        'recovery_case' => ['recovery_cases', 'number', 'Dossier '],
        'management_report' => ['management_reports', 'number', 'Compte rendu '],
        'rent_receipt' => ['rent_receipts', 'number', 'Quittance '],
        'rent_notice' => ['rent_notices', 'number', 'Avis '],
        'lease_attestation' => ['lease_attestations', 'number', 'Attestation '],
    ];

    private const array THROUGH_LEASE = ['installment' => 'installments', 'rent_payment' => 'rent_payments'];

    public function __construct(private Reading $lecture) {}

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    public function labels(string $type, array $ids): array
    {
        [$requete, $alias, $colonne, $prefixe] = $this->source($type);
        $libelles = [];

        foreach ($requete->whereIn("{$alias}.id", $ids)->selectRaw("{$alias}.id as id, {$colonne} as valeur".($type === 'unit' ? ', p.name as site' : ''))->get() as $ligne) {
            if (! is_string($ligne->valeur) || $ligne->valeur === '') {
                continue;
            }

            $libelles[(string) $ligne->id] = $type === 'unit' ? "{$ligne->site} · {$ligne->valeur}" : $prefixe.$ligne->valeur;
        }

        return $libelles;
    }

    /**
     * @return list<string>
     */
    public function matching(string $type, string $terme): array
    {
        [$requete, $alias, $colonne] = $this->source($type);
        $colonnes = $type === 'unit' ? [$colonne, 'p.name'] : [$colonne];
        $requete->where(fn (Builder $q) => SqlSearch::orContains($q, $colonnes, mb_strtolower($terme)));

        return array_values(array_map(strval(...), $requete->limit(self::MATCHES_MAX)->pluck("{$alias}.id")->all()));
    }

    /**
     * @return array{Builder, literal-string, literal-string, string} requête, alias de l'identifiant, colonne du libellé, préfixe
     */
    private function source(string $type): array
    {
        if (isset(self::DIRECT[$type])) {
            [$table, $colonne, $prefixe] = self::DIRECT[$type];

            return [$this->lecture->table($table, 't'), 't', "t.{$colonne}", $prefixe];
        }

        if (isset(self::THROUGH_LEASE[$type])) {
            $requete = $this->lecture->table(self::THROUGH_LEASE[$type], 't')
                ->join('leases as l', fn (JoinClause $j) => $j->on('l.id', '=', 't.lease_id')->on('l.organization_id', '=', 't.organization_id'));

            return [$requete, 't', 'l.reference', 'Bail '];
        }

        $requete = $this->lecture->table('units', 't')
            ->join('properties as p', fn (JoinClause $j) => $j->on('p.id', '=', 't.property_id')->on('p.organization_id', '=', 't.organization_id'));

        return [$requete, 't', 't.reference', ''];
    }
}
