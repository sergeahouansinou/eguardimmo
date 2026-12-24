<?php

declare(strict_types=1);

$interdits = [
    'Accounting', 'Catalog', 'Documents', 'Leases', 'Mandates', 'Parties', 'Notifications', 'Rent', 'Invoicing', 'Recovery', 'Messaging',
    'Reporting', 'Payments', 'Inspections', 'Marketplace', 'Maintenance', 'Planning',
];

arch('Housekeeping ne dépend que de Identity (compte), Organizations et Properties')
    ->expect('App\Modules\Housekeeping')
    ->not->toUse(array_map(fn (string $nom): string => "App\\Modules\\{$nom}", $interdits));

arch('les Actions de Housekeeping sont des classes finales en lecture seule, une opération chacune')
    ->expect('App\Modules\Housekeeping\Actions')
    ->toBeFinal()->toBeReadonly()->toHaveMethod('handle');

arch('les contrôleurs de Housekeeping sont mono-action et sans accès direct à la base')
    ->expect('App\Modules\Housekeeping\Http\Controllers')
    ->toBeFinal()->toHaveMethod('__invoke')
    ->not->toUse(['Illuminate\Support\Facades\DB', 'App\Modules\Housekeeping\Models']);

arch('les DTO de Housekeeping sont immuables et ne touchent pas aux modèles')
    ->expect('App\Modules\Housekeeping\Data')
    ->toBeFinal()->toBeReadonly()->not->toUse('App\Modules\Housekeeping\Models');

arch('les ressources de Housekeeping ne lisent pas la base')
    ->expect('App\Modules\Housekeeping\Http\Resources')
    ->not->toUse(['Illuminate\Support\Facades\DB', 'App\Modules\Housekeeping\Models']);
