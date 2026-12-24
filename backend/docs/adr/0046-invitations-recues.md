# ADR 0046 — Invitations reçues du compte (mobile)

Statut : proposé (2026-12-22), à relire avant fusion. Exigence de l'utilisateur du 2026-12-21 : le mobile se suffit à lui-même. Complète l'ADR 0005 (amendement du 2026-12-22) ; aucune décision des ADR 0004 (preuve de session) ni 0032 n'est rouverte.

## Contexte

- Une invitation n'était acceptable que par le lien reçu par e-mail (jeton hashé en base, illisible). Un compte mobile ne peut ni voir ses invitations en attente ni les refuser.
- Trois sortes : équipe (ligne `organization_members` au statut `invited`), locataire (`tenant_invitations`) et propriétaire (`owner_invitations`, code d'appariement à 6 chiffres, 5 essais).

## Décision

### 1. Une liste et trois actions, par identifiant d'invitation

- `GET /api/v1/me/invitations` : invitations vivantes, puis expirées depuis moins de 30 jours (`EXPIRED_DAYS`). `meta.two_factor_enabled` dit si le compte a une 2FA confirmée.
- `POST /api/v1/me/invitations/{uuid}/acceptance` (corps `consent`, `code`), `/refusal`, `/dismissal`. Les jetons restent illisibles : l'identifiant d'invitation est la seule clé, et **l'adresse e-mail confirmée du compte connecté** est la seule frontière d'autorisation (filtre en minuscules dans chaque requête, jamais déduit du client).
- Inconnue, d'un autre compte, déjà traitée, adresse non confirmée : même 404 `received_invitation_not_found`, même durée (pas d'énumération).
- Middleware : `auth:sanctum`, `no-operator-token`, `verified`, `parties.private` (`Cache-Control: no-store, private`) ; limites nommées par lecture (60/min), acceptation (10/min) et écriture (20/min).

### 2. Hébergement

- Le regroupement vit dans Parties (`Queries\ReceivedInvitations`) qui appelle `Organizations\PublicApi\MemberInvitations` et `Identity\PublicApi\AccountInvitations`. Chaque module garde ses écritures et son audit.
- Les chemins existants par jeton sont conservés ; leurs actions partagent désormais le même cœur (`AcceptInvitation::join`, `ConsumeTenantInvitation::accept`, `ConsumeOwnerInvitation::accept`) pour ne pas diverger. `AcceptInvitation::join` revérifie en plus l'expiration de la ligne.

### 3. Règles par sorte

- Équipe : acceptation = ligne `active` ; 403 `two_factor_required` si l'organisation exige la 2FA (`two_factor_required`) et que le compte n'en a pas (le contrôle existant à l'entrée dans l'organisation est conservé) ; 409 `already_member`. Refus = ligne archivée (suppression logique) et jeton effacé ; `InviteMember` réutilise la ligne archivée, l'agence peut réinviter.
- Locataire : `consent=true` obligatoire (version `2026-11`), puis rattachement de la partie par Parties.
- Propriétaire : `consent=true` **et** code d'appariement obligatoires ; le code n'est jamais contourné, 5 essais faux bloquent l'invitation (comportement existant, compteur partagé avec le chemin par jeton).
- Refus locataire et propriétaire : révocation `revoked_by = Account` (valeur d'énumération existante), jeton ou code effacé ; l'agence peut réinviter.

### 4. Expiration et masquage

- Expirée : ni acceptation ni refus (409 `received_invitation_expired`).
- Masquer (`dismissal`) : réservé aux expirées (409 `received_invitation_not_expired` sinon), idempotent, **additif** : table `invitation_dismissals (user_id, invitation_id, kind, dismissed_at)`, unique `(user_id, invitation_id)`, purgée à la suppression du compte. Aucune invitation n'est modifiée ni supprimée, l'agence la voit toujours.

### 5. Audit

`organizations.invitation.{accepted,declined}`, `identity.{tenant,owner}_invitation.{accepted,revoked}` (`declined: true`), `parties.received_invitation.dismissed`. Jamais de jeton, de code ni d'adresse dans la charge utile.

## Options écartées

- Accepter par jeton depuis le mobile : le jeton n'est pas lisible (hash), et l'afficher dans la liste serait une fuite.
- Accepter sans consentement explicite côté serveur : le consentement locataire et propriétaire est une preuve RGPD ; le mobile envoie `consent=true` après le toucher sur « Accepter » (décision produit à confirmer).
- Contourner le code d'appariement pour un compte connecté : il prouve que la personne a reçu le courrier, pas seulement qu'elle possède l'adresse.
- Supprimer l'invitation pour la « masquer » : supprime la trace de l'agence ; table de masquage additive retenue.
- Un module dédié « Invitations » : trois dépendances croisées pour du pur regroupement ; Parties porte déjà les rattachements.

## Conséquences et limites

- Une invitation propriétaire déjà passée au statut `expired` par la tâche planifiée n'est plus rattachable à l'adresse (remplacée par une empreinte) et disparaît de la liste ; seules les invitations encore `pending` mais échues sont affichées « expirées ».
- Aucune notification à l'invitant sur acceptation ou refus (audit seulement) : à décider côté produit.
- Aucune variable d'environnement nouvelle ; migration additive `2026_12_22_200000_create_invitation_dismissals_table`.
