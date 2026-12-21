# ADR 0045 — Réauthentification du jeton mobile

Statut : proposé (2026-12-21), à relire avant fusion. Exigence de l'utilisateur du 2026-12-21 : le mobile se suffit à lui-même, sans renvoi vers le site web. Amende l'ADR 0032 § 5 (« phase 1 : web seulement ») et l'ADR 0004 (preuve de session). Aucune décision de ces ADR n'est rouverte : la preuve exigée, sa durée et la 2FA seule pour les opérations de fonds restent identiques ; seul le support de la preuve change.

## Contexte

- Les écritures sensibles exigent `reauthenticated` (preuve de moins de 10 minutes, variante `two-factor` : code seul) ; la preuve vivait dans la session web (`auth.reauthenticated_at`).
- Un jeton mobile n'a pas de session. Pour ne pas ouvrir ces écritures sans preuve, le middleware `web-session` les refusait (403 `reauthentication_required`) : 20 routes sur 10 modules, et chaque route `reauthenticated` pour le mobile (paiement, banque, abonnement, charges, comptes bancaires de tiers, téléphone, adresse e-mail, mise en sourdine, campagnes, export du journal).
- L'ADR 0032 notait « application mobile en écriture » dans son reste à faire : la restriction était technique, pas une décision de ne jamais écrire depuis le mobile.

## Décision

### 1. Preuve liée au jeton

- `POST /api/v1/auth/reauthentication` (jeton personnel requis, `no-operator-token`, `throttle:reauth` : 5 par minute et par compte) vérifie une preuve fraîche et l'enregistre pour **ce jeton** : clé de cache `identity:token-reauthentication:{id du jeton}`, valeur `{at, method}`, durée = `identity.reauthentication_minutes` (10 minutes).
- Preuves acceptées, mêmes règles que la suppression de compte (ADR 0004) : code TOTP ou code de secours ; avec la 2FA active, le mot de passe ne suffit jamais ; sans 2FA, mot de passe ou `id_token` d'un fournisseur lié ; avec la 2FA active, l'`id_token` ne remplace pas non plus le code (contrairement à la suppression de compte, inchangée). Plus strict que le web, où `reauthenticated` simple accepte le mot de passe même avec la 2FA : la 2FA active exige toujours un code côté jeton.
- Une preuve n'est jamais reprise : aucune preuve de session n'est lue pour une requête authentifiée par jeton (une session portée par la même requête ne compte pas).
- `reauthenticated` lit la preuve du jeton comme celle de la session : `totp` et `recovery_code` satisfont les deux variantes ; `password` et `provider` seulement la variante simple. `TwoFactorProofs`, `ReauthenticationMethods` et `GET /me/security` (`confirmed_until`, `confirmed_with_code_until`) font de même, donc la preuve de décision figée par Maintenance, Charges, Messaging et Leases porte la méthode réelle.

### 2. Anti-force-brute et rejeu

- Verrou progressif par compte sur l'identifiant (`session-proof:{user}`), commun à la preuve web : 10 échecs en une heure, puis 15 minutes doublées jusqu'à 24 heures (429 `Retry-After`). Il compte aussi les échecs de mot de passe et ne bloque jamais la connexion du titulaire : un jeton volé ne peut pas verrouiller le compte de sa victime (le verrou par e-mail reste réservé à la connexion).
- Un code TOTP consommé est refusé 150 secondes (même cache que la connexion et la preuve web) ; un code de secours est consommé sous verrou.
- Audit `auth.reauthentication.succeeded` (canal, méthode, identifiant du jeton, jamais le code) ; échecs : `auth.two_factor.failed` et `auth.reauthentication.failed`.

### 3. Routes ouvertes au jeton

Toutes les routes `web-session` perdent ce garde (le middleware est supprimé) ; leurs autres gardes ne changent pas.

| Module | Routes | Garde conservé |
|---|---|---|
| Identity | demande, annulation et confirmation du changement d'e-mail | `reauthenticated` (demande), `throttle:auth` |
| Leases | demande et retrait de préavis du locataire | `reauthenticated` (demande) |
| Maintenance | décision sur devis du propriétaire | `two-factor`, `reauthenticated:two-factor` |
| Mandates | demande et annulation de fin de mandat | `two-factor`, `reauthenticated:two-factor` |
| OwnerFunds | demande, confirmation, retrait, contestation d'IBAN | `two-factor` (+ `reauthenticated:two-factor` pour la demande) |
| Messaging | écritures du fil propriétaire | `messaging.private` |
| Notifications, Reporting, Parties, Privacy | « lu », révocation d'accès, export des données | `reauthenticated` pour l'export |

Routes `reauthenticated` déjà déclarées côté agence, sans changement de code de route : Banking (comptes), Charges (fonds de tiers), Messaging (accès du support, sourdine), Notifications (envoi et programmation), Organizations (export du journal), Parties (comptes bancaires de tiers, accès propriétaire), Payments (compte de paiement), Subscriptions (écritures), Identity (téléphone).

