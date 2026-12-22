<?php

declare(strict_types=1);

use App\Modules\Geography\Support\FrenchDepartments;

it('déduit le département du code postal', function (string $codePostal, ?string $attendu): void {
    expect(FrenchDepartments::nameOfPostalCode($codePostal))->toBe($attendu);
})->with([
    'Paris' => ['75011', 'Paris'],
    'Val-de-Marne' => ['94450', 'Val-de-Marne'],
    'Ain' => ['01000', 'Ain'],
    'Corse-du-Sud' => ['20000', 'Corse-du-Sud'],
    'Corse-du-Sud, borne haute' => ['20199', 'Corse-du-Sud'],
    'Haute-Corse' => ['20200', 'Haute-Corse'],
    'Haute-Corse, Bastia' => ['20600', 'Haute-Corse'],
    'Guadeloupe' => ['97110', 'Guadeloupe'],
    'La Réunion' => ['97400', 'La Réunion'],
    'avec espaces' => [' 69003 ', 'Rhône'],
    'code belge' => ['1000', null],
    'lettres' => ['ABCDE', null],
    'trop long' => ['750011', null],
    'département inexistant' => ['96000', null],
    'vide' => ['', null],
]);
