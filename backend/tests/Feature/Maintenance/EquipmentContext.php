<?php

declare(strict_types=1);

namespace Tests\Feature\Maintenance;

use App\Modules\Maintenance\Models\Intervention;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Maintenance\MaintenanceContext as C;

final class EquipmentContext
{
    /**
     * @param  array<string, mixed>  $scene
     * @param  array<string, mixed>  $surcharges
     */
    public static function creer(object $test, array $scene, array $surcharges = [], ?string $cle = null): TestResponse
    {
        C::comme($test, $scene['owner']);

        return $test->postJson(C::url($scene['org'], '/equipment'), [
            'property_id' => $scene['unit']->property_id,
            'unit_id' => $scene['unit']->id,
            'name' => 'Chaudière gaz',
            'brand' => 'Saunier Duval',
            'model' => 'ThemaFast F25',
            'serial_number' => 'SD-2024-0042',
            'category' => 'hvac',
            'installed_on' => '2024-03-01',
            'warranty_ends_on' => '2026-03-01',
            'notes' => 'Entretien annuel obligatoire.',
            ...$surcharges,
        ], ['Idempotency-Key' => $cle ?? 'equip-'.bin2hex(random_bytes(6))]);
    }

    /**
     * @param  array<string, mixed>  $scene
     * @param  array<string, mixed>  $surcharges
     */
    public static function plan(object $test, array $scene, string $equipementId, array $surcharges = [], ?string $cle = null): TestResponse
    {
        C::comme($test, $scene['owner']);

        return $test->postJson(C::url($scene['org'], '/maintenance-plans'), [
            'equipment_id' => $equipementId,
            'title' => 'Entretien annuel de la chaudière',
            'description' => 'Contrôle de la combustion et nettoyage du corps de chauffe.',
            'frequency' => 'annual',
            'priority' => 'normal',
            'estimated_minutes' => 90,
            'checklist' => ['Contrôler la pression', 'Nettoyer le brûleur', 'Remettre l\'attestation'],
            'notes' => 'Prévenir le locataire 48 h avant.',
            ...$surcharges,
        ], ['Idempotency-Key' => $cle ?? 'plan-'.bin2hex(random_bytes(6))]);
    }

    /**
     * Équipement et plan échu aujourd'hui, prêts à générer.
     *
     * @param  array<string, mixed>  $scene
     * @param  array<string, mixed>  $surcharges
     * @return array{equipment: string, plan: string}
     */
    public static function planEchu(object $test, array $scene, array $surcharges = [], string $categorie = 'hvac'): array
    {
        $equipement = (string) self::creer($test, $scene, ['category' => $categorie])->assertCreated()->json('data.id');
        $plan = (string) self::plan($test, $scene, $equipement, ['first_due_on' => '2026-11-18', ...$surcharges])->assertCreated()->json('data.id');

        return ['equipment' => $equipement, 'plan' => $plan];
    }

    /**
     * Intervention de l'organisation menée à l'état « scheduled » (devis accepté, visite confirmée par l'équipe).
     *
     * @param  array<string, mixed>  $scene
     */
    public static function planifiee(object $test, array $scene, ?string $equipementId = null): string
    {
        $id = C::enDevis($test, $scene);
        $devis = (string) C::devis($test, $scene, $id, 10000)->assertCreated()->json('data.id');
        $test->postJson(C::url($scene['org'], "/interventions/{$id}/quotes/{$devis}/submit"))->assertOk();
        $test->postJson(C::url($scene['org'], "/interventions/{$id}/quotes/{$devis}/accept"))->assertOk();
        $visite = (string) $test->postJson(C::url($scene['org'], "/interventions/{$id}/visits"), ['scheduled_on' => '2026-11-20', 'slot' => 'morning'])->assertCreated()->json('data.id');
        $test->postJson(C::url($scene['org'], "/interventions/{$id}/visits/{$visite}/confirm"))->assertOk();
        $test->getJson(C::url($scene['org'], "/interventions/{$id}"))->assertOk()->assertJsonPath('data.status', 'scheduled');

        if ($equipementId !== null) {
            Intervention::query()->withoutGlobalScopes()->whereKey($id)->update(['equipment_id' => $equipementId]);
        }

        return $id;
    }
}
