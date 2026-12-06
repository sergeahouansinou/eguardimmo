<?php

declare(strict_types=1);

namespace App\Modules\Catalog\Support;

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Catalog\Enums\ContactCategorySemantic;
use App\Modules\Catalog\Enums\ExpenseCategorySemantic;
use App\Modules\Catalog\Enums\InterventionNatureSemantic;
use App\Modules\Catalog\Enums\InvoiceItemSemantic;
use App\Modules\Catalog\Enums\LeaseComponentSemantic;
use App\Modules\Catalog\Enums\MandateTypeSemantic;
use App\Modules\Catalog\Enums\UnitTypeSemantic;
use App\Modules\Catalog\Enums\VocabularyKey;

/**
 * Valeurs fournies par la plateforme (libellés français et anglais). Les durées des pièces sont des défauts indicatifs à vérifier
 * auprès des textes en vigueur avant mise en production.
 */
final class PlatformTerms
{
    /**
     * @return list<array{vocabulary: VocabularyKey, key: string, labels: array{en: string, fr: string}, semantic: string|null, metadata: array<string, int|string|bool>}>
     */
    public static function all(): array
    {
        $lignes = [];

        foreach (self::definitions() as $vocabulaire => $valeurs) {
            foreach ($valeurs as $cle => $valeur) {
                [$francais, $anglais, $sens, $metadata] = $valeur + [2 => null, 3 => []];

                $lignes[] = [
                    'vocabulary' => VocabularyKey::from($vocabulaire),
                    'key' => $cle,
                    'labels' => ['en' => $anglais, 'fr' => $francais],
                    'semantic' => $sens,
                    'metadata' => $metadata,
                ];
            }
        }

        return $lignes;
    }

