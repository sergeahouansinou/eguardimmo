# ADR 0060 — États des lieux : saisie dans l'application, clôture signée, envoi et catalogues de suggestions

Statut : proposé (2026-12-22), à relire avant fusion. Exigence de l'utilisateur : les maquettes mobiles « états des lieux » 104 à 111 saisissent l'état pièce par pièce. Amende l'ADR 0036 § 6 (« saisie, signature et photos structurées reportées à un ADR de saisie ») : l'application mobile existe maintenant. Touche les ADR 0005, 0006, 0014, 0016 et 0045. Aucune décision acceptée n'est rouverte : le PDF reste la pièce probante, la publication au locataire, les remarques et leurs fenêtres restent identiques.

## Contexte

- Le module Inspections ne stocke qu'un PDF réalisé hors application et des signataires déclarés (ADR 0036 § 6).
- Les maquettes demandent : un état **en cours** que l'on remplit sur place (zone, élément, état, commentaire, relevé de compteur, jusqu'à 5 photos), la **clôture** avec le PDF signé, les signataires (signature ou refus motivé), le client présent et sa pièce d'identité facultative, l'**envoi** du rapport par e-mail et des **listes de suggestions** de zones et de types.
- La signature reste hors du serveur : le PDF est produit et signé côté appareil. Le parcours hybride de l'ADR 0011 (scellement PAdES, horodatage qualifié) n'est pas rouvert ; le serveur enregistre ce que l'équipe déclare.

## Décision

### 1. Cycle de vie et statut dérivé

