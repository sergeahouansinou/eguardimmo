# ADR 0065 — Planning d'équipe : services, affectations et indisponibilités

Statut : proposé (2026-12-22), à valider. Étend le module `Planning` (ADR 0038) pour les planches mobiles 135 à 138 (planning équipe, service, affectation, indisponibilité) et complète la fiche tâche des planches 132 à 134. Vaut pour `/org/{organization}`, organisations `agency`. Touche les ADR 0003, 0005, 0006, 0016, 0017 et 0038. Aucun texte légal relu : tout point juridique (congés, temps de travail) est **à confirmer** (ADR 0011).

## Contexte

- Les planches 135 à 138 montrent un planning d'équipe (semaine, services, indisponibilités, chiffres) que le module `Planning` ne portait pas : il n'avait que des événements et des tâches.
- Les écrans de détail parlent de suppression « irréversible », alors que l'ADR 0038 interdit la suppression physique des données métier.
- Les tâches des planches 132 et 133 exigent des champs absents de `TaskResource` : créateur, clôturé par, rôle du responsable, date de création, tâches annulées dans la liste.

## Décision

### 1. Tables (migration additive `2026_12_22_100000_create_planning_team_tables.php`)

| Table | Contenu |
|---|---|
| `planning_service_sequences` | compteur par organisation, numérotation continue sous verrou |
| `planning_services` | nom, type, statut, horaires `HH:MM`, couleur, jours de récurrence (1 = lundi à 7 = dimanche), description, référence `SRV-0001`, publication |
| `planning_assignments` | service, collaborateur, date, notes, assigné par |
| `planning_unavailabilities` | collaborateur, type, début, fin, motif, approbation (par, le) |

UUID partout, `organization_id` sur chaque table (`BelongsToOrganization`), suppression logique (`SoftDeletes`), journal d'audit `audit_logs`. Les dates calendaires `start_on`, `end_on`, `on_date` sont lues comme chaînes `Y-m-d` (le format de date des modèles `Y-m-d H:i:s.u` casse les casts `date`).

Types de service : `morning`, `afternoon`, `evening`, `night`, `full_day`, `custom`. Statuts : `draft`, `published`, `archived`. Types d'indisponibilité : `leave`, `sick`, `personal`, `training`, `other`.

### 2. Règles métier

1. Un service naît en brouillon ; seuls les services **publiés** reçoivent des affectations (409 `ServiceNotPublished`). Publier un service non brouillon : 409 `ServiceNotDraft`.
2. Un collaborateur actif de l'organisation uniquement ; une affectation par couple (service, collaborateur, jour) : 409 `AssignmentDuplicate`.
3. Un collaborateur ayant une indisponibilité **approuvée** ce jour-là ne peut être affecté : 409 `CollaboratorUnavailable`.
4. Une indisponibilité approuvée est en lecture seule : approbation répétée ou suppression refusées (409 `UnavailabilityApproved`) ; `UnavailabilityLocked` protège les modifications.
5. Fin d'indisponibilité postérieure ou égale au début ; durée en jours calendaires inclusifs (`days`).
6. Supprimer un service supprime logiquement ses affectations dans la même transaction. Les lignes restent en base et dans l'audit : le mot « irréversible » des planches vaut pour l'utilisateur, pas pour la base. Cet ADR **amende l'ADR 0038** sur ce point pour ces trois tables uniquement ; aucune donnée comptable ou fiscale n'est concernée.
7. L'approbation par la personne qui a créé l'indisponibilité est autorisée (petites agences) ; elle est tracée dans l'audit.

### 3. Routes (`org/{organization}/planning/…`)

Lecture, tous rôles (limite `planning-read`) :

