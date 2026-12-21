<?php

declare(strict_types=1);

namespace App\Modules\Listings\PublicApi;

/**
 * Contrat implémenté par Bookings : Listings ne peut pas dépendre de Bookings (ADR 0005, Bookings → Listings), il lui demande donc
 * seulement si le compte a un séjour terminé sur l'annonce.
 */
interface StayVerifier
{
    public function hasCompletedStay(string $userId, string $listingId): bool;
}
