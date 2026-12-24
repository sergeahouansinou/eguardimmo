# ADR 0061 — Housekeeping : tâches de ménage, états des chambres, assignation et statistiques

Statut : accepté (2026-12-22), appliqué par l'agent du lot « interventions ». Complète l'ADR 0003 (espaces), l'ADR 0006 (cloisonnement), l'ADR 0016 (journal), l'ADR 0017 (intégrité en base) et l'ADR 0029 (Maintenance : le ménage n'en fait pas partie). Pas d'impact juridique : aucune règle de droit n'est codée.

## Contexte

Les planches mobiles de l'agence `AgMenage` (112, onglets Tâches / Chambres / Stats), `AgMenageTache` (113), `AgMenageNouvelle` (114) et `AgEntretiens` (118) décrivent le ménage de locations meublées ou courtes : tâches `HK-XXXXXX` à statuts, types de nettoyage, priorités, checklist, assignation (manuelle et automatique), état de propreté de chaque chambre et bilan du jour. Aucun module backend n'existe pour cela : la Maintenance (ADR 0029) traite des interventions de réparation avec devis, plafond du mandat et imputation comptable, ce qui n'a rien à voir avec une tâche de nettoyage de quelques dizaines de minutes.

`AgEntretiens` (118) est la **même donnée** que `AgMenage` : mêmes références `HK-…`, mêmes statuts, même bouton « + » vers `AgMenageNouvelle`, mêmes cartes ouvrant `AgMenageTache`. Seule la présentation diffère (barre de priorité à gauche de la carte, recherche texte, pastilles de synthèse des chambres sans les comptes par type). Ce n'est pas un second concept.

## Décision

### Périmètre
- Un module **`Housekeeping`**, indépendant de Maintenance et de Planning. Il ne dépend que d'Identity (compte), d'Organizations (collaborateurs, fuseau) et de Properties (biens et lots, `UnitDirectory`).
- Deux vues mobiles (`ag-menage`, `ag-entretiens`) au-dessus des **mêmes routes API et des mêmes modèles de vue**. Aucune table ni route propre à « Entretiens ».
- **Hors périmètre** : notifications à l'assigné (les planches n'en montrent pas ; à ajouter avec l'ADR 0027), photos de chambre, récurrence automatique des tâches, planning du personnel d'entretien externe (pas de rôle « agent d'entretien » : les assignés sont des membres de l'organisation), facturation du ménage.

### Modèle (tables sans préfixe de module hors `housekeeping_`, `organization_id` partout)
- **`housekeeping_tasks`** : `reference` (`HK-` + 6 hexadécimaux majuscules, unique par organisation, tirée au hasard et recommencée en cas de collision), `property_id`, `unit_id` (nul = logement entier), `cleaning_type` (`departure | stay | deep | turndown | inspection`), `priority` (`low | normal | high | urgent`), `status` (`pending | in_progress | completed | inspected | cancelled`), `scheduled_on`, `assignee_user_id` et `assigned_at`, `started_at`, `completed_at`, `inspected_at`, `inspected_by_user_id`, `notes` (≤ 1000), `client_id` (idempotence de la création, unique par organisation), `created_by_user_id`, `datetimes(6)`. Bien, lot et assigné sont vérifiés par les PublicApi (pas de clé étrangère SQL vers un autre module).
- **`housekeeping_task_items`** : checklist (`position`, `label` ≤ 120, `done_at`), clé composite vers la tâche.
- **`housekeeping_room_states`** : un état par lot (`unit_id` unique par organisation), `condition` (`clean | dirty | inspected | out_of_service | unavailable`), `note` (≤ 120), `last_cleaned_at`.
- Statuts et conditions par `Checks::add` (jamais `ENUM`), MySQL seulement comme les autres modules.

### Cycle de vie d'une tâche
| Transition | De | Vers | Effet sur la chambre |
|---|---|---|---|
| `start` | `pending` | `in_progress` | aucun |
| `complete` | `in_progress` | `completed` | coche toute la checklist ; `clean`, `last_cleaned_at` |
| `inspect` | `completed` | `inspected` | `inspected` |
| `reopen` | `completed` | `in_progress` | `dirty` (inspection non conforme) |
| `cancel` | `pending`, `in_progress` | `cancelled` | aucun |

Toute autre transition : 409 `housekeeping_invalid_transition`. Chaque transition verrouille la tâche (`FOR UPDATE`) et enregistre l'acteur à l'audit. `inspected` et `cancelled` sont terminaux. Assigner une tâche terminée, inspectée ou annulée : 409 `housekeeping_task_closed`. La checklist ne se coche que pendant `in_progress` (409 `housekeeping_checklist_locked`). Les conditions bloquantes (`out_of_service`, `unavailable`) ne sont **jamais écrasées** par un effet de tâche ; seule la saisie explicite `PUT rooms/{unit}/condition` les change. Une tâche sans lot (« logement entier ») ne touche aucun état.

### Chambres
- Un lot sans ligne `housekeeping_room_states` est **propre** (`clean`) : on n'écrit rien tant que personne n'a rien constaté. Le nom affiché est la référence du lot.
- `GET rooms` liste tous les lots non archivés de l'organisation (via `UnitDirectory::portfolio()`), avec filtre `condition` et recherche `q`.
- Les planches ne montrent aucun écran pour changer la condition d'une chambre à la main : la route existe (équipe) mais l'application mobile ne l'utilise pas au premier lot (écart signalé).

### Assignation
- Assignables : membres **actifs** de l'organisation de rôle `owner`, `admin` ou `manager` (le comptable est en lecture seule). Autre cible ou membre inactif : 422 `housekeeping_assignee_invalid`.
- **Assignation automatique** : sur les tâches `pending` sans assigné, du plus urgent au moins urgent puis par date, chacune va au membre éligible le moins chargé **le jour de la tâche** (tâches ouvertes ce jour-là), puis le moins chargé au total, puis le plus petit identifiant (déterministe). Plafond de 500 tâches par appel, réponse `{ "data": { "assigned": n } }`. Aucune notification.

### Statistiques
`GET stats?date=AAAA-MM-JJ` (aujourd'hui dans le fuseau de l'organisation par défaut) : comptes par statut, comptes par type (tâches non annulées), `total` (non annulées), `done` (terminées + inspectées), `completion_rate` (entier, arrondi), `done_versus_previous_day` (écart de `done` avec la veille), `average_duration_minutes` (moyenne `completed_at - started_at` des tâches du jour terminées ou inspectées, nul sans donnée).

### Droits et sécurité
- Routes sous `org/{organization}/housekeeping`, `auth:sanctum` et `space:organization`. Lecture : tous les membres (dont le comptable). Écriture : `owner`, `admin`, `manager` (middleware de rôle ; matrice `RoleMatrix` : domaine `housekeeping`, `wwwr`). Comptable en écriture : 403 `role_forbidden`.
- Cloisonnement par organisation (portée globale) : la tâche d'une autre organisation répond 404 `housekeeping_task_not_found`.
- Création idempotente par `client_id` : rejeu identique 200, contenu différent 409 `idempotency_key_reused`.
- Date planifiée : de aujourd'hui (fuseau de l'organisation) à +365 jours inclus. Notes et libellés sans balise (`<`, `>`). Limites de débit : lecture 120/min, écriture 60/min, assignation automatique 10/min.
- Audit : `housekeeping_task`, `housekeeping_room_state` ajoutés au catalogue d'activité (« tâche de ménage », « état de chambre »).