- `GET /services`, `GET /services/{id}`
- `GET /assignments?from&to[&collaborator&service]` : liste simple, fenêtre `[from, to)` d'au plus 62 jours, 500 lignes au plus
- `GET /assignments/{id}`
- `GET /unavailabilities[?approval=approved|pending&collaborator=me|uuid&from&to]`, `GET /unavailabilities/{id}`
- `GET /team/stats?from&to` : services (total, publiés, brouillons, archivés), affectations (total, sur la période, collaborateurs actifs), indisponibilités (total, en attente)

Écriture, rôles `owner`, `admin`, `manager` (limite `planning-write`) :

- `POST /services`, `POST /services/{id}/publish`, `POST /services/{id}/archive`, `DELETE /services/{id}`
- `POST /assignments`, `DELETE /assignments/{id}`
- `POST /unavailabilities`, `POST /unavailabilities/{id}/approve`, `DELETE /unavailabilities/{id}`

Le rôle `accountant` lit seulement. Ressource d'une autre organisation : 404. Pas de `PATCH` : aucune planche ne modifie ces objets, on supprime et on recrée.

Codes d'erreur ajoutés : `ServiceNotFound`, `AssignmentNotFound`, `UnavailabilityNotFound` (404) ; `ServiceNotDraft`, `ServiceNotPublished`, `AssignmentDuplicate`, `CollaboratorUnavailable`, `UnavailabilityLocked`, `UnavailabilityApproved` (409).

### 4. Extensions de l'API Tâches

`TaskResource` gagne `created_at`, `created_by{user_id,name}`, `done_by{user_id,name}`, `assignee.role`. `GET /tasks` accepte `with_cancelled` (tâches annulées incluses) et `search_in=assignee`. Additif : aucun champ retiré.

### 5. Points assumés

- **Création de service non idempotente** : pas de `client_id`. Une double soumission crée deux brouillons ; le mobile bloque le bouton pendant l'envoi. À reprendre si on observe des doublons.
- **Pas de notification** à l'affectation ou à l'approbation : hors périmètre des planches ; à ouvrir avec l'ADR 0027.
- **Pas de détection de chevauchement horaire** entre services d'un même collaborateur le même jour (cas d'un collaborateur sur deux services) : autorisé, non signalé.
- Fuseau : horaires en heure locale sans fuseau, comme l'agenda (ADR 0038).

### 6. Revue de sécurité (OWASP API Top 10)

- BOLA : chaque lecture et écriture filtrée par `organization_id`, test 404 inter-organisations sur chaque route.
- BFLA : écritures réservées à `owner|admin|manager`, test 403 `accountant`.
- Affectation de masse : `FormRequest` en liste blanche ; `organization_id`, `status`, `created_by`, `approved_*` jamais acceptés du client.
- Injection : requêtes paramétrées Eloquent ; textes libres (nom, notes, motif, description) bornés et refusant `<` et `>`.
- Débit : limites `planning-read` et `planning-write`.
- Ressources : fenêtres bornées à 62 jours et 500 lignes.

## Options écartées

- **Étendre `PlanningEvent`** avec un type « service » : mélange des horaires récurrents et des occurrences, et l'agenda existant (visites) aurait changé de forme.
- **Un module `Staffing` séparé** : trop lourd pour trois tables liées au calendrier de l'agenda ; les dépendances restent dans la liste autorisée (Identity, Leases, Organizations, Parties, Properties).
- **Pagination par curseur sur les affectations** : la fenêtre bornée suffit pour une vue semaine.
- **Suppression physique** : refusée, voir règle 6.
- **`PATCH` des services** : aucune planche ; on réévaluera avec une planche d'édition.

## Conséquences

- Le mobile affiche la semaine avec quatre lectures parallèles (affectations, indisponibilités, événements, tâches).
- Un service archivé reste lisible et ses affectations passées demeurent ; il n'accepte plus d'affectation.
- Tests : `tests/Feature/Planning/{TeamServicesTest,TeamAssignmentsTest,TeamUnavailabilitiesTest,TaskDetailFieldsTest}.php`.
