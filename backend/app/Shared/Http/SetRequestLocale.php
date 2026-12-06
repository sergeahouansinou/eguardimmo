<?php

declare(strict_types=1);

namespace App\Shared\Http;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Lang;
use Symfony\Component\HttpFoundation\Response;

final class SetRequestLocale
{
    private const REPLI = 'fr';

    private const LANGUES = [self::REPLI, 'en'];

    /**
     * @param  Closure(Request): Response  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        $precedente = Lang::getLocale();
        $langue = $request->getPreferredLanguage(self::LANGUES) ?? self::REPLI;

        Lang::setLocale($langue);

        try {
            $reponse = $next($request);
        } finally {
            Lang::setLocale($precedente);
        }

        $reponse->headers->set('Content-Language', $langue);
        $reponse->setVary('Accept-Language', false);

        return $reponse;
    }
}