## Options écartées
- **Réutiliser `Planning\Task`** : sans type de nettoyage, sans lot, sans effet sur l'état des chambres, et son cycle de vie (`todo/doing/done`) ne porte pas l'inspection.
- **Réutiliser `Maintenance\Intervention`** : devis, plafond de mandat, imputation comptable, référence séquentielle continue ; disproportionné et mêle deux responsabilités.
- **Un module « Entretiens » distinct** : même donnée que le ménage, aurait doublé les tables et les écrans.
- **Calculer l'état d'une chambre uniquement à partir de la dernière tâche** : ne permet pas « hors service » ni « indisponible » qui ne viennent d'aucune tâche.
- **Écrire une ligne d'état pour chaque lot à la création** : migration de masse et état « inventé » ; « propre par défaut » est explicite et documenté.

## Conséquences
- Une migration additive (`2026_12_22_100000_create_housekeeping_tables`) ; aucune donnée existante touchée. À jouer par `php artisan migrate` (pas de `migrate:fresh`).
- `RoleMatrix` et `ActivityCatalog` reçoivent une ligne chacun (fichiers partagés).
- Écarts avec les planches, à valider : pas de rôle « Agent d'entretien » (libellé du rôle = rôle du membre) ; pas de notification d'assignation ; pas d'écran de saisie manuelle de la condition d'une chambre ; la durée moyenne et le « +N vs veille » sont calculés par le serveur (les planches les codent en dur).