- `inspections.stored_file_id` devient nullable : sans PDF, l'état est un **brouillon** (`status = in_progress`). Avec PDF non publié : `recorded`. Publié : `published`. Le statut n'est pas une colonne : il se déduit de `stored_file_id` et de `published_at` (`Inspection::status()`), donc il ne peut pas diverger.
- `POST /org/{org}/leases/{lease}/inspections` : `file` devient facultatif. Sans `file` : brouillon, `signatories = []`. Avec `file` : comportement d'origine (`recorded`). Plafond `Feature::Inspections` inchangé (le brouillon compte). Rejouable par `client_id` ; un brouillon déjà corrigé ou clôturé se rejoue sur son bail et sa nature seulement.
- `PATCH` ajoute `notes` (2 000 caractères) ; interdit une fois publié. Les signataires ne se corrigent pas sur un brouillon (422) : ils se saisissent à la clôture. Après une clôture dans l'application (`closed_at`), `signatories`, `performed_on` et `performed_by` sont figés (409 `inspection_closed`) ; pour un PDF réalisé hors application, les signataires restent corrigeables, avec une date au plus aujourd'hui.
- `POST …/close` (multipart) : `lock_version`, `file` (PDF), `signatories[1..10]`, `client[first_name,last_name,email]`, `identity_photo` facultative. Ordre des refus : déjà clôturé `inspection_not_in_progress`, version périmée `inspection_stale_version`, aucun élément `inspection_not_closable`. Effet : PDF, signataires, client, pièce d'identité, `closed_at`, `lock_version + 1`, audit `inspections.inspection.closed`.
- `POST …/publish` refuse un état `in_progress` (409 `inspection_not_publishable`, « Clôturez et signez l'état des lieux avant de le publier. »). Règle des sorties inchangée.
- Le locataire ne lit que les états publiés, donc jamais un brouillon. Les signataires qui lui sont servis sont ceux qui ont **signé** ; le motif d'un refus et le client ne sortent jamais de l'espace équipe.

### 2. Signataires

Liste chiffrée (`encrypted:array`) de `{name, capacity, date, outcome, refusal_reason}`. `outcome` ∈ `signed|refused` ; `refusal_reason` (2 à 500 caractères) obligatoire si `refused`, interdit sinon ; `date` au plus aujourd'hui. Les lignes enregistrées avant cet ADR n'ont pas d'`outcome` : elles sont servies `signed` (`Support\Signatories`). Le `signatories` des listes Reporting est le **nombre de signataires qui ont signé**.

### 3. Éléments

- `inspection_elements` : `zone` et `type` en **texte** (80), `condition` ∈ `ok|new|damaged|missing|broken`, `comment` (1 000), `meter_reading` `decimal(14,3)` (virgule ou point acceptés, jamais de `float`), `position` (ordre de saisie), `client_id` unique par état. `inspection_element_photos` : jusqu'à 5 photos par élément, déposées par `DocumentStore` (type vérifié sur le contenu, EXIF et position retirés, 6 Mo).
- `POST /org/{org}/inspections/{inspection}/elements` (multipart) : uniquement tant que l'état est `in_progress` (409 `inspection_not_in_progress`), 300 éléments au plus (409 `inspection_elements_limit`), rejouable par `client_id` (200 ; autre contenu : 409 `idempotency_key_reused`), **même après la clôture** pour qu'un client hors ligne qui renvoie une ligne déjà reçue la retrouve. Les ajouts se sérialisent par un verrou sur la ligne de l'état.
- Éléments et photos sont **en ajout seul** (déclencheurs d'immuabilité de l'ADR 0017, comme les remarques) : aucune route de modification ni de suppression n'est demandée. Corriger une saisie passe par un nouvel élément ; supprimer des lignes d'un brouillon exigerait de lever le déclencheur par une migration.
- `GET /org/{org}/inspection-element-photos/{photo}` sert l'image (mêmes middlewares et limite `inspections-telechargement` que les photos de remarque).

### 4. Numérotation

`reference` = `INS-%06d`, séquence continue par organisation (`inspection_sequences`, `ContinuousCounter`, dans la transaction qui crée l'état), unique par organisation. La migration numérote les états existants par `created_at, id` et amorce la séquence.

### 5. Client présent et pièce d'identité

- `client_details` (prénom, nom, e-mail) : chiffré applicatif. `identity_file_id` : photo facultative stockée par `DocumentStore` sous le sujet `tenant_space:{bail}`, le plus restrictif qui existe : refusée par le téléchargement générique, absente de toute route locataire, **aucune route de lecture** (non demandée). Le volume compte dans le stockage de l'organisation sans être refusé, comme le PDF.
- Minimisation et conservation : la pièce suit la durée de l'état des lieux (ADR 0036 § 11 : fin du bail + 3 ans après restitution du dépôt, à confirmer par un juriste). **Non implémenté** : le client présent n'est pas une fiche `Party`, donc `PartyAnonymized` ne le désigne pas ; l'effacement à l'échéance et sur demande RGPD exige une tâche de purge par bail, à décider avec la durée de conservation.

### 6. Envoi du rapport

`POST /org/{org}/inspections/{inspection}/send` `{email}` → 202 `{ "data": { "sent": true } }`. Exige un PDF (sinon 409 `inspection_report_unavailable`). L'e-mail est mis en file après le commit, texte brut, PDF relu dans Documents à l'envoi (même mécanique que `InvoiceMail`). Limite : 10 par heure et par utilisateur. L'adresse n'est ni écrite en base ni journalisée : l'audit `inspections.inspection.sent` n'en garde que l'empreinte HMAC (`recipient_hmac`, clé d'audit de l'ADR 0016). Le renvoi est permis.

### 7. Catalogues de suggestions

- `GET|POST /org/{org}/inspection-zones`, `PATCH|DELETE …/{id}` ; idem `inspection-element-types` (sans `floor`). Liste = catalogue de **base défini en code** (`Support\InspectionCatalog`, identifiants stables `system:<slug>`, `system: true`, ni modifiable ni supprimable : 409 `inspection_catalog_system`), puis les entrées de l'organisation (`inspection_catalog_entries`). Réponse `{ "data": [...] }`, sans pagination.
- Nom unique par organisation et par catalogue, sans casse, sans accent, espaces réduits, **y compris contre le catalogue de base** : 422 sur `name`. `name_key` porte cette clé (la collation MySQL est insensible aux accents : la clé calculée en PHP l'est aussi, donc aucune collision n'échappe à la validation).
- Au plus 100 entrées personnalisées **par organisation, zones et types confondus** : 409 `inspection_catalog_limit`.
- `floor` entier de −5 à 60, 0 par défaut. Les éléments saisis portent leur libellé en texte : renommer ou supprimer une suggestion ne les modifie pas.

### 8. Listes transversales (Reporting)

`GET /org/{org}/reporting/inspections` ajoute `reference`, `status`, `elements_count`, `exit_matches_entry` et le filtre `status`. `InspectionSummaryData` les porte ; la requête reste unique (`withCount('elements')`).

### 9. API, erreurs, audit, limites

- Routes : même groupe que l'existant (`organization:owner,admin,manager`, `inspections.private`) ; le comptable est refusé (`role_forbidden`). Lectures `120/min`, téléchargements `30/min`, écritures `60/min` (`inspections-ecriture`), envoi `10/h`.
- Codes (ADR 0014, enum `Inspections\Enums\ErrorCode`) : `inspection_not_in_progress` (409), `inspection_not_closable` (409), `inspection_elements_limit` (409), `inspection_report_unavailable` (409), `inspection_catalog_system` (409), `inspection_catalog_limit` (409), `inspection_catalog_not_found` (404), `inspection_closed` (409). Réutilisés : `inspection_not_found`, `inspection_stale_version`, `inspection_not_publishable`, `idempotency_key_reused`.
- Audit (ADR 0016, jamais de texte libre, de nom, d'adresse ni de motif) : `inspections.element.created` (état, nombre de photos), `inspections.inspection.closed` (nombre d'éléments, signés, refusés, pièce d'identité oui/non), `inspections.inspection.sent`, `inspections.catalog.created|updated|deleted` (type de catalogue).
- Données : migration **additive** (`2026_12_22_110000_extend_inspections_for_in_app_recording`), cloisonnement par `organization_id` (ADR 0006) et clés étrangères composites vers `inspections`, aucune vers un autre module.

## Options écartées

- **Colonne `status`** : redondante avec `stored_file_id` et `published_at`, elle pourrait diverger.
- **Zones et types en clés étrangères** : supprimer une suggestion altérerait des états déjà signés ; le texte fige ce que le client a vu.
- **Signature sur le serveur** : relève du parcours hybride de l'ADR 0011.
- **Lecture de la pièce d'identité par l'API** : aucun besoin exprimé ; moins de surface.
- **Numéro d'état par `Documents\DocumentSequence`** : l'état n'est pas une pièce émise ; compteur propre, comme `AttestationNumbers`.
- **Modifier ou supprimer un élément** : non demandé ; l'ajout seul protège la preuve.

## Conséquences

- **Mobile** : se branche sur les noms de champs ci-dessus ; HEIC n'est pas pris en charge par Documents (JPEG, PNG, WebP) : le client convertit avant l'envoi.
- **Exploitation** : migration à lancer (`php artisan migrate`) ; aucune variable ni file nouvelle (l'envoi utilise la file déjà requise par les factures).
- **Reste à décider** : conservation et purge de la pièce d'identité et des coordonnées du client (§ 5) ; suppression d'un élément saisi par erreur (§ 3).
