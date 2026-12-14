<?php

declare(strict_types=1);

use App\Modules\Subscriptions\Enums\Feature;
use Tests\Feature\Documents\DocumentsContext as D;
use Tests\Feature\Subscriptions\QuotaContext as Q;

it('sert la limite de collaborateurs de la formule, et null sans abonnement', function (): void {
    Q::demarrer();
    $org = Q::organisation();
    $titulaire = D::titulaire($org);
    $url = "/api/v1/org/{$org->id}/members";

    Q::gratuit($org);
    Q::deroger($org, Feature::Users, 5);
    $this->actingAs($titulaire)->getJson($url)->assertOk()->assertJsonPath('meta.seat_limit', 5);

    Q::sansAbonnement($org);
    $this->getJson($url)->assertOk()->assertJsonPath('meta.seat_limit', null);
});
