<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Middleware;

use App\Modules\Identity\Support\PendingWebChallenge;
use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;
use Throwable;

final class EnsurePendingLoginValid
{
    /**
     * La ligne du compte reste verrouillée jusqu'à l'ouverture de la session : une suspension ou un changement de mot de passe ne passe pas entre les deux.
     *
     * @param  Closure(Request): Response  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        if (! $request->hasSession() || ! $request->session()->has('login.id')) {
            return $next($request);
        }

        DB::beginTransaction();

        try {
            PendingWebChallenge::user($request->session(), verrouiller: true);
            $reponse = $next($request);
        } catch (Throwable $erreur) {
            DB::rollBack();

            throw $erreur;
        }

        $reponse->isServerError() ? DB::rollBack() : DB::commit();

        return $reponse;
    }
}
