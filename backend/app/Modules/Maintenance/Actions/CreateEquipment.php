<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Data\NewEquipmentData;
use App\Modules\Maintenance\Enums\EquipmentStatus;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\Equipment;
use App\Modules\Maintenance\Support\EquipmentReferences;
use App\Modules\Maintenance\Support\IdempotentCreation;
use App\Modules\Maintenance\Support\Operators;
use App\Modules\Properties\PublicApi\UnitDirectory;

final readonly class CreateEquipment
{
    public function __construct(
        private UnitDirectory $lots,
        private EquipmentReferences $references,
        private IdempotentCreation $idempotence,
        private Operators $operateurs,
    ) {}

    /**
     * Le client ne fournit ni statut, ni référence, ni organisation : l'équipement naît `operational`. Rejouable par clé d'idempotence.
     *
     * @return array{equipment: Equipment, replayed: bool}
     */
    public function handle(NewEquipmentData $donnees, string $actorKey): array
    {
        $cle = $actorKey.':'.$donnees->idempotencyKey;
        $empreinte = hash('sha256', (string) json_encode([$donnees->propertyId, $donnees->unitId, $donnees->name, $donnees->brand, $donnees->model,
            $donnees->serialNumber, $donnees->category->value, $donnees->installedOn, $donnees->warrantyEndsOn, $donnees->notes], JSON_THROW_ON_ERROR));

        [$equipement, $rejoue] = $this->idempotence->run(Equipment::class, $cle, $empreinte, fn (): Equipment => $this->create($donnees, $cle, $empreinte));

        return ['equipment' => $equipement, 'replayed' => $rejoue];
    }

    private function create(NewEquipmentData $d, string $cle, string $empreinte): Equipment
    {
        $bien = $this->lots->findProperty($d->propertyId);

        if ($bien->isArchived || ($d->unitId !== null && $this->lots->find($d->unitId)->propertyId !== $bien->id)) {
            throw ErrorCode::EquipmentPlacementInvalid->problem();
        }

        return Equipment::query()->create([
            'reference' => $this->references->equipment(),
            'property_id' => $bien->id,
            'unit_id' => $d->unitId,
            'name' => $d->name,
            'brand' => $d->brand,
            'model' => $d->model,
            'serial_number' => $d->serialNumber,
            'category' => $d->category,
            'status' => EquipmentStatus::Operational,
            'installed_on' => $d->installedOn,
            'warranty_ends_on' => $d->warrantyEndsOn,
            'notes' => $d->notes,
            'created_by_user_id' => $this->operateurs->userId(),
            'idempotency_key' => $cle,
            'request_hash' => $empreinte,
            'lock_version' => 1,
        ]);
    }
}