    /**
     * @return array<string, array<string, array{0: string, 1: string, 2?: string|null, 3?: array<string, int|string|bool>}>>
     */
    private static function definitions(): array
    {
        $fr = ['country' => 'FR'];

        return [
            VocabularyKey::LegalForm->value => [
                'natural_person' => ['Personne physique', 'Natural person'],
                'sci' => ['Société civile immobilière (SCI)', 'Non-trading property company (SCI)', null, $fr],
                'sc' => ['Société civile (SC)', 'Non-trading company (SC)', null, $fr],
                'sarl' => ['Société à responsabilité limitée (SARL)', 'Private limited liability company (SARL)', null, $fr],
                'eurl' => ['Entreprise unipersonnelle à responsabilité limitée (EURL)', 'Single-member private limited company (EURL)', null, $fr],
                'sas' => ['Société par actions simplifiée (SAS)', 'Simplified joint-stock company (SAS)', null, $fr],
                'sasu' => ['Société par actions simplifiée unipersonnelle (SASU)', 'Single-shareholder simplified joint-stock company (SASU)', null, $fr],
                'sa' => ['Société anonyme (SA)', 'Public limited company (SA)', null, $fr],
                'snc' => ['Société en nom collectif (SNC)', 'General partnership (SNC)', null, $fr],
                'ei' => ['Entreprise individuelle (EI)', 'Sole proprietorship (EI)', null, $fr],
                'association' => ['Association', 'Association', null, $fr],
                'co_ownership_syndicate' => ['Syndicat des copropriétaires', 'Co-owners\' association', null, $fr],
                'joint_ownership' => ['Indivision', 'Undivided joint ownership', null, $fr],
            ],
            VocabularyKey::ContactCategory->value => [
                'bailiff' => ['Commissaire de justice', 'Judicial officer (bailiff)', ContactCategorySemantic::Bailiff->value],
                'craftsman' => ['Artisan', 'Tradesperson', ContactCategorySemantic::Craftsman->value],
                'syndic' => ['Syndic', 'Co-ownership managing agent', ContactCategorySemantic::Syndic->value],
                'insurer' => ['Assureur', 'Insurer', ContactCategorySemantic::Insurer->value],
                'notary' => ['Notaire', 'Notary', ContactCategorySemantic::Notary->value],
                'accountant' => ['Expert-comptable', 'Chartered accountant', ContactCategorySemantic::Accountant->value],
                'other' => ['Autre', 'Other', ContactCategorySemantic::Other->value],
            ],
            VocabularyKey::UnitType->value => [
                'apartment' => ['Appartement', 'Apartment', UnitTypeSemantic::Residential->value],
                'house' => ['Maison', 'House', UnitTypeSemantic::Residential->value],
                'studio' => ['Studio', 'Studio', UnitTypeSemantic::Residential->value],
                'parking' => ['Parking', 'Parking space', UnitTypeSemantic::Parking->value],
                'garage' => ['Garage', 'Garage', UnitTypeSemantic::Parking->value],
                'cellar' => ['Cave', 'Cellar', UnitTypeSemantic::Storage->value],
                'commercial_premises' => ['Local commercial', 'Commercial premises', UnitTypeSemantic::Commercial->value],
                'office' => ['Bureau', 'Office', UnitTypeSemantic::Commercial->value],
                'land' => ['Terrain', 'Land', UnitTypeSemantic::Land->value],
            ],
            VocabularyKey::LeaseComponent->value => [
                'rent' => ['Loyer', 'Rent', LeaseComponentSemantic::Rent->value],
                'charges_provision' => ['Provision sur charges', 'Service charge advance payment', LeaseComponentSemantic::ChargesProvision->value],
                'charges_flat' => ['Charges forfaitaires', 'Flat-rate service charges', LeaseComponentSemantic::ChargesFlat->value],
                'rent_supplement' => ['Complément de loyer', 'Rent supplement', LeaseComponentSemantic::RentSupplement->value],
                'deposit' => ['Dépôt de garantie', 'Security deposit', LeaseComponentSemantic::Deposit->value],
                'tax_recoverable' => ['Taxe récupérable', 'Recoverable tax', LeaseComponentSemantic::TaxRecoverable->value],
            ],
            VocabularyKey::CertificateType->value => [
                'energy_performance' => ['Diagnostic de performance énergétique (DPE)', 'Energy performance certificate (DPE)', CertificateTypeSemantic::EnergyPerformance->value, self::duree(120, 90) + ['data_schema' => [
                    'energy_class' => ['type' => 'string', 'required' => true, 'enum' => ['A', 'B', 'C', 'D', 'E', 'F', 'G']],
                    'ghg_class' => ['type' => 'string', 'enum' => ['A', 'B', 'C', 'D', 'E', 'F', 'G']],
                ]]],
                'electricity' => ['Diagnostic électricité', 'Electrical safety report', null, self::duree(72, 90)],
                'gas' => ['Diagnostic gaz', 'Gas safety report', null, self::duree(72, 90)],
                'natural_risks' => ['État des risques', 'Environmental risk statement', null, self::duree(6, 30)],
                'asbestos' => ['Diagnostic amiante', 'Asbestos survey'],
                'lead' => ['Constat de risque d\'exposition au plomb', 'Lead exposure risk report'],
                'boiler_service' => ['Entretien de la chaudière', 'Boiler service', null, self::duree(12, 30)],
                'elevator_inspection' => ['Contrôle de l\'ascenseur', 'Lift inspection', null, self::duree(60, 90)],
                'professional_card' => ['Carte professionnelle', 'Professional licence card', CertificateTypeSemantic::ProfessionalCard->value, self::duree(36, 90)],
                'financial_guarantee' => ['Garantie financière', 'Financial guarantee', CertificateTypeSemantic::FinancialGuarantee->value, self::duree(12, 60) + ['data_schema' => [
                    'guaranteed_amount' => ['type' => 'integer', 'required' => true, 'min' => 0],
                ]]],
                'professional_liability' => ['Responsabilité civile professionnelle', 'Professional liability insurance', CertificateTypeSemantic::ProfessionalLiability->value, self::duree(12, 60)],
                'home_insurance' => ['Assurance habitation du locataire', 'Tenant\'s home insurance', CertificateTypeSemantic::HomeInsurance->value, self::duree(12, 30)],
            ],
            VocabularyKey::ExpenseCategory->value => [
                'maintenance' => ['Entretien', 'Maintenance', ExpenseCategorySemantic::Maintenance->value, self::recuperable(true)],
                'repairs' => ['Réparations', 'Repairs', ExpenseCategorySemantic::Repairs->value, self::recuperable(false)],
                'improvements' => ['Travaux d\'amélioration', 'Improvement works', ExpenseCategorySemantic::Improvements->value, self::recuperable(false)],
                'insurance' => ['Assurance', 'Insurance', ExpenseCategorySemantic::Insurance->value, self::recuperable(false)],
                'property_tax' => ['Taxe foncière', 'Property tax', ExpenseCategorySemantic::PropertyTax->value, self::recuperable(true)],
                'management_fees' => ['Frais de gestion', 'Management fees', ExpenseCategorySemantic::ManagementFees->value, self::recuperable(false)],
                'loan_interest' => ['Intérêts d\'emprunt', 'Loan interest', ExpenseCategorySemantic::LoanInterest->value, self::recuperable(false)],
                'utilities' => ['Eau, énergie et services', 'Water, energy and utilities', ExpenseCategorySemantic::Utilities->value, self::recuperable(true)],
                'co_ownership' => ['Charges de copropriété', 'Co-ownership service charges', ExpenseCategorySemantic::CoOwnership->value, self::recuperable(true)],
                'other' => ['Autres dépenses', 'Other expenses', ExpenseCategorySemantic::Other->value, self::recuperable(false)],
            ],
            VocabularyKey::ChargeRubric->value => [
                'elevators' => ['Ascenseurs et monte-charge', 'Lifts and goods lifts'],
                'water_heating' => ['Eau froide, eau chaude et chauffage collectif', 'Cold water, hot water and communal heating'],
                'individual_installations' => ['Installations individuelles', 'Individual installations'],
                'common_interior' => ['Parties communes intérieures', 'Interior common areas'],
                'outdoor_spaces' => ['Espaces extérieurs', 'Outdoor areas'],
                'hygiene' => ['Hygiène', 'Hygiene'],
                'building_equipment' => ['Équipements divers du bâtiment', 'Miscellaneous building equipment'],
                'taxes_and_fees' => ['Impositions et redevances', 'Taxes and levies'],
            ],
            VocabularyKey::MandateType->value => [
                'rental_management' => ['Gestion locative', 'Rental management', MandateTypeSemantic::RentalManagement->value],
                'rental_management_syndic' => ['Gestion locative et syndic', 'Rental and co-ownership management', MandateTypeSemantic::ManagementWithSyndic->value],
                'short_term_management' => ['Gestion de location saisonnière', 'Short-term rental management', MandateTypeSemantic::ShortTermManagement->value],
                'tenant_search' => ['Recherche de locataire', 'Tenant search', MandateTypeSemantic::TenantSearch->value],
                'other' => ['Autre mandat', 'Other mandate', MandateTypeSemantic::Other->value],
            ],
            VocabularyKey::InvoiceItem->value => [
                'management_fee' => ['Honoraires de gestion', 'Management fees', InvoiceItemSemantic::FeeManagement->value],
                'letting_fee' => ['Honoraires de location', 'Letting fees', InvoiceItemSemantic::FeeLetting->value],
                'other_fee' => ['Autres honoraires', 'Other fees', InvoiceItemSemantic::FeeOther->value],
                'service' => ['Prestation de services', 'Provision of services', InvoiceItemSemantic::Service->value],
                'recovery_cost' => ['Frais d\'acte de recouvrement refacturés au mandant', 'Debt recovery legal costs recharged to the owner', InvoiceItemSemantic::RecoveryCost->value],
            ],
            VocabularyKey::InterventionNature->value => [
                'plumbing' => ['Plomberie', 'Plumbing', InterventionNatureSemantic::Plumbing->value, self::nature(false, true, 'owner', ExpenseCategorySemantic::Repairs)],
                'electrical' => ['Électricité', 'Electrical', InterventionNatureSemantic::Electrical->value, self::nature(false, true, 'owner', ExpenseCategorySemantic::Repairs)],
                'heating' => ['Chauffage', 'Heating', InterventionNatureSemantic::Heating->value, self::nature(true, true, 'shared', ExpenseCategorySemantic::Maintenance)],
                'locksmith' => ['Serrurerie', 'Locksmithing', InterventionNatureSemantic::Locksmith->value, self::nature(true, false, 'undetermined', ExpenseCategorySemantic::Repairs)],
                'humidity' => ['Humidité', 'Damp', InterventionNatureSemantic::Humidity->value, self::nature(false, false, 'owner', ExpenseCategorySemantic::Repairs)],
                'pests' => ['Nuisibles', 'Pests', InterventionNatureSemantic::Pests->value, self::nature(false, false, 'undetermined', ExpenseCategorySemantic::Maintenance)],
                'other' => ['Autre', 'Other', InterventionNatureSemantic::Other->value, self::nature(false, false, 'undetermined', ExpenseCategorySemantic::Other)],
            ],
            VocabularyKey::TaxRate->value => [
                'fr_vat_normal' => ['TVA 20 %', 'VAT 20%', null, self::taux('FR', 'S', 20000)],
                'fr_vat_intermediate' => ['TVA 10 %', 'VAT 10%', null, self::taux('FR', 'S', 10000)],
                'fr_vat_reduced' => ['TVA 5,5 %', 'VAT 5.5%', null, self::taux('FR', 'S', 5500)],
                'fr_vat_super_reduced' => ['TVA 2,1 %', 'VAT 2.1%', null, self::taux('FR', 'S', 2100)],
                'fr_vat_zero' => ['TVA à taux zéro', 'Zero-rated VAT', null, self::taux('FR', 'Z', 0)],
                'fr_vat_exempt' => ['Exonéré de TVA', 'VAT exempt', null, self::taux('FR', 'E', 0)],
                'fr_vat_reverse_charge' => ['Autoliquidation de la TVA', 'VAT reverse charge', null, self::taux('FR', 'AE', 0)],
                'fr_vat_outside_scope' => ['Hors champ de la TVA', 'Outside the scope of VAT', null, self::taux('FR', 'O', 0)],
            ],
        ];
    }

