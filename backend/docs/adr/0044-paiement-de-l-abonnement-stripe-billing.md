# ADR 0044 — Paiement de l'abonnement par Stripe Billing

Statut : proposé (2026-12-12). Décisions de l'utilisateur du 2026-12-12 : Stripe Billing porte la récurrence, factures Stripe jusqu'au branchement d'une plateforme agréée, TVA par Stripe Tax, FedaPay pour les organisations en XOF (lot distinct). Complète l'ADR 0013 (plans) et s'appuie sur l'ADR 0043 (Stripe).

## Contexte

- Subscriptions (ADR 0013, 0037) tient les plans versionnés (`plan_versions`, `plan_prices` en EUR et CAD), l'abonnement de chaque organisation (`subscriptions`, statuts `trialing|free|active|past_due|cancelling|ended`) et les droits ; aucun encaissement n'existe.
- Payments (ADR 0043) encaisse les loyers sur le **compte connecté** de chaque organisation. L'abonnement est payé à eGuardImmo : il vise le **compte de la plateforme**, pas un compte connecté.
- Aucune plateforme agréée (PDP) n'est branchée ; l'obligation d'émettre des factures électroniques pour un éditeur PME est attendue en septembre 2027 (source secondaire, à confirmer, ADR 0011).

## Décision

### 1. Récurrence et moyens de paiement

- **Stripe Billing** sur le compte de la plateforme : un `Customer` par organisation (`metadata.organization_id`), un `Subscription` Stripe par abonnement payant. Stripe porte les échéances, la 3-D Secure, les relances d'échec et le moyen de paiement enregistré (`save_default_payment_method = on_subscription`).
- **Souscription** : session Stripe Checkout intégrée à la fenêtre de l'application (`mode = subscription`, `ui_mode = embedded_page`), qui collecte moyen de paiement, adresse de facturation et numéro de TVA. `client_reference_id` et `subscription_data.metadata.organization_id` portent l'organisation. L'état ne vient **que** des webhooks, jamais du retour navigateur.
- **Prix** : les montants restent des données de `plan_prices` ; le prix Stripe correspondant est retrouvé par `lookup_key` `eguardimmo-{plan_version}-{devise}-{périodicité}` et créé au premier besoin (`tax_behavior = exclusive`, prix HT). Une version publiée étant figée (ADR 0037), un `lookup_key` ne change jamais de montant.
- **Moyens de paiement** : carte, prélèvement SEPA, portefeuilles proposés par le Payment Element ; remplacement par le portail client Stripe.

### 2. Taxes et factures

- **Stripe Tax** (`automatic_tax.enabled`) : TVA du pays de l'adresse de facturation, autoliquidation pour une organisation assujettie d'un autre État membre. Adresse (`billing_address_collection = required`) et numéro de TVA (`tax_id_collection`) sont saisis dans Checkout et gardés sur le client Stripe (`customer_update = auto`) : Subscriptions ne lit pas l'identité légale d'Organizations, lien interdit par l'ADR 0005 (amendement ADR 0037).
- Le Canada n'est ouvert qu'après validation TPS/TVQ par un fiscaliste (ADR 0013) : liste `subscriptions.billing.countries`.
- **Factures** : émises par Stripe et listées dans l'écran Abonnement (lecture en direct chez Stripe, panne visible, jamais présentée comme une absence). Bascule vers Invoicing et une plateforme agréée avant l'échéance légale, dans un lot dédié.

### 3. Règles

- Écriture (`checkout`, changement, résiliation, reprise, portail) : `owner` ou `admin`, double facteur actif et réauthentifié (même garde que l'ouverture du compte de paiement, ADR 0043). Lecture : tous les membres.
- Changement de formule ou de périodicité : modification de l'élément de l'abonnement Stripe avec prorata ; passage à Gratuit = résiliation à la fin de la période payée (ADR 0013), sans suppression ni masquage de données.
- Webhooks sur un point d'entrée distinct de celui de Connect (`/webhooks/billing/stripe`, secret propre) ; signature vérifiée sur le corps brut ; événement unique sur (fournisseur, identifiant) ; l'abonnement Stripe est **relu** à chaque notification (ordre non garanti) et son client doit porter l'organisation de l'abonnement local.
- Correspondance des statuts : `active`/`trialing` → `active` (ou `cancelling` si `cancel_at_period_end`), `past_due`/`unpaid` → `past_due`, `canceled`/`incomplete_expired` → retour à la formule Gratuit ; `incomplete` ne change rien.
- Aucune suspension pour impayé (ADR 0037) : `past_due` garde les droits de la formule jusqu'à la fin des relances Stripe.

### 4. XOF : FedaPay (lot distinct)

Les organisations en XOF paieront par FedaPay derrière le même contrat de passerelle de facturation ; prérequis : une grille de prix en XOF (amendement de l'ADR 0013) et la relance manuelle de chaque période, FedaPay n'ayant pas de récurrence. Hors EUR et CAD, d'ici là, le paiement est indisponible et l'organisation reste en Gratuit après l'essai.

## Options écartées

- **Récurrence maison** (SetupIntent puis prélèvements hors session) : relances, 3-D Secure et échecs à la charge du code, sans bénéfice.
- **Payment Element avec l'adresse de l'identité légale** : obligerait Subscriptions à lire Organizations (cycle interdit par l'ADR 0005) et à coder la collecte du numéro de TVA.
- **Paiement par le compte connecté de Payments** : l'abonnement est un revenu de la plateforme, pas de l'organisation.
- **Attendre la plateforme agréée** avant d'ouvrir les paiements : écarté par l'utilisateur le 2026-12-12.
- **Taux de TVA calculés par le module Tax** : écarté par l'utilisateur au profit de Stripe Tax (autoliquidation et mentions gérées par Stripe).

## Conséquences

- Actions manuelles :
  - activer Stripe Tax, déclarer l'adresse d'origine et l'enregistrement fiscal FR sur le compte de la plateforme ;
  - déclarer le point d'entrée `/api/v1/webhooks/billing/stripe` (événements `checkout.session.completed`, `customer.subscription.*`, `invoice.paid`, `invoice.payment_failed`) à la version d'API du SDK, puis renseigner `SUBSCRIPTIONS_STRIPE_WEBHOOK_SECRET` ;
  - créer une configuration du portail client propre à l'abonnement (changement de formule désactivé, résiliation en fin de période) et la renseigner dans `SUBSCRIPTIONS_STRIPE_PORTAL_CONFIGURATION` ;
  - régler les relances des paiements d'abonnement sur « résilier l'abonnement » une fois les tentatives épuisées : `unpaid` et `paused` sont lus comme un impayé, qui garde la formule.
- Chaque synchronisation relit l'abonnement chez Stripe une fois le verrou local pris : deux webhooks concurrents ne peuvent pas réactiver un abonnement résilié.
- Avant d'ouvrir un paiement, les sessions restées ouvertes du client sont expirées et l'ouverture est refusée si Stripe tient déjà un abonnement en cours ; un doublon qui passerait malgré tout est journalisé (`subscriptions.billing.duplicate_subscription`) et se rembourse à la main.
- Les factures Stripe ne remplacent pas la facture électronique : lot de bascule à planifier avant septembre 2027.