**Restent web, par décision de sécurité :** la liaison d'un compte Google ou Apple par redirection (`/auth/social/{provider}/link`, flux OAuth navigateur, `auth:web`) et la gestion du second facteur (activation, confirmation, désactivation, codes de secours : routes Fortify du hub, secret en attente lié à la session, ADR 0004). Conséquence : un compte sans 2FA ne peut pas, depuis le mobile seul, activer le facteur que les écritures sensibles exigent (voir Conséquences).

### 4. Révocation

- Le changement d'adresse e-mail confirmé depuis un jeton révoque tous les autres jetons et sessions mais garde le jeton courant ; sinon l'appel qui réussit déconnecterait l'appareil.
- Un jeton révoqué ou remplacé change d'identifiant : sa preuve ne sert plus ; elle expire de toute façon au bout de la fenêtre.

## Contrat mobile

- Requête : `POST /api/v1/auth/reauthentication` avec `Authorization: Bearer <jeton>` ; corps JSON, un seul des cas :
  - `{"code": "123456"}` ou `{"recovery_code": "…"}` (tout compte à 2FA) ;
  - `{"password": "…"}` (compte sans 2FA) ;
  - `{"provider": "google|apple", "id_token": "…", "nonce": "…"}` (compte sans 2FA, identité liée).
- Réponse 200 : `{"data": {"method": "totp|recovery_code|password|provider", "confirmed_at": "ISO 8601", "expires_at": "ISO 8601"}}`. La preuve vaut 10 minutes à partir de `confirmed_at`, pour ce jeton seulement ; en redemander une la renouvelle.
- Erreurs : 401 (jeton absent ou révoqué) ; 403 `operator_token_forbidden` ; 422 `reauthentication_invalid` (preuve fausse, code déjà utilisé, mot de passe seul avec 2FA) ; 422 de validation (forme du corps) ; 422 `reauthentication_token_required` (requête de session) ; 429 (5 essais par minute, ou verrou du compte avec `Retry-After`).
- Sur une route protégée : 403 `reauthentication_required` → demander une preuve puis rejouer la requête ; 403 `two_factor_required` → le compte n'a pas de 2FA confirmée, l'écriture est refusée tant qu'elle n'est pas activée.
- Un code TOTP utilisé à la connexion ne peut pas servir à la preuve dans les 150 secondes : attendre le code suivant (30 secondes). `GET /me/security` donne `confirmed_until` et `confirmed_with_code_until` (null sans preuve).

## Options écartées

- **Laisser `web-session` et refuser le mobile** : contredit l'exigence du 2026-12-21 et laisse les agences sans leurs actions sensibles.
- **Accepter le jeton sans preuve** : un jeton volé (30 jours) suffirait à changer un IBAN ou un compte de paiement ; la preuve de moins de 10 minutes est l'exigence des ADR 0031, 0032, 0035 et 0043.
- **Code TOTP dans chaque requête sensible** (en-tête) : l'anti-rejeu de 150 secondes refuse deux écritures successives, et le code transiterait sur chaque route.
- **Jeton « élevé » émis après la preuve** (capacité `reauthenticated`) : deux jetons à stocker et à révoquer, durée portée par le jeton lui-même.
- **Colonne sur `personal_access_tokens`** : migration d'une table Sanctum pour une donnée de dix minutes ; le cache (`database` par défaut) expire seul.
- **Mot de passe suffisant avec la 2FA active** (comme le web pour `reauthenticated` simple) : le web garde ce comportement, non rouvert ici ; le jeton, lui, exige toujours le code.
- **Session web dans une WebView** : renvoie vers le web, contraire à l'exigence.

## Conséquences

