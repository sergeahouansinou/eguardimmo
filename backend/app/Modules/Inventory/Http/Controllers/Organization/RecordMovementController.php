<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inventory\Actions\RecordMovement;
use App\Modules\Inventory\Http\Requests\RecordMovementRequest;
use App\Modules\Inventory\Http\Resources\MovementResource;
use App\Modules\Inventory\Queries\Movements;
use Illuminate\Http\JsonResponse;

final class RecordMovementController
{
    public function __invoke(RecordMovementRequest $request, RecordMovement $enregistrer, Movements $mouvements): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return (new MovementResource($mouvements->view($enregistrer->handle($user->id, $request->toData()))))->response()->setStatusCode(201);
    }
}
