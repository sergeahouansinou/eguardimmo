<?php

declare(strict_types=1);

use Illuminate\Support\Facades\Schema;

/**
 * Colonnes lues en SQL par Reporting dans les tables des autres modules (`Support/Reading`) : un renommage casse ce test, pas un écran.
 *
 * @return array<string, list<string>>
 */
function colonnesLues(): array
{
    return [
        'payout_holds' => ['released_at'],
        'payout_items' => ['status'],
        'mandates' => ['id', 'reference', 'status', 'ends_on', 'mandant_party_id', 'archived_at'],
        'certificates' => ['id', 'replaces_id', 'expires_on', 'subject_type', 'subject_id', 'certificate_type_term_id', 'issuer_party_id'],
        'leases' => ['id', 'status', 'starts_on', 'ends_on', 'payment_method', 'duration_months', 'tacit_renewal', 'jurisdiction_data', 'signed_file_id', 'notice_given_by', 'archived_at', 'reference', 'notice_departure_on'],
        'lease_units' => ['lease_id', 'unit_id', 'valid_from', 'valid_to', 'is_main'],
        'units' => ['id', 'archived_at', 'reference', 'property_id', 'unit_type_term_id'],
        'properties' => ['id', 'name', 'address'],
        'interventions' => ['id', 'reference', 'status'],
        'invoice_allocations' => ['id', 'intervention_id'],
        'recovery_cases' => ['id', 'lease_id', 'status'],
        'recovery_acts' => ['case_id', 'type'],
        'installments' => ['lease_id', 'party_id', 'status', 'due_date'],
        'bank_statement_lines' => ['state', 'booking_date'],
        'rent_receipts' => ['number', 'lease_id', 'issued_on', 'voided_at'],
        'lease_parties' => ['lease_id', 'party_id', 'role', 'valid_from', 'valid_to', 'guarantees_party_id'],
        'lease_terms' => ['lease_id', 'reason', 'valid_from'],
        'lease_notice_requests' => ['id', 'lease_id', 'party_id', 'reason_key', 'requested_departure_on', 'earliest_departure_on', 'received_on', 'status', 'created_at'],
        'parties' => ['id', 'archived_at', 'anonymized_at', 'display_name', 'company_name', 'profession', 'kind'],
        'party_contact_categories' => ['id', 'party_id', 'contact_category_term_id'],
        'listings' => ['status', 'unit_id'],
        'library_documents' => ['id', 'stored_file_id', 'archived_at', 'kind', 'description', 'lock_version', 'created_at'],
        'stored_files' => ['id', 'subject_type', 'subject_id', 'display_name', 'mime_type', 'size_bytes', 'scan_status'],
        'conversations' => ['party_id', 'kind'],
        'inspections' => ['lease_id'],
        'rent_payments' => ['id', 'received_on'],
        'rent_payment_allocations' => ['installment_id', 'payment_id', 'reversed_at'],
        'lease_insurance_submissions' => ['id', 'lease_id', 'status'],
        'lease_insurance_reminders' => ['lease_id', 'sent_at'],
        'lease_documents' => ['stored_file_id', 'revoked_at'],
        'mandate_documents' => ['mandate_id', 'stored_file_id', 'shared_at', 'revoked_at'],
        'contact_points' => ['party_id', 'type', 'value', 'is_primary'],
        'property_contacts' => ['party_id', 'property_id', 'unit_id'],
    ];
}

it('chaque table lue par Reporting existe avec ses colonnes et son organization_id', function (string $table, array $colonnes): void {
    expect(Schema::hasTable($table))->toBeTrue("table {$table}")
        ->and(Schema::hasColumns($table, [...$colonnes, 'organization_id']))->toBeTrue("colonnes de {$table}");
})->with(fn () => array_map(fn (array $c): array => $c, array_map(null, array_keys(colonnesLues()), array_values(colonnesLues()))));

it('toute table lue par Reporting dans une autre table figure au contrat de schéma', function (): void {
    $sources = array_merge(...array_map(fn (string $d): array => glob($d.'/*.php') ?: [], [app_path('Modules/Reporting/Queries'), app_path('Modules/Reporting/Queries/Cards'), app_path('Modules/Reporting/Queries/Finance'), app_path('Modules/Reporting/Queries/Registers'), app_path('Modules/Reporting/Queries/Tenancy'), app_path('Modules/Reporting/Support'), app_path('Modules/Reporting/Support/Finance')]));
    $lues = [];

    foreach ($sources as $fichier) {
        preg_match_all("/(?:lecture|reading)->table\('([a-z_]+)'/", (string) file_get_contents($fichier), $m);
        $lues = [...$lues, ...$m[1]];
    }

    expect(count(array_unique($lues)))->toBeGreaterThan(8)->and(array_values(array_diff(array_unique($lues), array_keys(colonnesLues()))))->toBe([]);
});

it('les tables propres à Reporting portent organization_id et leurs clés d\'unicité', function (): void {
    foreach (['management_reports', 'management_report_lines', 'management_report_sequences', 'reporting_mandant_locks'] as $table) {
        expect(Schema::hasColumn($table, 'organization_id'))->toBeTrue($table);
    }

    $index = collect(Schema::getIndexes('management_reports'))->filter(fn (array $i): bool => $i['unique'])->map(fn (array $i): string => implode(',', $i['columns']))->all();

    expect($index)->toContain('organization_id,number')->toContain('organization_id,idempotency_key')->toContain('organization_id,open_key')->toContain('organization_id,rectification_key');
});