- Aucune migration. Le cache doit être partagé entre les processus (`database` ou `redis`, jamais `array` ni `file` sur plusieurs serveurs) ; un cache vidé oblige simplement à re-prouver (échec sûr).
- Constat de revue sans correctif : `POST /owner/payout-account/contest` (« ce n'est pas moi », retenue sur les versements) reste sous `two-factor` seul, comme décidé à l'ADR 0032 : un jeton volé peut geler des versements, jamais les détourner ; ajouter `reauthenticated:two-factor` si le produit préfère bloquer cette nuisance au prix d'un geste de plus dans l'urgence.
- Reste à faire : activation de la 2FA depuis le mobile (enrôlement avec secret lié au jeton, dans l'esprit de `PendingTwoFactorSetup`), sans quoi un compte sans 2FA reçoit `two_factor_required` sur les écritures de fonds ; liaison Google/Apple depuis le mobile.
- Tests : `tests/Feature/Identity/TokenReauthenticationTest.php` (401, jeton opérateur, session, TOTP nominal, code de secours, rejeu, preuve expirée à 10 min, autre jeton, jeton révoqué, 2FA sans mot de passe, débit, verrou, audit), `OwnerWriteRoutesSecurityTest` (chaque écriture propriétaire), `PrivacyExportReauthTest`, `AccountProfileTest` (changement d'adresse par jeton).

## Amendement : gestion du compte depuis le jeton

Statut : proposé (2026-12-21). Lève la mention « restent web » de la gestion du second facteur (§ 3) et le premier point du « reste à faire » : le mobile active, désactive et régénère les codes de secours sans passer par le web. La liaison Google/Apple par redirection reste web. Toutes les routes ci-dessous : `auth:sanctum`, `no-operator-token`, préfixe `/api/v1`, un limiteur nommé par route (5 par minute et par compte pour les écritures sensibles), audit.

### 1. Mot de passe : `PUT /me/password`

- `reauthenticated` ; corps `current_password` (absent si le compte n'a pas de mot de passe), `password`, `password_confirmation` ; mêmes règles que le web (`Password::defaults()`).
- Le mot de passe actuel se vérifie sur un compte relu, avec le verrou de preuve du compte (`session-proof:{user}`) : un jeton volé ne verrouille pas la connexion du titulaire.
- Révoque les autres jetons et sessions, garde le jeton courant ; audit `auth.password.updated`, notification `PasswordChangedNotification` (action `UpdatePassword` partagée avec le web).

### 2. Double authentification liée au jeton

- `POST /me/two-factor` (`reauthenticated`) : crée un secret non confirmé **lié à l'identifiant du jeton**, chiffré en cache (`identity:token-two-factor-setup:{id}`, 10 minutes, `identity.two_factor_setup_minutes`). Rien n'est écrit sur le compte avant la confirmation : le secret en attente d'un autre jeton ou d'une session web n'est ni lu, ni réutilisé, ni divulgué. Rappeler la route en génère un neuf pour ce jeton. 409 `two_factor_already_enabled` si la 2FA est confirmée.
- `POST /me/two-factor/confirmation` : code TOTP à 6 chiffres, anti-rejeu 150 s (même clé que la connexion, donc le code de confirmation ne sert pas de preuve ailleurs), 5 codes faux détruisent le secret. Le compte est verrouillé puis relu : une 2FA confirmée entre-temps donne 409 sans écraser le facteur. Contrairement au web (qui révoque tous les jetons), les **autres** jetons et sessions sont révoqués et le jeton courant est gardé et reçoit une preuve par code. Codes de secours rendus une seule fois ; audit `auth.two_factor.enabled`, notification.
- `DELETE /me/two-factor` et `POST /me/two-factor/recovery-codes` : `two-factor` + `reauthenticated:two-factor` (code ou code de secours, jamais le mot de passe). Désactivation : autres jetons et sessions révoqués, audit `auth.two_factor.disabled`, notification. Comme le web, la désactivation n'est pas refusée quand une organisation impose la 2FA : l'accès à cette organisation est alors refusé (`EnterOrganization`), Identity ne dépendant d'aucun module (ADR 0005).
- Un opérateur actif (même avec un jeton mobile) reçoit 403 `operator_two_factor_server_only` ; un jeton console reçoit 403 `operator_token_forbidden`. Chaque écriture relit le compte sous verrou (pièges de l'ADR 0004) ; aucune transaction n'enveloppe une vérification qui peut échouer.
- Écarté : réutiliser les routes Fortify (leurs événements révoquent tous les jetons et le secret en attente est lié à la session) ; écrire le secret en attente sur le compte (il serait visible des sessions web et réutilisable).

### 3. Appareils : `DELETE /me/devices`

- `reauthenticated` ; révoque les jetons mobiles autres que le courant (ni jeton console, ni autre compte) ; réponse `{"data": {"revoked": n}}` ; audit `auth.token.revoked_others`.

### 4. Photo de profil : `GET|POST|DELETE /me/avatar`

- Stockage privé hors racine web (disque `avatars`, `storage/app/avatars`, 0600), nom régénéré (UUID v7), colonne `users.avatar_file_id` (migration additive). Identity n'utilise pas le module Documents (stockage de l'organisation courante, lien interdit par l'ADR 0005).
- Dépôt multipart `file` : JPEG, PNG ou WebP lus sur le contenu, 2 Mo, de 32 à 4096 px, code (`<?php`, `<script`, `<svg`, `<html`) refusé ; l'image est réencodée sans EXIF et réduite à 1024 px. Lecture : octets, `private, max-age=3600`, `nosniff`, CSP `sandbox`, `Vary: Authorization`, URL versionnée par `avatar_url` (`GET /me`). Le compte ne lit que sa propre photo ; la photo d'un compte supprimé est effacée (`AccountDeleted`).
- Tests : `TokenTwoFactorTest`, `TokenAccountSecurityTest`, `AvatarTest`.
