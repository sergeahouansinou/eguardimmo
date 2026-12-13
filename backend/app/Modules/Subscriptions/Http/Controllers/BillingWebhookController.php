<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers;

use App\Modules\Subscriptions\Actions\ProcessBillingWebhook;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class BillingWebhookController
{
    public function __invoke(string $provider, Request $request, BillingGateway $passerelle, ProcessBillingWebhook $action): JsonResponse
    {
        $action->handle($provider, $request->getContent(), $request->header($passerelle->signatureHeader()));

        return new JsonResponse(['received' => true]);
    }
}
