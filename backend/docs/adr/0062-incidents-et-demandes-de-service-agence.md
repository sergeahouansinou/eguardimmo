# ADR 0062 — Incidents sur éléments d'état des lieux et demandes de service (application mobile agence)

Statut : proposé (2026-12-22), à relire avant fusion. Exigence de l'utilisateur du 2026-12-21 : l'application mobile agence couvre tout l'espace agence (maquettes « Incidents » et « Demandes de service »). Crée le module `Incidents` ; ne modifie aucune décision acceptée. Touche les ADR 0005 (liens autorisés), 0006, 0014, 0016, 0029 et 0038.

Chemins : `app/…`, `tests/…`, `docs/…` sont relatifs à `backend/`.

## Contexte

- Les maquettes « Incidents » (liste filtrable par statut avec recherche, détail avec changement de statut, suppression et tâches correctives, création) décrivent des anomalies relevées sur un **élément** d'un lot (zone, élément, état constaté), issues d'un état des lieux ou saisies à la main. Le dépôt n'a pas ce domaine : Maintenance porte des **interventions** (cycle signalement, devis, visite, facture, ADR 0029) et Planning des **tâches** (ADR 0038).
- Les maquettes 119 à 121 « demandes de service » montrent des signalements d'un locataire que l'agence qualifie, classe sans suite ou annule. Ce domaine existe : ce sont les interventions de Maintenance au statut `reported`.
- Le registre des éléments d'état des lieux (liste des pièces et éléments constatés avec leur état) n'existe pas encore dans le module Inspections : aucune table ni PublicApi ne le sert.
- Une tâche corrective est une tâche Planning ordinaire (assignée, échue, rappelée). Planning ne connaît aucun module appelant : il n'avait pas de PublicApi.

## Décision

### 1. Un module `Incidents`, distinct de Maintenance

- Module `app/Modules/Incidents` (famille Gestion), `IncidentsServiceProvider`, routes sous `/api/v1/org/{organization}/incidents`, noms `incidents.*`.
- Liens autorisés (à ajouter à l'ADR 0005) : Incidents → Properties (`UnitDirectory`, lot, bien et adresse), Leases (`LeaseDirectory::occupancyAt`, bail en cours du lot), Organizations (`MembershipDirectory`, noms ; `OrganizationDirectory::timezone`, jour de l'organisation) et Planning (`PublicApi\CorrectiveTasks`, plus `Data\NewTaskData`, `Data\TaskViewData` et `Enums\TaskPriority`). Aucun module n'appelle Incidents. Aucun lien vers Maintenance, Inspections ni Notifications.
- Pas de clé étrangère SQL vers un autre module : `unit_id`, `property_id`, `lease_id`, `task_id`, `inspection_id` et `inspection_element_id` sont des identifiants sans contrainte (hors `organization_id`).

### 2. Données

`incidents` : `id` (UUID), `organization_id`, `unit_id`, `property_id` (déduit du lot, nullable), `lease_id` (bail signé qui occupe le lot le jour de la création, sinon nul), `zone` (80), `element` (120), `condition` (`new`, `ok`, `damaged`, `missing`, `broken`, nullable), `condition_note` (500), `inspection_id` et `inspection_element_id` (références réservées, nullables, **aucune vérification croisée**), `priority` (`high`, `medium`, `low`), `status` (`pending`, `in_progress`, `resolved`, `ignored`, `cancelled`, défaut `pending`), `description`, `reported_by_user_id`, `reported_on`, `resolved_on`, `client_id`, `lock_version`, horodatages à la microseconde, `deleted_at`.
- CHECK (MySQL, `Checks::add`) : les trois énumérations ; `(status = 'resolved') = (resolved_on IS NOT NULL)`.
- Index `(organization_id, status, reported_on, id)`, `(organization_id, unit_id)` ; uniques `(organization_id, id)` et `(organization_id, client_id)`.
- `incident_tasks` : `id`, `organization_id`, `incident_id`, `task_id`, `created_at` ; unique `(incident_id, task_id)` ; clé étrangère composite `(organization_id, incident_id)` vers `incidents`.
- Modèles `Incident` (`Auditable`, description et note masquées au journal, `SoftDeletes`) et `IncidentTask`. Aucun déclencheur d'immuabilité : Planning n'en pose pas pour des tables comparables.
- `reported_on`, `resolved_on` : jour calendaire dans le fuseau de l'organisation (`OrganizationDirectory::timezone`), comme les échéances de Planning.

### 3. API

