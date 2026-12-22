# ADR 0063 — Équipements et plans de maintenance

Statut : proposé (2026-12-22), à relire avant fusion. Complète l'ADR 0029 (maintenance et interventions), dont le « Reste à faire » nommait les équipements et la maintenance préventive, et l'ADR 0005 (module Maintenance). Aucune décision de l'ADR 0029 n'est rouverte : l'`intervention` reste l'unique agrégat de travail. Besoin : les écrans mobiles « équipements » et « plans de maintenance » (liste, fiche, aperçu), le démarrage des travaux et la liste de contrôle d'une intervention.

## Contexte

- L'ADR 0029 écartait de son périmètre « contrats d'entretien et plans de maintenance préventive » et attendait « `equipment_id` quand Properties les portera ». Properties ne porte pas d'équipements et ne le fera pas : un équipement n'a de sens que pour la maintenance (garantie, entretien, pannes).
- Les interventions préventives (entretien annuel de chaudière, contrôle d'extincteurs) naissent aujourd'hui à la main, une par une, sans lien avec l'objet entretenu ni liste de points à contrôler.
- Le mobile a besoin de trois choses que l'API ne donnait pas : savoir quels équipements d'un bien sont en panne ou à entretenir, programmer l'entretien récurrent, et suivre sur le terrain l'avancement d'une intervention (démarrer, cocher les points).

## Décision

### 1. Un seul agrégat de travail : l'intervention
Les « interventions du journal » d'un équipement sont des lignes de `interventions` portant `equipment_id` ; il n'y a pas de table d'historique parallèle. Un plan de maintenance **génère** des interventions (`maintenance_plan_id`) ; il n'est jamais lui-même une intervention.

### 2. Modèle (module Maintenance, migration additive `2026_12_22_100000_create_equipment_and_maintenance_plans`)
- **`equipment`** (modèle `Equipment`, référence `EQP-0012`) : `property_id` (obligatoire), `unit_id` (nul = parties communes du bien), `name` (≤ 120), `brand`, `model`, `serial_number` (≤ 120), `category`, `status`, `installed_on`, `warranty_ends_on`, `notes` (≤ 1000), `lock_version`. Bien et lot sont lus par `UnitDirectory` sans clé étrangère (ADR 0005) ; le lot doit appartenir au bien et le bien ne doit pas être archivé (422 `equipment_placement_invalid`).
- **`maintenance_plans`** (référence `PLN-0009`) : `equipment_id` (clé étrangère composite `organization_id`, `equipment_id`), `title` (≤ 120), `description` (≤ 1000), `frequency`, `priority` (`urgent | normal | low`, celle de `interventions`), `estimated_minutes` (1 à 1440), `assignee_user_id`, `is_active`, `next_due_on`, `last_run_on`, `notes`, `lock_version`, **`deleted_at`** (suppression logique).
- **`maintenance_plan_items`** : la liste de contrôle modèle du plan (`position`, `label` ≤ 200 ; 30 points au plus).
- **`intervention_checklist_items`** : la copie de cette liste dans chaque intervention générée, avec `done`, `done_at`, `done_by_user_id`.
- **`interventions`** gagne `equipment_id`, `maintenance_plan_id` et `started_on` (nullables, additif) ; deux index `(organization_id, equipment_id)` et `(organization_id, maintenance_plan_id)`. Pas de clé étrangère sur `interventions` : SQLite ne sait pas l'ajouter après coup, et le contrôle d'appartenance est fait par l'Action.
- **`equipment_sequences`**, **`maintenance_plan_sequences`** : références continues par organisation (`ContinuousCounter`, sous verrou, dans la transaction de création).
- `equipment` et `maintenance_plans` portent `idempotency_key` (unique par organisation, `<acteur>:<clé du client>`) et `request_hash`, comme `interventions`. Tous les modèles portent `BelongsToOrganization` ; `Equipment` et `MaintenancePlan` sont `Auditable` (numéros de série et notes masqués à l'audit) ; entrées ajoutées au morph map.
- Valeurs par `Checks::add` (jamais `ENUM`) : `EquipmentCategory` (`plumbing`, `electrical`, `hvac`, `elevator`, `fire_safety`, `security`, `appliance`, `structure`, `other`), `PlanFrequency` (`daily`, `weekly`, `biweekly`, `monthly`, `quarterly`, `semiannual`, `annual`).

### 3. États d'un équipement
`operational → needs_maintenance` ; `needs_maintenance → under_repair | operational` ; `under_repair → operational | out_of_service` ; `out_of_service → operational`. Toute autre demande, y compris vers l'état courant, est refusée : 409 `equipment_transition_invalid`. `POST /equipment/{id}/status` verrouille la ligne (`FOR UPDATE`), accepte un `lock_version` facultatif (409 `equipment_stale_version` en cas d'écart), incrémente la version et journalise (`maintenance.equipment.status_changed`). L'état d'un équipement est saisi par l'équipe : il n'est pas déduit des interventions, qui peuvent être plusieurs ou sans lien avec la panne.

### 4. Plans et génération
- `PlanFrequency::advance()` ajoute un jour, une semaine, deux semaines, un mois, trois mois, six mois ou un an, **sans débordement de fin de mois** (31 janvier + 1 mois = 28 février).
- Création : `first_due_on` (≥ aujourd'hui) ; absent, l'échéance est une période de la fréquence après aujourd'hui. Le plan naît actif. `assignee_user_id` doit être un membre actif de l'organisation (`MembershipDirectory`, 422 `maintenance_plan_assignee_invalid`).
- **Génération** `POST /maintenance-plans/generate` : pour chaque plan actif, non supprimé, dont `next_due_on <= aujourd'hui` et **sans intervention ouverte** déjà générée par lui (`InterventionStatus::open()`), une intervention est créée (origine `team`, état `reported`, priorité du plan, bien et lot de l'équipement, `due_on = next_due_on`, responsabilité indéterminée, devise de l'organisation, référence continue, événement « Intervention générée par le plan PLN-xxxx. », liste de contrôle copiée), puis le plan avance : `last_run_on = aujourd'hui`, `next_due_on` avancé **jusqu'à dépasser aujourd'hui** (un plan en retard de six mois ne produit qu'une intervention, pas six).
  - La nature de l'intervention vient du sens système du vocabulaire `intervention_nature` : `plumbing` pour la plomberie, `electrical` pour l'électricité, `heating` pour le chauffage et la ventilation (`hvac`), `other` pour toutes les autres catégories et à défaut de valeur trouvée ; aucune valeur : 422 `maintenance_plan_nature_unavailable`.
  - **Rejouable sans doublon** : chaque plan est traité dans sa propre transaction, ligne verrouillée, état relu sous verrou ; deux appels concurrents ne créent qu'une intervention. Un `Idempotency-Key` facultatif rend, pendant 24 heures, la même réponse au même acteur (cache applicatif) ; mal formé, il est refusé (422).
  - Au plus 200 plans par appel (les suivants au prochain), débit serré (6 par minute et par utilisateur).
  - Aucune planification automatique dans ce lot : l'appel est déclenché par l'équipe (mobile). Une commande planifiée pourra appeler la même Action sous `CurrentOrganization::run()`.
- **Suppression** : `DELETE /maintenance-plans/{id}` est logique (`deleted_at`) ; le plan quitte listes, aperçu et génération, les interventions déjà générées restent. Pas de restauration exposée. Une clé d'idempotence reste attachée à sa ressource supprimée : la rejouer renvoie 409 (`maintenance_idempotency_key_reused`).
- Activer ou désactiver est idempotent : un plan déjà dans l'état demandé n'est pas réécrit (version inchangée).

### 5. Interventions : liens, démarrage, liste de contrôle
- `POST /interventions` accepte `equipment_id` (appartenir à l'organisation : 404 `equipment_not_found` ; au même bien que le lot : 422 `equipment_placement_invalid`) et `due_on` (≥ aujourd'hui). Sans lot ni parties communes désignés, le lieu est celui de l'équipement. L'empreinte d'idempotence les inclut **seulement s'ils sont présents**, pour que les clés déjà enregistrées gardent leur empreinte.
- `POST /interventions/{id}/start` (`lock_version` obligatoire) : `scheduled → in_progress`, `started_on = aujourd'hui`, événement « Travaux démarrés. » (visible du locataire, texte générique), audit. Même gabarit que `complete`. Les chemins existants vers `in_progress` (visite effectuée) ne posent pas `started_on`.
- `PATCH /interventions/{id}/checklist/{item}` : coche ou décoche (`done_at`, `done_by_user_id`). **Ne modifie pas `lock_version`** : cocher un point n'est pas une transition ; l'intervention n'est verrouillée que le temps de l'écriture. Refus 409 `intervention_transition_invalid` dans un état terminal (`declined`, `cancelled`, `closed`).
- La fiche d'une intervention gagne `equipment` (`{id, reference, name, category}`) et `checklist` ; liste et fiche portent `equipment_id`, `maintenance_plan_id`, `started_on`. Les listes ne chargent ni équipement ni liste de contrôle (aucune requête par ligne).

### 6. Routes (`/api/v1/org/{organization}`, `maintenance.*`, `entitled:maintenance`)

| Route | Rôles | Débit |
|---|---|---|
| `GET equipment`, `GET equipment/{id}`, `GET maintenance-plans`, `GET maintenance-plans/{id}`, `GET maintenance/overview` | propriétaire, administrateur, gestionnaire, comptable | 120/min (`maintenance-equipement-lecture`) |
| `POST equipment`, `POST equipment/{id}/status`, `POST maintenance-plans`, `POST maintenance-plans/{id}/activate`, `…/deactivate`, `DELETE maintenance-plans/{id}`, `POST interventions/{id}/start`, `PATCH interventions/{id}/checklist/{item}` | propriétaire, administrateur, gestionnaire | 60/min (`maintenance-equipement-ecriture`) |
| `POST maintenance-plans/generate` | idem | 60/min et 6/min (`maintenance-plans-generation`) |

Les créations (`POST equipment`, `POST maintenance-plans`) exigent `Idempotency-Key` (422 `idempotency_key_required`) : 201 à la création, 200 au rejeu, 409 si la clé revient avec un autre contenu. Listes par curseur (`data` et `meta.next_cursor`, filtres `status`, `category`, `search` pour les équipements ; `active`, `equipment_id`, `search` pour les plans). Le client n'envoie jamais `status`, `reference`, `organization_id`, `is_active`, `last_run_on`, `next_due_on`, `lock_version` à la création : ils sont ignorés.

### 7. Indicateurs (`GET maintenance/overview`)
- `equipment` : total et un compteur par état.
- `plans` : `active`, `inactive`, `overdue` (actifs, non supprimés, `next_due_on` avant aujourd'hui).
- `interventions.this_month` : interventions de l'organisation dont `reported_on` tombe dans le mois courant (borne semi-ouverte `[1er du mois, 1er du mois suivant[`).
- `interventions.average_days` : moyenne, à une décimale, de `completed_on − reported_on` en jours sur les interventions `completed`, `invoiced` ou `closed` dont `completed_on` tombe dans les 90 derniers jours ; `null` sans donnée. Calculée sur des couples de dates regroupés, pas sur chaque ligne.
- `last_maintenance_on` d'un équipement : plus récente `completed_on` de ses interventions terminées, facturées ou clôturées. `next_maintenance_on` : plus proche `next_due_on` de ses plans actifs. Lus par page en deux requêtes groupées.

### 8. Sécurité
- Groupes de routes avec `organization:` et `entitled:maintenance` ; le comptable lit, n'écrit pas ; un locataire ou un compte étranger à l'organisation reçoit 404 comme ailleurs dans le module.
- Chaque lecture et chaque écriture passe par `BelongsToOrganization` : équipement, plan, point de liste, intervention d'une autre organisation introuvables (404). Le point de liste est cherché **dans l'intervention de l'URL** (`item` d'une autre intervention : 404).
- Validation en liste blanche ; aucune affectation de masse (les Actions construisent les attributs, jamais `$request->all()`) ; SQL paramétré, `LIKE` avec échappement (`LikePattern`) ; `whereUuid` sur chaque identifiant.
- Bien, lot et responsable vérifiés par les PublicApi de Properties et d'Organizations dans l'organisation courante.
- Aucune donnée personnelle dans les `metadata` d'audit (références et compteurs seulement). Réponses `private, no-store` (middleware `maintenance.private`).

## Options écartées

- **Équipements dans Properties** : le module Properties décrit le patrimoine (sites, lots, occupation) ; un équipement a un cycle de vie propre (garantie, panne, entretien) qui n'intéresse que la maintenance. Ajouterait un lien Properties → Maintenance absent de l'ADR 0005.
- **Table d'historique des interventions d'un équipement** : une seconde source de vérité à tenir cohérente avec `interventions` (statuts, dates, annulations). La colonne `equipment_id` suffit.
- **État de l'équipement déduit des interventions** : une intervention ouverte ne signifie pas une panne, et plusieurs peuvent porter sur un même équipement.
- **Génération par tâche planifiée seule** : le besoin immédiat est un déclenchement par l'équipe depuis le mobile ; l'Action réutilisable permettra d'ajouter la commande plus tard sans autre décision.
- **Génération de toutes les occurrences en retard** : un plan resté inactif six mois produirait six interventions identiques ; une seule, plus l'échéance avancée, représente le travail réel.
- **Suppression physique d'un plan** : les interventions générées gardent `maintenance_plan_id` ; la suppression logique conserve la trace et la référence.
- **Clé étrangère SQL de `interventions` vers `equipment` et `maintenance_plans`** : non réalisable en SQLite sans reconstruire la table (et ses triggers d'intégrité) ; l'appartenance est contrôlée à l'écriture, l'organisation étant imposée par le contexte.
- **Cocher un point sous `lock_version`** : deux techniciens cocheraient des points différents au même instant et l'un recevrait 409 sans raison ; le point est une ligne indépendante.
- **Coche autorisée jusqu'à `closed` seulement** (au lieu des trois états terminaux) : `closed` est déjà terminal ; refuser aussi `declined` et `cancelled` évite d'écrire dans une intervention abandonnée.

## Conséquences

- **ADR 0005** : aucun nouveau lien entre modules (Maintenance lit déjà Properties et Organizations par leurs PublicApi : `UnitDirectory`, `MembershipDirectory`, `OrganizationDirectory`, et Catalog par `TermDirectory`).
- **ADR 0029** : « équipements » et « maintenance préventive » quittent le « Reste à faire » ; les contrats d'entretien restent traités par l'ADR 0064.
- Nouveaux codes d'erreur (`Enums/ErrorCode`) : `equipment_not_found`, `maintenance_plan_not_found`, `intervention_checklist_item_not_found` (404) ; `equipment_transition_invalid`, `equipment_stale_version` (409) ; `equipment_placement_invalid`, `maintenance_plan_assignee_invalid`, `maintenance_plan_nature_unavailable` (422).
- Nouvelles actions d'audit : `maintenance.equipment.status_changed`, `maintenance.plan.{activated|deactivated|deleted|generated}`, `maintenance.intervention.started`, `maintenance.checklist.toggled`, en plus des événements de modèle (`Equipment`, `MaintenancePlan`).
- **Reste à faire** : commande planifiée de génération ; modification d'un équipement et d'un plan (`PATCH`) ; restauration d'un plan supprimé ; photos et documents d'un équipement (Documents, `SubjectType`) ; alerte de fin de garantie (pièces à échéance, ADR 0021) ; `started_on` posé aussi par la visite effectuée.
