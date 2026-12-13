<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Enums;

use App\Shared\Http\ApiProblem;

enum ErrorCode: string
{
    case PlanNotFound = 'plan_not_found';
    case PlanVersionNotEditable = 'plan_version_not_editable';
    case PlanDraftExists = 'plan_draft_exists';
    case FeatureNotInPlan = 'feature_not_in_plan';
    case PlanQuotaReached = 'plan_quota_reached';
    case OverrideInvalid = 'override_invalid';
    case PlanVersionInvalid = 'plan_version_invalid';
    case SubscriptionNotFound = 'subscription_not_found';
    case PlanVersionPublicationPending = 'plan_version_publication_pending';
    case BillingUnavailable = 'billing_unavailable';
    case BillingCurrencyUnsupported = 'billing_currency_unsupported';
    case BillingProviderError = 'billing_provider_error';
    case BillingWebhookSignatureInvalid = 'billing_webhook_signature_invalid';
    case SubscriptionAlreadyPaid = 'subscription_already_paid';
    case SubscriptionNotPaid = 'subscription_not_paid';
    case PlanNotPurchasable = 'plan_not_purchasable';

    /**
     * @param  array<string, mixed>  $extensions  membres ajoutés au corps de la réponse
     */
    public function problem(?string $detail = null, array $extensions = []): ApiProblem
    {
        return new ApiProblem($this->value, $this->status(), $this->title(), $detail ?? $this->detail(), extensions: $extensions);
    }

    public function status(): int
    {
        return match ($this) {
            self::PlanNotFound, self::SubscriptionNotFound => 404,
            self::FeatureNotInPlan => 403,
            self::PlanVersionNotEditable, self::PlanDraftExists, self::PlanQuotaReached, self::PlanVersionPublicationPending => 409,
            self::OverrideInvalid, self::PlanVersionInvalid, self::PlanNotPurchasable => 422,
            self::BillingCurrencyUnsupported, self::SubscriptionAlreadyPaid, self::SubscriptionNotPaid => 409,
            self::BillingWebhookSignatureInvalid => 400,
            self::BillingProviderError => 502,
            self::BillingUnavailable => 503,
        };
    }

    public function title(): string
    {
        return match ($this) {
            self::PlanNotFound => 'Plan introuvable',
            self::PlanVersionNotEditable => 'Version de plan figée',
            self::PlanDraftExists => 'Brouillon déjà ouvert',
            self::FeatureNotInPlan => 'Fonction absente de votre plan',
            self::PlanQuotaReached => 'Limite de votre plan atteinte',
            self::OverrideInvalid => 'Dérogation invalide',
            self::PlanVersionInvalid => 'Version de plan incomplète',
            self::SubscriptionNotFound => 'Abonnement introuvable',
            self::PlanVersionPublicationPending => 'Publication en attente',
            self::BillingUnavailable => 'Paiement de l\'abonnement indisponible',
            self::BillingCurrencyUnsupported => 'Paiement indisponible dans votre devise',
            self::BillingProviderError => 'Prestataire de paiement injoignable',
            self::BillingWebhookSignatureInvalid => 'Signature invalide',
            self::SubscriptionAlreadyPaid => 'Formule déjà payante',
            self::SubscriptionNotPaid => 'Aucune formule payante',
            self::PlanNotPurchasable => 'Formule non disponible à l\'achat',
        };
    }

    public function detail(): string
    {
        return match ($this) {
            self::PlanNotFound => 'Ce plan ou cette version n\'existe pas.',
            self::PlanVersionNotEditable => 'Seule une version en brouillon se modifie.',
            self::PlanDraftExists => 'Ce plan a déjà un brouillon : modifiez-le ou publiez-le d\'abord.',
            self::FeatureNotInPlan => 'Cette fonction n\'est pas incluse dans votre plan.',
            self::PlanQuotaReached => 'Vous avez atteint la limite de votre plan : passez à un plan supérieur pour continuer à créer. Vos données restent consultables et exportables.',
            self::OverrideInvalid => 'Cette dérogation n\'est pas valable.',
            self::PlanVersionInvalid => 'Cette version ne peut pas être publiée en l\'état.',
            self::SubscriptionNotFound => 'Cette organisation n\'a pas d\'abonnement.',
            self::PlanVersionPublicationPending => 'Une demande de publication est en attente pour cette version : elle doit être traitée ou annulée avant toute modification.',
            self::BillingUnavailable => 'Le paiement de l\'abonnement n\'est pas encore ouvert. Réessayez plus tard.',
            self::BillingCurrencyUnsupported => 'Le paiement en ligne de l\'abonnement n\'est pas encore disponible dans la devise de votre organisation.',
            self::BillingProviderError => 'Le prestataire de paiement n\'a pas répondu. Réessayez dans quelques minutes : l\'écran Abonnement indique l\'état à jour.',
            self::BillingWebhookSignatureInvalid => 'La notification reçue n\'est pas signée par le prestataire de paiement.',
            self::SubscriptionAlreadyPaid => 'Votre organisation a déjà une formule payante : changez de formule depuis l\'écran Abonnement.',
            self::SubscriptionNotPaid => 'Votre organisation n\'a pas de formule payante en cours.',
            self::PlanNotPurchasable => 'Cette formule ou cette périodicité ne peut pas être souscrite.',
        };
    }
}
