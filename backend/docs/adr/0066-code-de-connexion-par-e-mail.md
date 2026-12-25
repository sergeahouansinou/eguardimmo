# 0066 — Code de connexion par e-mail, en secours du second facteur

- **Statut** : accepté (25 décembre 2026, demande du propriétaire du produit)
- **Complète** : [0004](0004-authentification-centralisee.md), [0045](0045-reauthentification-du-jeton-mobile.md)

## Contexte

Un compte à double authentification qui n'a plus son application ne peut se connecter qu'avec un code de secours.

## Décision

À l'étape du second facteur **de la connexion**, tout compte (opérateurs de la console compris) peut demander un code à 6 chiffres envoyé à l'adresse e-mail du compte.

- Réservé aux comptes dont la double authentification est confirmée, après le premier facteur : mot de passe, ou connexion Google ou Apple (même risque « boîte mail » que ci-dessous, accepté).
- Une suspension du compte ou un changement de mot de passe annule la connexion en attente, qui ne dépasse pas 30 minutes. Le code ne permet ni d'activer le second facteur, ni de le remplacer.
- Code à usage unique, valable 10 minutes, 5 essais ; un envoi par minute et 5 par heure et par compte. Seule son empreinte est conservée (cache).
- Lié à la connexion en cours : défi mobile, session web, ou console. Un code demandé par un canal ne vaut pas sur un autre.
- Ne vaut **jamais** preuve de second facteur : `reauthenticated:two-factor`, preuves de décision et actions sensibles exigent toujours l'application ou un code de secours.
- Envoi, succès et échec sont journalisés (`auth.two_factor.email_sent`, `email_used`, `failed`).

## Contrat

| Canal | Demande du code | Validation |
|---|---|---|
| Mobile | `POST /api/v1/auth/token/two-factor/email` `{challenge}` | `POST /api/v1/auth/token/two-factor` `{challenge, email_code}` |
| Web | `POST /auth/two-factor-challenge/email` | `POST /auth/two-factor-challenge/email/verify` `{email_code}` |
| Console | `POST /api/v1/console/auth/email-code` `{email, password}` | `POST /api/v1/console/auth/token` `{email, password, email_code}` |

Demande acceptée : 202 `{"data": {"expires_in": 600, "resend_after": 60}}`. Trop d'envois : 429 avec `Retry-After`.

## Conséquence assumée

La réinitialisation du mot de passe passe par la même boîte : qui la contrôle peut prendre le compte, console comprise. Risque accepté par le propriétaire du produit.

## Écarté

Réserver le code aux locataires, ou l'interdire aux opérateurs : options présentées, non retenues.
