# ADR 0047 — Transfert de propriété d'agence

Statut : proposé (2026-12-22), à relire avant fusion. Maquette mobile « CptTransfert » (35) : le titulaire d'une agence propose à un membre actif de reprendre la propriété ; le destinataire accepte avec son mot de passe ou refuse. Complète l'ADR 0005 (amendement du jour) ; aucune décision acceptée n'est rouverte.

## Décision

### 1. Modèle

- `organization_ownership_transfers` : un transfert entre deux membres d'une même organisation (`from_member_id` titulaire, `to_member_id` destinataire, comptes copiés pour la lecture hors organisation), statut `pending | accepted | refused | cancelled | expired`, motif facultatif du titulaire, motif de refus, échéance **fixée par le serveur à 7 jours**.
- Un seul transfert en attente par organisation : colonne générée `open_organization_id` (valeur seulement tant que le statut est `pending`) portant un index unique. Le lancement concurrent échoue en base, pas seulement en code.
- `organization_ownership_transfer_events` : journal en ajout seul (déclencheurs de refus d'UPDATE et de DELETE), genre, acteur, empreinte HMAC de l'IP (jamais l'IP en clair), agent utilisateur tronqué. Acteur nul pour l'expiration automatique. Le transfert ne peut changer que son statut, le motif de refus et la date de réponse.

### 2. Règles

- Lancer : titulaire seul (`organization:owner`), 2FA confirmée, preuve 2FA fraîche (`reauthenticated:two-factor`, ADR 0045). Destinataire : autre membre **actif**, non titulaire, avec la 2FA confirmée (vérifié au lancement et à l'acceptation).
- Annuler : titulaire seul, tant que le transfert est en attente.
- Accepter : destinataire seul, **mot de passe saisi** (vérifié avant tout examen de l'état, pour qu'aucun code d'erreur ne serve d'oracle), via `Identity\PublicApi\AccountPasswords` : verrou progressif par compte (10 échecs par heure puis 15 min doublées, ADR 0045), verrou par IP, `throttle` 5 par minute. Mauvais mot de passe : 422 `ownership_transfer_password_invalid` ; compte sans mot de passe (connexion sociale) : 422 `ownership_transfer_password_unavailable`.
- Échange des rôles dans une transaction verrouillant l'organisation puis les deux membres (ordre des identifiants) : le destinataire devient titulaire (portée « tout »), l'ancien titulaire devient administrateur. Invariants : un seul titulaire, au moins un administrateur. Les gardes `OwnerImmutable` de la gestion d'équipe ne s'appliquent pas à cette action dédiée.
- Rejeu : une acceptation (ou un refus) rejouée par le même compte renvoie le même résultat sans rien refaire ; tout autre état clos répond 409 `ownership_transfer_not_pending`.
- Un membre ou un rôle changé entre le lancement et l'acceptation : 409 `ownership_transfer_stale`. Organisation suspendue : acceptation refusée.
- Expiration : statut effectif calculé à la lecture (jamais « en attente » au-delà de l'échéance) et commande horaire `organizations:expire-ownership-transfers` qui écrit l'état, le journal et la notification du titulaire.
- Lecture : le destinataire et le titulaire d'origine, jamais un tiers ; hors de ce cercle, 404 identique à « inexistant ».

### 3. API

| Verbe et chemin | Qui | Corps | Réponse |
|---|---|---|---|
| `POST /org/{org}/ownership-transfer` | titulaire | `member_id`, `reason?` | 201 transfert |
| `GET /org/{org}/ownership-transfer` | titulaire | – | dernier transfert ou `{"data": null}` |
| `DELETE /org/{org}/ownership-transfer` | titulaire | – | transfert annulé |
| `GET /me/ownership-transfers` | participant | – | en attente et traités depuis 30 jours |
| `GET /me/ownership-transfers/{id}` | participant | – | transfert |
| `POST /me/ownership-transfers/{id}/acceptance` | destinataire | `password` | transfert accepté |
| `POST /me/ownership-transfers/{id}/refusal` | destinataire | `reason?` (500 max) | transfert refusé |

Ressource : `id`, `status`, `viewer` (`recipient|owner`), `can_respond`, `organization {id, name, logo, stats}`, `from {name, email}`, `to {name, email}`, `reason`, `refusal_reason`, `initiated_at`, `expires_at`, `responded_at`.

### 4. Notifications (ADR 0027)

Types `account.ownership_transfer_{requested,accepted,refused,expired,cancelled}`, audience compte, canaux in-app et e-mail, aucun contenu sensible. Demande et annulation au destinataire ; acceptation, refus et expiration au titulaire.

## Écarts et points ouverts

- `organization.stats` (biens, locataires) reste `null` : les compter exigerait que Organizations appelle Properties et Leases (cycle). L'écran masque la ligne ; à trancher si le chiffre est voulu.
- `Organization.created_by_user_id` n'est pas modifié : il ne sert qu'au plafond de création d'organisations et à l'historique.
- Abonnement et facturation : aucune notion de titulaire dans Subscriptions ; la responsabilité contractuelle change par le rôle, sans écriture supplémentaire. La mention « abonnement et facturation passent sous votre responsabilité » de la maquette est à valider juridiquement.
- Avec la 2FA active, la maquette demande le mot de passe seul pour accepter (pas de code 2FA), plus faible que l'ADR 0045 pour une preuve ; compensé par la 2FA obligatoire du destinataire, le verrou progressif et la notification au titulaire. À trancher.
