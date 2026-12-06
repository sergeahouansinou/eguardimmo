<?php

declare(strict_types=1);

namespace Tests\Feature\Legacy;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Actions\CreateOrganization;
use App\Modules\Organizations\Data\NewOrganizationData;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Parties\Models\Party;
use App\Modules\Properties\Models\Property;
use App\Modules\Properties\Models\Unit;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;

/**
 * Anciens baux, avis et paiements inventés, avec les cibles déjà reprises par les modules précédents.
 */
final class LegacyRentalDatabase
{
    public const string AUJOURDHUI = '2026-11-16 10:00:00';

    public static function prepare(): void
    {
        L::semer();
        Storage::fake('local');
        Ancienne::connect();
        self::tables();
    }

    private static function tables(): void
    {
        Ancienne::table('announces', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->unsignedBigInteger('agency_id')->nullable();
            $t->unsignedBigInteger('type_announce_id')->default(2);
        });
        Ancienne::table('user_announce', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            foreach (['announce_id', 'announce_unit_id', 'agency_id', 'tenant_id', 'added_by', 'renewed_from_id', 'rent_paid_at'] as $colonne) {
                $t->unsignedBigInteger($colonne)->nullable();
            }
            foreach (['enter_date', 'go_out_date', 'termination_reason', 'notice_sent_date', 'notice_due_date', 'note', 'other_conditions', 'reference', 'reference_agency',
                'garant_firstname', 'garant_lastname', 'start_date', 'end_date', 'created_at', 'updated_at', 'deleted_at'] as $colonne) {
                $t->string($colonne)->nullable();
            }
            $t->boolean('is_in')->default(true);
            $t->boolean('tacit_renewal_enabled')->default(true);
            $t->integer('bedroom_number')->default(1);
            $t->string('bail_type')->default('nu');
            $t->string('rent')->default('0.00');
            $t->string('charges')->default('0.00');
            $t->string('security_deposit')->default('0.00');
        });
        Ancienne::table('user_announce_cotenants', function (Blueprint $t): void {
            $t->increments('id');
            $t->unsignedBigInteger('user_announce_id');
            $t->unsignedBigInteger('tenant_id');
        });
        Ancienne::table('receipts', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            foreach (['agency_id', 'user_announce_id', 'generated_for', 'receipt_id'] as $colonne) {
                $t->unsignedBigInteger($colonne)->nullable();
            }
            foreach (['reference', 'quittance_reference', 'month', 'month_start', 'month_end', 'due_date', 'paid_at', 'quittance_issued_at',
                'cancelled_at', 'cancellation_reason', 'created_at', 'updated_at'] as $colonne) {
                $t->string($colonne)->nullable();
            }
            $t->string('rent')->default('0.00');
            $t->string('charges')->default('0.00');
            $t->string('total')->default('0.00');
            $t->boolean('is_paid')->default(false);
            $t->boolean('is_opening_balance')->default(false);
        });
        Ancienne::table('payments', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            foreach (['agency_id', 'user_announce_id', 'receipt_id', 'invoice_id', 'payment_method_id', 'payment_reason_id', 'added_by'] as $colonne) {
                $t->unsignedBigInteger($colonne)->nullable();
            }
            foreach (['reference', 'reference_agency', 'payment_date', 'note', 'created_at', 'updated_at', 'deleted_at'] as $colonne) {
                $t->string($colonne)->nullable();
            }
            $t->string('amount')->default('0.00');
        });
        Ancienne::table('payment_methods', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->string('libelle');
        });
        Ancienne::table('payment_reasons', function (Blueprint $t): void {
            $t->unsignedBigInteger('id')->primary();
            $t->string('code');
        });

        foreach (['Espèces', 'Virement bancaire', 'Chèque', 'Carte bancaire', 'Mobile Money MTN'] as $rang => $libelle) {
            Ancienne::insert('payment_methods', ['id' => $rang + 1, 'libelle' => json_encode(['fr' => $libelle], JSON_THROW_ON_ERROR)]);
        }

        foreach (['MONTHLY_RENT', 'INITIAL_DEPOSIT', 'DEPOSIT_REFUND'] as $rang => $code) {
            Ancienne::insert('payment_reasons', ['id' => $rang + 1, 'code' => $code]);
        }
    }

    /**
     * Agence reprise, avec son bien, son lot et son locataire rattaché à un compte.
     *
     * @return array{org: Organization, unit: Unit, party: Party, tenant: User}
     */
    public static function agency(string $pays = 'FR', int $legacyId = 1): array
    {
        $titulaire = User::factory()->create();
        activerDeuxFacteurs($titulaire);
        $organisation = app(CreateOrganization::class)->handle($titulaire, new NewOrganizationData(OrganizationKind::Agency, "Agence {$pays}", $pays), 'Awa', 'Essai');
        self::map('agencies', $legacyId, 'organization', $organisation->id);

        $compte = User::factory()->create();
        $unit = self::unit($organisation, $legacyId * 10, $pays);

        return ['org' => $organisation, 'unit' => $unit, 'party' => self::tenant($organisation, $legacyId * 10, $compte), 'tenant' => $compte];
    }

    public static function unit(Organization $organisation, int $legacyId, string $pays = 'FR', int $type = 2): Unit
    {
        $lot = L::dans($organisation, fn (): Unit => Unit::factory()->create([
            'property_id' => Property::factory()->create(['address' => ['line1' => '1 rue Inventée', 'postal_code' => '00000', 'city' => 'Ville', 'country' => $pays]])->id,
            'unit_type_term_id' => L::terme('unit_type', 'apartment')->id,
        ]));

        Ancienne::insert('announces', ['id' => $legacyId, 'agency_id' => $legacyId / 10, 'type_announce_id' => $type]);
        self::map('announce_units', $legacyId, 'unit', $lot->id);
        self::map('announces', $legacyId, 'unit', $lot->id);

        return $lot;
    }

    public static function tenant(Organization $organisation, int $legacyId, ?User $compte = null): Party
    {
        $partie = L::dans($organisation, fn (): Party => Party::factory()->create(['user_id' => $compte?->id]));
        self::map('tenants', $legacyId, 'party', $partie->id);

        return $partie;
    }

    public static function map(string $table, int $id, string $cible, string $targetId): void
    {
        DB::table('legacy_mappings')->insert([
            'source_table' => $table, 'source_id' => (string) $id, 'target' => $cible, 'target_id' => $targetId, 'module' => 'essai', 'imported_at' => now(),
        ]);
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function lease(int $id, array $valeurs = []): void
    {
        Ancienne::insert('user_announce', [
            'id' => $id, 'announce_id' => 10, 'announce_unit_id' => 10, 'agency_id' => 1, 'tenant_id' => 10,
            'start_date' => '2026-09-01 00:00:00', 'end_date' => '2027-08-31 00:00:00', 'rent_paid_at' => 5,
            'reference' => "BAIL-{$id}", 'rent' => '650.00', 'charges' => '50.00', 'security_deposit' => '650.00',
            'created_at' => '2025-08-20 09:00:00', 'updated_at' => '2025-08-21 09:00:00',
            ...$valeurs,
        ]);
    }

    /**
     * Avis d'un mois de 2026 sur l'ancien bail.
     *
     * @param  array<string, mixed>  $valeurs
     */
    public static function receipt(int $id, int $bail, int $mois, array $valeurs = []): void
    {
        $debut = sprintf('2026-%02d-01', $mois);
        $fin = date('Y-m-t', (int) strtotime($debut));

        Ancienne::insert('receipts', [
            'id' => $id, 'agency_id' => 1, 'user_announce_id' => $bail, 'generated_for' => 10, 'reference' => "QT-{$id}",
            'month' => "M{$mois}", 'month_start' => $debut, 'month_end' => $fin, 'due_date' => sprintf('2026-%02d-05', $mois),
            'rent' => '650.00', 'charges' => '50.00', 'total' => '700.00',
            'created_at' => "{$debut} 08:00:00", 'updated_at' => "{$debut} 08:00:00",
            ...$valeurs,
        ]);
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function payment(int $id, int $bail, ?int $avis, string $montant, string $jour, array $valeurs = []): void
    {
        Ancienne::insert('payments', [
            'id' => $id, 'agency_id' => 1, 'user_announce_id' => $bail, 'receipt_id' => $avis, 'amount' => $montant,
            'payment_date' => "{$jour} 11:00:00", 'payment_method_id' => 2, 'payment_reason_id' => 1, 'reference' => "PAY-{$id}",
            'created_at' => "{$jour} 11:00:00", 'updated_at' => "{$jour} 11:00:00",
            ...$valeurs,
        ]);
    }

    /**
     * @return array{counts: array<string, array{imported: int, existing: int, rejected: int}>, rejections: array<string, array<string, list<string>>>, anomalies: array<string, array<string, list<string>>>}
     */
    public static function lastReport(): array
    {
        $fichiers = Storage::disk('local')->files('legacy-reports');
        sort($fichiers);

        return json_decode((string) Storage::disk('local')->get((string) end($fichiers)), true, flags: JSON_THROW_ON_ERROR);
    }
}