Lecture : tous les rôles (`organization`), `entitled:maintenance`, `throttle:120,1`. Écriture : `owner`, `admin`, `manager`, `throttle:60,1`. Jeton opérateur refusé (`no-operator-token`). Domaine `incidents` de la matrice des rôles (`RoleMatrix`) : `wwwr` (comme `planning` et `maintenance`).

| Méthode et chemin | Rôle | Effet |
|---|---|---|
| `GET /incidents` | tous | liste ; filtres `status`, `priority`, `unit_id`, `search` (80 au plus : description, zone, élément, référence du lot), `per_page`, `cursor` ; tri par identifiant décroissant. `meta` : `has_more`, `next_cursor`, `counts` (cinq statuts et `total`) |
| `GET /incidents/{incident}` | tous | représentation de la liste, plus `address` (adresse du lot) et `tasks` (tâches Planning liées) |
| `GET /incidents/elements` | tous | éléments d'état des lieux proposables (`unit_id`, `limit` 1 à 100, défaut 50) |
| `POST /incidents` | écriture | 201 ; rejeu par `client_id` : même contenu 200, autre contenu 409 `idempotency_key_reused` |
| `PATCH /incidents/{incident}/status` | écriture | `status` et `lock_version` requis |
| `DELETE /incidents/{incident}` | écriture | 204, suppression logique |
| `POST /incidents/{incident}/tasks` | écriture | 201, tâche corrective |

Règles :
- **Compteurs** : ils suivent la priorité, le lot et la recherche, jamais le statut (l'écran affiche les cinq compteurs et filtre par statut).
- **Création** : `unit_id` inconnu ou d'une autre organisation : 422 `incident_unit_invalid`. Le client n'envoie jamais `status`, `reported_by_user_id`, `reported_on`, `lease_id`, `property_id` ni `lock_version` (ignorés). Le bail est celui du lot au jour de création (bail principal d'abord) ; un lot libre donne un bail nul.
- **Statut** : toute transition entre les cinq statuts est permise (l'écran offre les cinq choix). Statut identique : 409 `incident_status_unchanged`. Version périmée : 409 `incident_version_conflict` (vérifiée avant l'identité du statut). `resolved` pose `resolved_on` au jour de l'organisation ; tout autre statut l'efface. Le changement est journalisé par `Auditable` (avant et après).
- **Suppression** : logique. La ligne et ses liens `incident_tasks` restent ; les tâches de Planning ne sont **pas** supprimées. Un incident supprimé répond 404 `incident_not_found`, comme un identifiant inconnu ou d'une autre organisation.
- **Déclarant** : `reporter` est le nom d'affichage d'un membre actif ; un ancien membre donne `null`. Même règle pour le responsable d'une tâche.

### 4. Tâches correctives par Planning

- `Planning\PublicApi\CorrectiveTasks` (nouveau) : `create()` appelle l'action `CreateTask` de Planning (liens vérifiés, responsable membre actif, rappel, événement d'attribution) et `find()` lit des tâches par identifiant. Planning n'est pas modifié ailleurs.
- La tâche reprend `unit_id`, `property_id` et `lease_id` de l'incident ; la priorité suit l'incident (`high` donne `urgent`, `medium` donne `normal`, `low` donne `low`). La création de la tâche et du lien `incident_tasks` se font dans la **même transaction**, sous verrou de l'incident.
- Rejeu par `client_id` : la tâche déjà créée pour cet incident est rendue (200, sans second lien) ; un `client_id` déjà pris par une tâche non liée à l'incident est refusé (409 `idempotency_key_reused`).
- Le détail relit l'avancement dans Planning (statut `open`, `done`, `cancelled`, jour de fin dans le fuseau de l'organisation) : aucune copie du statut de la tâche.

### 5. Éléments d'état des lieux : source débranchée