    /**
     * Taux de TVA français, en cent-millièmes (100 000 = 100 %) ; la date d'entrée en vigueur est à confirmer sur impots.gouv.fr.
     *
     * @return array<string, int|string|bool>
     */
    private static function taux(string $pays, string $categorie, int $tauxPcm): array
    {
        return ['country' => $pays, 'tax_code' => 'vat', 'category' => $categorie, 'rate_pcm' => $tauxPcm, 'effective_from' => '2014-01-01'];
    }

    /**
     * Indication de saisie seulement : la part récupérable d'une dépense reste décidée par l'équipe, dans la limite des rubriques de la juridiction.
     *
     * @return array<string, bool>
     */
    private static function recuperable(bool $valeur): array
    {
        return ['recoverable_by_default' => $valeur];
    }

    /**
     * Défauts indicatifs de nature d'intervention : l'imputation au locataire reste décidée par l'équipe et les règles de la juridiction.
     *
     * @return array<string, bool|string>
     */
    private static function nature(bool $locataire, bool $assurance, string $responsabilite, ExpenseCategorySemantic $depense): array
    {
        return ['tenant_chargeable' => $locataire, 'insurance_required' => $assurance, 'default_responsibility' => $responsabilite, 'expense_semantic' => $depense->value];
    }

    /**
     * @return array<string, mixed>
     */
    private static function duree(int $mois, int $rappelJours): array
    {
        return ['default_validity_months' => $mois, 'reminder_days' => $rappelJours];
    }
}
