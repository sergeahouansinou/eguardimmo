# ADR 0043 — Paiement en ligne par Stripe Connect : fenêtre intégrée, prélèvement SEPA, frais et commission de la plateforme

Statut : proposé (2026-12-07) ; lots 1 et 2 implémentés le 2026-12-07 (sections « État du lot 1 » et « État du lot 2 »). Validé par l'utilisateur le 2026-12-07 : Stripe comme PSP, fenêtre de paiement Stripe dans l'application mobile, choix du porteur des frais par l'organisation (jamais le locataire), commission fixe de 0,90 € HT par paiement réussi. Les points de la dernière section restent à valider. Tranche la question 9 de l'ADR 0036 et amende les ADR 0005, 0011, 0013, 0014, 0016, 0031, 0036 et 0037 (fin de document).

## Contexte

Constaté dans le code avant le lot 1 (2026-12-07) :

- **Payments** : contrat `PaymentGateway` (`onboard`, `createCheckout`, `cancel`, `fetch`, `readWebhook`), implémentations `FakeGateway` et `UnavailableGateway` seulement ; `config/payments.php` prévoit `providers.stripe.secret_key` et `webhook_secret`, mais `stripe/stripe-php` n'est pas installé et le fournisseur `stripe` n'est pas lié.
- Tables `payment_accounts` (`provider_account_id`, `status` `pending|ready|restricted`), `online_payments` (montant, devise, `method` `card|direct_debit`, `status`, `provider_reference`, `checkout_url`), `payment_provider_events` (idempotence des webhooks). Aucune colonne de frais.
- **Rent** enregistre l'encaissement à l'écoute de `PaymentConfirmed` (clé `psp:{fournisseur}:{référence}`), sans notion de frais.
- **OwnerFunds** : retenues de reversement `payout_holds` (blocage, pas de frais) ; aucune ligne de frais d'encaissement.
- Aucun réglage par organisation pour le paiement ; les réglages de plateforme lus par la console viennent de `.env` (`Operations\Support\EffectiveSettings`), sans édition.
- Mobile : parcours par page hébergée ouverte dans le navigateur (`redirect_url`), boutons « Ouvrir la page de paiement » et « Annuler le paiement ».

Tarifs Stripe France lus le 2026-12-07 (stripe.com/fr/pricing, /pricing/local-payment-methods, /connect/pricing) : carte EEE standard 1,5 % + 0,25 €, premium 2,8 % + 0,25 €, Royaume-Uni 2,5 % + 0,25 €, internationale 3,15 % + 0,25 € (+ 2 % de conversion) ; prélèvement SEPA 0,35 €, échec 3,50 €, contestation 15 € ; virement SEPA 0,5 % plafonné à 5 € ; litige carte 20 €. Connect quand Stripe facture le compte connecté : aucun frais pour la plateforme.

Contraintes légales (sources secondaires, **à confirmer** par le juriste, ADR 0011) : interdiction de faire supporter au payeur consommateur des frais pour une carte, un prélèvement ou un virement SEPA (DSP2, C. mon. fin. L112-12) ; au Québec, interdiction des frais supplémentaires par carte (Loi sur la protection du consommateur) ; bail d'habitation : ni prélèvement imposé ni frais de quittance au locataire (loi n° 89-462, art. 4 c et p).

## Décision

### 1. Comptes connectés