- Contrat `App\Modules\Incidents\Contracts\InspectionElementSource` : `list(?string $unitId, int $limit): list<InspectionElementData>`. Le service provider le lie à `EmptyInspectionElementSource`, qui rend une liste vide (`bindIf` : une autre liaison l'emporte).
- `GET /incidents/elements` répond donc `{"data": []}` tant que l'agent « états des lieux » n'a pas relié le registre. Le test du contrat lie une source factice.
- À noter pour ce raccordement : `Contracts` est un dossier privé du module au sens de `ArchTest` ; un autre module ne peut pas implémenter l'interface sans la déplacer vers `PublicApi` (ou sans ADR). Décision laissée à ce raccordement.

### 6. Demandes de service (maquettes 119 à 121) : Maintenance, sans nouveau module

Aucun code de ce module. Les écrans se branchent sur les routes existantes de Maintenance (ADR 0029), rôles `owner`, `admin`, `manager` en écriture :

| Écran | Route Maintenance |
|---|---|
| Liste, fiche | `GET /interventions`, `GET /interventions/{intervention}` ; une demande est une intervention au statut `reported` ; les autres statuts (`qualified`, `declined`, `cancelled`, `quoting`, `awaiting_approval`, `approved`, `scheduled`, `in_progress`, `completed`, `invoiced`, `closed`) étendent la même liste |
| Création | `POST /interventions` |
| Qualifier | `POST /interventions/{intervention}/qualify` |
| Classer sans suite | `POST /interventions/{intervention}/decline` |
| Annuler | `POST /interventions/{intervention}/cancel` |
| Commenter | `POST /interventions/{intervention}/comments` avec `visible_to_tenant` (booléen) |

- Les indicateurs de l'onglet Stats se calculent **côté application** à partir de la liste ; aucun endpoint d'agrégat.
- Maintenance expose, en plus, le téléphone et l'adresse e-mail du locataire dans `tenants[]` de la fiche (changement porté par le module Maintenance, hors de ce module).
- Les noms d'acteurs des commentaires ne sont **pas** exposés (l'écran affiche le rôle ou « Vous », jamais un nom).

## Options écartées

- **Tout dans Maintenance** (un incident serait une intervention de type « constat ») : le cycle d'une intervention (qualification, devis, approbation, visites, factures, plafond de travaux) n'a aucun sens pour une anomalie à pointer ; il faudrait masquer la moitié de ses statuts et brouillerait les compteurs et les droits (`maintenance_*`).
- **Incident = intervention** (créer une intervention à chaque incident, lier les deux) : double saisie, et un incident sans suite ne mérite ni prestataire ni facture ; la tâche corrective de Planning suffit pour le suivi interne. Rien n'interdit de créer plus tard une intervention depuis un incident.
- **Suppression physique** : contraire à la règle du dépôt (aucune suppression de donnée métier) ; la suppression logique garde la trace et le lien avec les tâches.
- **Statut `resolved` sans date** ou date saisie par le client : la date de résolution est un fait calculé côté serveur.
- **Matrice de transitions** (pending vers in_progress vers resolved seulement) : l'écran offre les cinq statuts à tout moment ; une règle serveur plus stricte casserait la correction d'une erreur de saisie.
- **Copier les éléments d'état des lieux dans Incidents** ou ajouter une clé étrangère vers Inspections : le registre n'existe pas ; une copie divergerait, une clé étrangère violerait l'ADR 0005.
- **Créer la tâche dans Incidents avec un modèle Planning** : interdit par `ArchTest` ; `PublicApi\CorrectiveTasks` réutilise les règles de Planning sans les dupliquer.

## Conséquences

- Nouvelle migration additive `2026_12_22_300000_create_incidents_tables` ; aucune donnée existante touchée.
- `RoleMatrix` (Organizations) doit déclarer le domaine `incidents` (`['incidents.*']`, `wwwr`) : sans lui, `RoleMatrixTest` signale des routes orphelines. `ActivityCatalog` peut ajouter `incident` (`incident`) et `incident_task` pour libeller le journal.
- Planning gagne un fichier (`PublicApi/CorrectiveTasks.php`) et son premier appelant externe ; ses tests restent inchangés.
- Tant que le registre d'éléments n'est pas relié, la création d'incident se fait par saisie libre de la zone et de l'élément (`inspection_id` et `inspection_element_id` restent nuls).
- Pas de notification ni d'événement : un incident n'avertit personne (hors attribution de la tâche corrective, gérée par Planning).
- Aucun rappel de résolution ni export : hors périmètre.

## Addendum (2026-12-22) — contact du locataire sur la fiche d'intervention

- `tenants[]` de `GET /interventions/{intervention}` et de `GET /interventions/context` porte désormais `phone` et `email` (nuls si absents), lus par `PartyDirectory::contactCards`, comme `supplier_contact`. Routes réservées à l'équipe (`owner`, `admin`, `manager`, `accountant`), déjà couvertes par `AccessTest` ; test : `InterventionBoardTest`.
- Écart connu : `GET /incidents/elements` rend une liste vide tant que `InspectionElementSource` n'est pas relié (décision 5) ; l'écran mobile « Signaler un incident » (choix d'un élément d'inspection) ne peut donc pas aboutir avant ce raccordement.
