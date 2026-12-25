<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use App\Modules\Identity\Security\EmailSecondFactorCodes;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

final class EmailCodeSentResource extends JsonResource
{
    public static function accepted(): JsonResponse
    {
        return (new self(null))->response()->setStatusCode(202);
    }

    /**
     * @return array<string, int>
     */
    public function toArray(Request $request): array
    {
        return [
            'expires_in' => EmailSecondFactorCodes::DUREE_SECONDES,
            'resend_after' => EmailSecondFactorCodes::DELAI_RENVOI_SECONDES,
        ];
    }
}