- **Qui** : chaque organisation qui encaisse, agence (`agency`) ou bailleur autonome (`individual`). Le mandant d'une agence n'en a pas : l'agence encaisse puis reverse (ADR 0031). Le locataire n'en a pas : il est un client (`Customer`) du compte de l'organisation.
- **Configuration** : comptes Accounts v1 à propriétés de contrôleur équivalentes à « Standard » : `fees.payer = account`, `losses.payments = stripe`, `requirement_collection = stripe`, `stripe_dashboard.type = full`. L'organisation est le commerçant ; Stripe facture ses frais au compte connecté ; la plateforme ne porte ni les pertes ni les litiges.
- **Ouverture** : `POST /org/{org}/payments/account` (existant, `owner` ou `admin`, double facteur récent) crée le compte au premier appel (clé d'idempotence `eguardimmo-account-{organisation}`, `metadata.organization_id`) ou relit celui qui existe, puis rend un lien d'inscription hébergé par Stripe (Account Link `account_onboarding`, à usage unique, courte durée) tant que le compte n'est pas prêt ; l'application l'ouvre dans le navigateur. Retour et relance : `PAYMENTS_STRIPE_ONBOARDING_RETURN_URL` et `PAYMENTS_STRIPE_ONBOARDING_REFRESH_URL`.
- **État** : vient du webhook `account.updated`, jamais du retour navigateur ; le compte est **relu chez Stripe** à chaque notification (ordre de livraison non garanti). `charges_enabled` et `payouts_enabled` → `ready` ; formulaire envoyé sans ces deux droits → `restricted` ; sinon `pending`. Audit `payments.account.onboarded` (→ `ready`) et `payments.account.restricted` (`ready` → autre).
- **Unicité** : un compte connecté n'appartient qu'à une organisation (index unique `(provider, provider_account_id)`) ; une organisation n'a qu'un compte par fournisseur.
- **Versements** : automatiques, par Stripe, vers le compte bancaire déclaré par l'organisation chez Stripe. Pour une agence, ce compte doit être son **compte de fonds des mandants** (loi Hoguet) : l'écran d'ouverture le rappelle ; eGuardImmo ne le vérifie pas.
- **Pays** : ouvert aux organisations dont le siège est dans une juridiction complète où Stripe accepte des commerçants (France, Belgique, Luxembourg, Canada/Québec). Liste `payments.providers.stripe.countries` (`FR`, `BE`, `LU`, `CA`). Ailleurs (Bénin et zone UEMOA notamment) : 409 `payment_country_unsupported` sans appel à Stripe, l'écran ne propose pas le paiement en ligne. Un PSP de Mobile Money relèvera d'un autre ADR.

### 2. Paiement par le locataire

- **Paiements directs** (*direct charges*) sur le compte connecté, en-tête `Stripe-Account`, avec `application_fee_amount` (point 4, omis s'il est nul) et clé d'idempotence `eguardimmo-payment-{paiement}`. Montant toujours relu au grand livre (`RentLedger`) côté serveur, devise de l'organisation (inchangé, ADR 0036). Tout appel qui vise une intention passe le compte connecté enregistré sur le paiement (`provider_account_id`) ; sans lui, l'appel est refusé (503 journalisé) plutôt que d'atteindre le compte de la plateforme.
- **Moyen de paiement** : `allowed_payment_method_types` (`card` ou `sepa_debit`). Depuis la version d'API `2026-09-30.endive`, Stripe refuse `payment_method_types` sur une intention (constaté en essai réel : 400).
- **Mobile** : fenêtre de paiement Stripe (PaymentSheet, paquet `flutter_stripe`) au lieu de la page hébergée. `POST /tenant/online-payments` et `GET /tenant/online-payments/{id}` rendent `presentation` (`redirect` s'il existe une page hébergée, sinon `sheet`, y compris une fois le paiement clos) et, tant que l'intention attend la saisie (`pending`), `client_secret`, `publishable_key` et `account` (compte connecté) ; `customer` et `ephemeral_key` viendront avec le mandat (lot 4). Le `client_secret` est chiffré en base, caché à toute sérialisation, effacé dès que l'intention n'est plus vivante et rendu au seul locataire payeur ; jamais dans l'espace organisation, les journaux ni l'audit. Aucune donnée de carte ni d'IBAN ne transite par eGuardImmo : la saisie est faite par le SDK Stripe. La clé secrète reste au serveur ; l'application ne contient que la clé publiable.
- **Web** (`apps/locataire`) : page hébergée (Checkout), `presentation: "redirect"` et `redirect_url` comme aujourd'hui.
- **Vérité** : le retour de la fenêtre n'est jamais cru ; l'écran interroge `GET /tenant/online-payments/{id}` et le webhook fait foi (ADR 0036).
- **Libellés** : « Payer 350,00 € » ouvre la fenêtre ; paiement en cours : « Reprendre » et « Annuler » ; plus de bouton vers une page externe dans l'application.
- **Moyens** : carte et prélèvement SEPA dans la fenêtre (`allowsDelayedPaymentMethods`) ; le prélèvement reste `processing` jusqu'au webhook de succès ou d'échec (plusieurs jours). Un refus de carte laisse l'intention ouverte (le locataire réessaie dans la même fenêtre) ; l'échec d'un prélèvement est définitif, avec son code. `payments.methods` n'offre aujourd'hui que `card`.
- **Abandon** : une intention jamais payée est annulée chez Stripe puis expirée localement après `expire_unknown_after_days` (7 jours) par `payments:reconcile`.

### 3. Prélèvement automatique

- Le locataire peut **signer un mandat SEPA** dans l'application (SetupIntent sur le compte connecté, client par (organisation, fiche)) ; jamais imposé (art. 4 c), révocable à tout moment depuis l'application.
- Table `payment_mandates` (Payments) : `organization_id`, `lease_id`, `party_id`, `provider_customer_id`, `provider_payment_method_id`, `provider_mandate_id`, `status` (`active`, `revoked`, `failed`), `accepted_at`, `revoked_at`, `client_id`. Un mandat actif par (bail, fiche) : colonne générée unique.
- Commande planifiée `payments:collect-direct-debits` (quotidienne) : pour chaque mandat actif, échéances dues non couvertes → intention `direct_debit` hors session, sous le verrou du bail et les gardes existantes (`payment_installments_in_progress`), clé d'idempotence `mandate:{mandat}:{empreinte des échéances}`.
- Préavis de prélèvement au payeur : par Stripe si le compte connecté l'active, sinon par Notifications ; **à confirmer** (point 6 des questions).

### 4. Commission de la plateforme

- **Montant** : 0,90 € HT fixe par paiement **réussi**, quel que soit le moyen. Aucun pourcentage. Montant CAD à fixer avant l'ouverture au Québec.
- **Barème** : table versionnée `payment_fee_schedules` (Payments, hors organisation) : `country` (siège), `currency`, `amount_excl_tax` (unités mineures), `vat_rate_pcm` (taux de TVA en millièmes de pour cent, au plus 100 000), `effective_from`, `created_by_user_id` ; unique `(country, effective_from)`. Ligne initiale FR / EUR : 90 HT, TVA 20 %, depuis le 2026-01-01. Modifiable depuis la console (ADR 0037, lot 5), jamais rétroactif ; le barème appliqué est figé sur l'intention à sa création (`fee_schedule_id`, `application_fee`).
- **Absence de barème** : aucun barème pour le pays et la devise → aucune commission ; une commission qui atteindrait le montant payé → aucune commission.
- **Prélèvement** : `application_fee_amount` de l'intention = commission **TTC** = HT + arrondi entier de HT × taux (108 pour la France) ; Stripe la retient sur le compte connecté et la verse à la plateforme. Le taux est porté par le barème, pas lu au module Tax : l'autoliquidation (Belgique, Luxembourg) se traduira par une ligne à taux nul (question 3).
- **Facture** : relevé mensuel des commissions émis par eGuardImmo à chaque organisation (« déjà réglé ») par Invoicing et la plateforme agréée (ADR 0011).
- Un paiement échoué, annulé ou expiré ne génère aucune commission ; règle en cas de remboursement : question 4.

### 5. Porteur des frais

- Réglage par organisation, table `payment_settings` (Payments) : `organization_id` (clé), `fees_bearer` (`organization` | `mandant`), `updated_by_user_id`. Modifiable par `owner` et `admin`. Une organisation `individual` est toujours `organization` (le choix n'est pas proposé).
- **Le locataire paie toujours exactement le montant dû.** L'option « frais payés par le locataire » est écartée (contraintes légales du contexte).
- `mandant` : les frais de chaque paiement (frais Stripe et commission TTC) sont imputés au mandant du lot à son prochain reversement, en ligne « Frais d'encaissement en ligne » du relevé de gérance (ADR 0031). Le mandat de gestion doit le prévoir : l'écran du réglage le rappelle ; eGuardImmo ne lit pas le mandat.
- Le porteur est **figé sur l'intention** à sa création (`fees_bearer`), jamais relu plus tard.

### 6. Frais conservés et affichés

- `online_payments` a gagné (lot 1) : `provider_account_id`, `client_secret`, `fee_schedule_id`, `application_fee` (commission TTC prélevée), `provider_fee` (frais Stripe), `net_amount`, `fees_recorded_at`, montants dans la devise du paiement (`MoneyCast`) ; `fees_bearer` viendra au lot 3.
- Lus après le succès par la balance transaction de la charge sur le compte connecté (`expand latest_charge.balance_transaction`, `fee_details` : `application_fee` → commission, autres types → frais Stripe). Enregistrés une seule fois, sous verrou, et seulement si frais + commission + net redonnent le montant payé et si la devise concorde (sinon journal critique, rien d'écrit).
- **Délai** : en essai réel, la balance transaction n'était pas encore rattachée au moment du webhook de succès ; les frais ont été enregistrés par `payments:reconcile` (quotidien, 04:20). Un paiement réussi reste donc « frais en attente » jusqu'au lendemain ; le lot 3 lira `charge.updated` pour les enregistrer dès qu'ils sont connus. Jamais d'estimation affichée comme réelle.
- `PaymentConfirmed` est inchangé (encaissement du montant brut, Rent). Un nouvel événement `OnlinePaymentFeesRecorded` (`ShouldDispatchAfterCommit`) porte bail, fiche, porteur et frais ; OwnerFunds l'écoute en file quand le porteur est `mandant` (clé unique par paiement).
- **Espace organisation** : `GET /org/{org}/online-payments` rend déjà `provider_fee`, `application_fee`, `net_amount`, `fees_recorded_at` (lot 1) ; écran avec brut, frais Stripe, commission, net versé et totaux mensuels au lot 3.
- **Console de la plateforme** : commissions perçues par organisation et par mois ; barème en vigueur et historique.

### 7. Webhooks

- Point d'entrée Connect `POST /webhooks/payments/stripe` (route existante, publique, `throttle:payments-webhook`), en-tête `Stripe-Signature` vérifié sur le corps brut (tolérance 300 s), idempotence sur `(provider, event_id)` et `(provider, provider_reference)`.
- **Point d'accès chez Stripe** : point d'accès Connect créé avec la version d'API `2026-11-18.endive` (celle du SDK). Sans cela, les événements arrivent dans la version par défaut du compte (`2025-02-24.acacia` constaté en essai).
- Lus au lot 1 : `account.updated` ; `payment_intent.processing` → `processing`, `succeeded` → `succeeded` (montant et devise vérifiés), `canceled` → `cancelled`, `payment_failed` → `failed` sauf refus de carte (ignoré). Un événement de paiement sans compte connecté est ignoré ; un compte différent de celui de l'intention est rejeté et journalisé.
- Prévus : `charge.updated` (frais, lot 3), `setup_intent.succeeded` et `mandate.updated` (lot 4), `charge.dispute.created` et `charge.refunded` (question 9), `application_fee.created` (lot 5). Jusque-là, acquittés sans effet.

### 8. Configuration et démarrage

- Variables : `PAYMENTS_GATEWAY=stripe`, `PAYMENTS_STRIPE_SECRET_KEY`, `PAYMENTS_STRIPE_PUBLISHABLE_KEY`, `PAYMENTS_STRIPE_WEBHOOK_SECRET`, `PAYMENTS_STRIPE_ONBOARDING_RETURN_URL`, `PAYMENTS_STRIPE_ONBOARDING_REFRESH_URL` (`.env.example`).
- Le module ne démarre pas si une clé manque ou est mal formée (`sk_`/`rk_`, `pk_`, `whsec_`), si les clés secrète et publiable ne sont pas du même mode, ni en production avec des clés de test ou des retours d'inscription hors HTTPS (`PaymentsBoot::assertStripe`).
- Erreur Stripe : 503 `payment_provider_unavailable` au client ; journal avec classe, code Stripe, statut HTTP et identifiant de requête, sans message ni donnée personnelle ; rien n'est écrit chez nous.
- `payments:reconcile` traite chaque paiement isolément : un paiement que Stripe refuse de relire (compte déconnecté, panne) est compté en échec et la commande sort en échec pour alerter, sans bloquer les autres ni le rejeu des confirmations.

## Options écartées

- **Frais payés par le locataire** : interdit pour un payeur consommateur en France, Belgique, Luxembourg et au Québec (contexte).
- **Commission en pourcentage** : rend la carte dissuasive sur un loyer et croît sans service supplémentaire.
- **Paiements à destination (*destination charges*) et comptes Express ou Custom** : les fonds passent par le solde de la plateforme et elle porte pertes et litiges ; contraire à « eGuardImmo ne détient jamais les fonds » (ADR 0011).
- **« La plateforme gère la tarification »** : 2 € par compte actif et par mois et 0,25 % + 0,10 € par versement à la charge d'eGuardImmo, pour aucun besoin.
- **Page hébergée dans l'application mobile** : sortie vers le navigateur, retour incertain ; conservée pour le web seulement.
- **Formulaire de carte maison ou vue web** : données de carte chez nous (PCI DSS).
- **Commission perçue par abonnement seulement** : reste possible par formule (question 7), sans remplacer la commission par paiement.

## À valider

1. **Loi Hoguet** : transit par le solde Stripe de l'agence avant versement sur le compte de fonds des mandants ; compatibilité avec la garantie financière.
2. **Commission prélevée sur chaque paiement** : qualification au regard de la DSP2 (la plateforme ne reçoit pas les fonds du loyer, seulement sa commission versée par Stripe).
3. **TVA de la commission** : TTC dans `application_fee_amount` ; autoliquidation pour Belgique et Luxembourg ; Québec (TPS, TVQ) ; relevé mensuel « déjà réglé » (expert-comptable).
4. **Remboursement** : la commission est-elle rendue (`refund_application_fee`) sur remboursement total ? Proposé : oui sur remboursement total, non sur partiel.
5. **Frais imputés au mandant** : clause type du mandat de gestion ; litiges (20 €) et échecs de prélèvement (3,50 €) restent à l'organisation en v1.
6. **Préavis de prélèvement SEPA** : par Stripe ou par eGuardImmo, délai retenu.
7. **Commission selon la formule d'abonnement** (paiements inclus) et montant en CAD.
8. **Niveau PCI** de la fenêtre de paiement mobile (SAQ A attendu) : à confirmer auprès de Stripe.
9. **Litiges et remboursements** (`charge.dispute.created`, `charge.refunded`) : un paiement contesté ou remboursé après imputation laisse aujourd'hui l'échéance soldée. Proposé : statut `disputed` / `refunded`, événement vers Rent qui rouvre l'échéance, audit. À traiter avant la mise en production réelle.

## Amendements nécessaires

- **ADR 0005** : Payments → Organizations (`OrganizationDirectory` : nature, siège) **appliqué** le 2026-12-07 (ligne « Amendement proposé ») ; restent Payments ⇢ `OnlinePaymentFeesRecorded` ⇢ OwnerFunds (lot 3) et Invoicing → Payments (`PlatformFeeStatements`, relevé mensuel, lot 5). Le lien Payments → Tax n'est plus nécessaire : le taux est porté par le barème.
- **ADR 0011** : PSP retenu Stripe Connect ; commission de la plateforme par paiement.
- **ADR 0013** : revenu de commission par paiement à côté de l'abonnement.
- **ADR 0014** : `payment_country_unsupported` (409, dans le code depuis le lot 1) ; `payment_mandate_not_found`, `payment_mandate_exists` (lot 4).
- **ADR 0016** : `payments.account.restricted` (dans le code depuis le lot 1) ; `payments.settings.updated` (lot 3), `payments.mandate.accepted`, `payments.mandate.revoked` (lot 4), `payments.fee_schedule.created` (lot 5).
- **ADR 0031** : ligne « Frais d'encaissement en ligne » imputée au mandant quand le porteur est `mandant`.
- **ADR 0036** : §7 « page hébergée » limitée au web ; fenêtre intégrée sur mobile ; frais à la charge de l'organisation **ou du mandant** ; commission de la plateforme.
- **ADR 0037** : barème de commission éditable et suivi des commissions dans la console.

## Lots

1. Serveur : `stripe/stripe-php`, `StripeGateway`, ouverture du compte connecté, intention en paiement direct avec commission, webhooks, frais conservés (mode test). **Implémenté le 2026-12-07.**
2. Mobile : `flutter_stripe`, fenêtre de paiement, nouveaux libellés.
3. Réglage du porteur des frais, événement vers OwnerFunds, lecture de `charge.updated` pour les frais, affichage des frais (espace organisation).
4. Mandat SEPA et prélèvement automatique.
5. Console : barème et commissions ; relevé mensuel (après Invoicing).

## État du lot 1 (2026-12-07)

- **Code** : `stripe/stripe-php` ^23.1 (API `2026-11-18.endive`) ; `Gateways/StripeGateway` ; actions `SyncPaymentAccountStatus` et `RecordOnlinePaymentFees` ; `Support/PlatformFees` ; `Queries/PaymentAccounts` ; migrations `2026_12_07_100000_add_stripe_fees_to_payment_tables` et `2026_12_07_110000_unique_provider_account_on_payment_accounts`. Contrat `PaymentGateway` étendu : `onboard` reçoit le compte existant et le pays, `cancel` et `fetch` le compte connecté, nouvelle méthode `fees`.
- **Tests** : `tests/Feature/Payments/StripePaymentsTest.php` (SDK réel, réponses de l'API mises en file par `StripeContext`, fixtures `tests/Fixtures/Stripe/` relevées sur la référence de l'API puis recoupées avec des objets réels du compte de test) et `PaymentsBootTest.php` ; gardes vérifiées par mutation.
- **Revue de sécurité** : aucun constat critique ni haut ; corrigés : rapprochement isolé par paiement, clés live exigées en production, compte relu à la notification, compte connecté unique. Reste la question 9.
- **Essai réel en mode test** (compte connecté de test français existant, carte `pm_card_visa`, 650,00 €) : intention créée sur le compte connecté avec `application_fee_amount` 108, paiement confirmé, événement `payment_intent.succeeded` traité, échéance soldée, rejeu sans effet ; frais enregistrés au rapprochement : Stripe 20,73 €, commission 1,08 €, net 628,19 €. La signature a été produite localement avec un secret d'essai : la vérification d'une vraie signature Stripe reste à faire avec `stripe listen` ou le point d'accès de staging.

## État du lot 2 (2026-12-07)

- **Code mobile** : `flutter_stripe` ^15.0.0 (SDK iOS par Swift Package Manager) ; `core/services/payment_sheet.dart` ouvre la PaymentSheet sur le compte connecté rendu par le serveur ; l'écran de paiement ouvre la fenêtre si la réponse est `sheet`, la page hébergée sinon. La fin de la saisie ne vaut pas paiement : l'application relit le statut au serveur, qui ne change que par notification signée. Android : `FlutterFragmentActivity`, thèmes AppCompat, règles ProGuard Stripe.
- **Backend** : `presentation` dérivée de la page hébergée (un paiement Stripe clos restait annoncé `redirect` après l'effacement du `client_secret`) ; `client_secret`, `publishable_key` et `account` rendus en `pending` seulement.
- **Essai réel en mode test** sur simulateur iOS (carte 4242, 650,00 €) : fenêtre ouverte, paiement confirmé à l'écran, notifications Stripe réelles relayées par `stripe listen` et acceptées (signature vérifiée), échéance soldée ; frais au rapprochement identiques à la transaction Stripe (20,73 €, 1,08 €, net 628,19 €, carte américaine donc tarif hors EEE).
- **Revue de sécurité** : aucun constat critique ni important. Restent : `returnURL` et schéma d'URL iOS pour les redirections bancaires hors 3DS2 natif ; `FLAG_SECURE` sur l'activité Stripe Android ; refus explicite d'une reprise avec un autre moyen de paiement (avant SEPA, lot 4) ; fenêtre affichée dans la langue du téléphone et Link à confirmer absent.
