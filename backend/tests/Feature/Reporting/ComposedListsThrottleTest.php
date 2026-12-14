<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Providers\HttpSecurityServiceProvider;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Reporting\AgencyMandatesContext as A;

it('partage un même compteur de 60 requêtes par minute et par compte entre les listes composées', function (): void {
    ['org' => $org] = A::agence($this);
    $listes = [
        'reporting/portfolio',
        'reporting/mandants',
        'reporting/mandates',
        'reporting/tenants',
        'reporting/leases',
        'reporting/funds/payouts',
        'recovery/debts',
        'recovery/aged-balance',
    ];
    $lire = fn (string $liste) => $this->getJson("/api/v1/org/{$org->id}/{$liste}");

    for ($i = 0; $i < HttpSecurityServiceProvider::LIMITE_LISTES_COMPOSEES_PAR_MINUTE; $i++) {
        $lire($listes[$i % count($listes)])->assertOk();
    }

    foreach ($listes as $liste) {
        $lire($liste)->assertTooManyRequests();
    }

    M::basculer($this, M::membre($org, MemberRole::Admin));
    $lire('reporting/portfolio')->assertOk();

    $this->travel(61)->seconds();
    $lire('reporting/portfolio')->assertOk();
});
