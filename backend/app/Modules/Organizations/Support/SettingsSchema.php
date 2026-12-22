<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use App\Modules\Organizations\Enums\SettingsSection;
use Illuminate\Validation\Rule;

/**
 * Contrat des six sections de réglages (ADR 0040, note du 22 décembre 2026) : valeurs par défaut et validation en liste blanche.
 * Aucune clé hors de ce contrat n'est acceptée ; les taux sont en points de base et les indices en centièmes (entiers, jamais de flottant).
 */
final class SettingsSchema
{
    public const array LATE_RATES = [0, 300, 500, 800, 1000, 1200, 1500, 2000];

    public const array NOTIFICATION_EVENTS = ['late_rent', 'payment_recorded', 'charges_regularization_due', 'lease_signed', 'certificate_renewal', 'intervention_request'];

    public const array NOTIFICATION_CHANNELS = ['email', 'push', 'in_app'];

    /**
     * @return array<string, mixed>
     */
    public static function defaults(SettingsSection $section): array
    {
        return match ($section) {
            SettingsSection::General => ['document_language' => 'fr', 'bank_holder' => null, 'iban' => null, 'bic' => null],
            SettingsSection::Billing => ['payment_days' => 5, 'grace_days' => 3, 'late_rate_basis_points' => 500, 'auto_send_receipts' => false],
            SettingsSection::Charges => ['provision_mode' => 'flat', 'regularization_enabled' => false, 'regularization_month' => 3, 'allocation_key' => 'tantiemes', 'settlement' => 'next_rents'],
            SettingsSection::Deposit => ['cap_months' => 1, 'return_days_compliant' => 30, 'return_days_damaged' => 60, 'late_penalty_basis_points' => 1000],
            SettingsSection::Irl => ['enabled' => false, 'reference_quarter' => 1, 'reference_year' => null, 'index_hundredths' => null, 'notify_revisions' => true],
            SettingsSection::Notifications => [
                'due_days_before' => 3,
                'late_days_after' => 5,
                'channels' => ['email' => true, 'push' => false, 'in_app' => true],
                'events' => ['late_rent' => true, 'payment_recorded' => true, 'charges_regularization_due' => true, 'lease_signed' => true, 'certificate_renewal' => false, 'intervention_request' => true],
            ],
        };
    }

    /**
     * @param  array<string, mixed>  $entree
     * @return array<string, list<mixed>>
     */
    public static function rules(SettingsSection $section, array $entree): array
    {
        return match ($section) {
            SettingsSection::General => [
                'document_language' => ['required', 'string', Rule::in(['fr', 'en'])],
                'bank_holder' => ['present', 'nullable', 'string', 'max:120'],
                'iban' => ['present', 'nullable', 'string', 'regex:/^[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}$/'],
                'bic' => ['present', 'nullable', 'string', 'regex:/^[A-Z]{6}[A-Z0-9]{2}([A-Z0-9]{3})?$/'],
            ],
            SettingsSection::Billing => [
                'payment_days' => ['required', 'integer:strict', 'between:1,90'],
                'grace_days' => ['required', 'integer:strict', 'between:0,30'],
                'late_rate_basis_points' => ['required', 'integer:strict', Rule::in(self::LATE_RATES)],
                'auto_send_receipts' => ['required', 'boolean:strict'],
            ],
            SettingsSection::Charges => [
                'provision_mode' => ['required', 'string', Rule::in(['flat', 'estimated'])],
                'regularization_enabled' => ['required', 'boolean:strict'],
                'regularization_month' => ['required', 'integer:strict', 'between:1,12'],
                'allocation_key' => ['required', 'string', Rule::in(['tantiemes', 'surface', 'equal', 'consumption'])],
                'settlement' => ['required', 'string', Rule::in(['next_rents', 'spread_12', 'separate_call', 'credit_note', 'none'])],
            ],
            SettingsSection::Deposit => [
                'cap_months' => ['required', 'integer:strict', Rule::in([1, 2])],
                'return_days_compliant' => ['required', 'integer:strict', 'between:1,999'],
                'return_days_damaged' => ['required', 'integer:strict', 'between:1,999'],
                'late_penalty_basis_points' => ['required', 'integer:strict', 'between:0,10000'],
            ],
            SettingsSection::Irl => self::irlRules(($entree['enabled'] ?? false) === true),
            SettingsSection::Notifications => [
                'due_days_before' => ['required', 'integer:strict', 'between:0,99'],
                'late_days_after' => ['required', 'integer:strict', 'between:0,99'],
                'channels' => ['required', 'array:'.implode(',', self::NOTIFICATION_CHANNELS)],
                ...self::flags('channels', self::NOTIFICATION_CHANNELS),
                'events' => ['required', 'array:'.implode(',', self::NOTIFICATION_EVENTS)],
                ...self::flags('events', self::NOTIFICATION_EVENTS),
            ],
        };
    }

    /**
     * @param  array<string, mixed>  $entree
     * @return array<string, mixed>
     */
    public static function normalize(SettingsSection $section, array $entree): array
    {
        if ($section !== SettingsSection::General) {
            return $entree;
        }

        foreach (['iban', 'bic'] as $cle) {
            if (isset($entree[$cle]) && is_string($entree[$cle])) {
                $entree[$cle] = mb_strtoupper(str_replace(' ', '', $entree[$cle]));
            }
        }

        return $entree;
    }

    /**
     * @return array<string, list<mixed>>
     */
    private static function irlRules(bool $actif): array
    {
        $requis = $actif ? 'required' : 'present';

        return [
            'enabled' => ['required', 'boolean:strict'],
            'reference_quarter' => ['required', 'integer:strict', 'between:1,4'],
            'reference_year' => [$requis, 'nullable', 'integer:strict', 'between:2000,2100'],
            'index_hundredths' => [$requis, 'nullable', 'integer:strict', 'between:1000,99999'],
            'notify_revisions' => ['required', 'boolean:strict'],
        ];
    }

    /**
     * @param  list<string>  $cles
     * @return array<string, list<string>>
     */
    private static function flags(string $groupe, array $cles): array
    {
        $regles = [];

        foreach ($cles as $cle) {
            $regles["{$groupe}.{$cle}"] = ['required', 'boolean:strict'];
        }

        return $regles;
    }
}
