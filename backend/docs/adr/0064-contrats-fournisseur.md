# ADR 0064 — Contrats fournisseur

Statut : proposé (2026-12-22), à relire avant fusion. Complète l'ADR 0029 (maintenance et prestataires) et l'ADR 0040 (compléments agence) ; aucune de leurs décisions n'est rouverte. Besoin : les maquettes mobiles 127 à 131 (fournisseurs et contrats) montrent des contrats fournisseur (brouillon, actif, expiré, résilié, renouvelé) que le backend ne connaissait pas.

## Contexte

- Le module Maintenance porte les profils prestataires (`supplier_profiles`), leurs métiers, devis, factures reçues et règlements. Un contrat fournisseur (entretien annuel des chaudières, astreinte plomberie…) est un engagement récurrent ou ponctuel avec un de ces prestataires ; il n'existait que dans les interventions, une par une.
- L'écran fournisseur affiche aussi des données absentes de `SupplierResource` : date de référencement, nombre de contrats, type de contact, coordonnées principales (liste : téléphone, ville).

## Décision

### 1. Contrats dans Maintenance, pas dans un nouveau module

Table `supplier_contracts` dans le module Maintenance, routes `maintenance.contracts.*` sous `org/{organization}/supplier-contracts`, mêmes gardes que les prestataires : lecture `owner, admin, manager, accountant` ; écriture `owner, admin, manager` ; `entitled:maintenance` ; `maintenance.private` ; jeton opérateur refusé. Migration additive `2026_12_22_100000_create_supplier_contracts_tables.php` (contrats + compteur de références).

### 2. Données

- Montant en **unités mineures** (`amount_minor`, entier non nul, jamais de flottant) ; **devise lue sur l'organisation** à la création et figée, jamais acceptée du client.
- Fréquence : `once, weekly, biweekly, monthly, quarterly, semiannual, annual`. Période : `starts_on` obligatoire, `ends_on` facultative (durée indéterminée) et postérieure ou égale au début.
- Reconduction : `auto_renew` et `renewal_notice_days` (0 à 365, remis à `null` si la reconduction est désactivée).
- Bien : `property_id` facultatif (contrat général sans bien), vérifié dans l'organisation par `UnitDirectory`.
- Interlocuteur : `contact_name`, texte libre du **contrat** (l'annuaire des contacts n'a pas de notion d'interlocuteur d'une société).
- Référence `CT-{année de starts_on}-{séquence sur 3 chiffres}`, continue par organisation et par année, prise sous verrou transactionnel (`ContinuousCounter`, comme `INT-…`) ; unique par organisation.
- Pièce jointe : un seul fichier par contrat, stocké par Documents (catégorie `Supporting`, sujet `supplier_contract`, conservation comptable `maintenance.accounting_retention_years`, type lu sur le contenu). Types acceptés : **PDF, JPEG, PNG, WEBP** : la catégorie `Supporting` de Documents n'accepte ni DOC ni DOCX, et élargir cette liste dépasse ce périmètre ; la maquette annonce « PDF, image, DOC ou DOCX », écart signalé. Un remplacement détache l'ancienne pièce, qui reste stockée pour sa durée de conservation.
- Aucun champ `status`, `reference`, `currency`, `organization_id`, `created_by_user_id` n'est accepté du client (liste blanche dans les `FormRequest`).

### 3. Cycle de vie

| De | Vers | Déclencheur |
|---|---|---|
| (création) | `draft` | `POST /supplier-contracts` |
| `draft` | `active` | `POST …/activate` |
| `active` | `terminated` | `POST …/terminate` (`terminated_at` posé) |
| `active` | `expired` | commande d'expiration (échéance passée, sans reconduction) |
| `active` ou `expired` | `renewed` | activation d'un contrat qui le renouvelle (`renews_contract_id`) |

- Modification (`PATCH`, corps complet, fournisseur et statut inchangés) : brouillon ou actif seulement, 409 sinon ; `lock_version` facultatif, 409 `supplier_contract_stale_version` s'il est périmé.
- **Suppression** (`DELETE`) : **brouillon seulement, suppression douce** (`deleted_at`) ; un contrat qui a été actif n'est jamais supprimé (409), il reste dans l'historique du fournisseur. Le brouillon supprimé garde sa ligne et sa référence : la séquence n'est pas réutilisée.
- **Renouvellement** : `renews_contract_id` (création seulement) désigne un contrat actif ou expiré **du même fournisseur** ; l'ancien contrat ne change d'état qu'à l'**activation** du nouveau, dans la même transaction, et seulement s'il est encore actif ou expiré (un précédent résilié entre-temps reste résilié).
- **Expiration par commande** : `maintenance:expire-contracts`, quotidienne (04:35), rejouable, bilan affiché, échec d'une organisation sans effet sur les autres. Un contrat actif dont `ends_on` est passée est **reconduit tacitement par périodes d'un an** (jusqu'à ce que la fin dépasse le jour) s'il a `auto_renew`, sinon il passe `expired`. Les deux cas sont journalisés (`maintenance.contract.auto_renewed`, `maintenance.contract.expired`) en plus de l'audit du modèle.
- **`expires_soon`** : calculé par le serveur dans la ressource, vrai pour un contrat actif dont la fin est comprise entre aujourd'hui et aujourd'hui + 60 jours (`maintenance.contract_expiry_window_days`, variable `MAINTENANCE_CONTRACT_EXPIRY_WINDOW_DAYS`). Le client ne recalcule pas la règle.

### 4. Lecture

`GET /supplier-contracts` : filtres `status`, `supplier_id` (profil), `q` (≤ 100 caractères : titre, référence, nom du fournisseur ; motif `LIKE … ESCAPE '!'` avec `%` `_` échappés), pagination par curseur (`per_page` ≤ 100, tri du plus récent). Noms de fournisseurs, de biens, de créateurs et pièces sont chargés en un nombre fixe de requêtes (pas de N+1). Document : `GET …/document` en flux privé (`no-store`, `nosniff`, téléchargement journalisé par Documents), 404 sans pièce.

### 5. Enrichissement additif de `SupplierResource`

Sans retrait ni renommage : `created_at` (ISO 8601), `contracts_count` (contrats non supprimés), `contact` = `{kind, legal_form, email, phone, address}` ou `null`, lu par `PartyDirectory::contactCards()` en une fois par page. Les écritures (création, modification, changement de statut) renvoient les mêmes champs.

## Options écartées

- **Nouveau module `Contracts`** : un cycle de dépendance avec Maintenance (le fournisseur compte ses contrats, le contrat lit le fournisseur) et un doublon de gardes, de journal et de compteur pour une table de plus. Écarté.
- **Statut `expired` calculé à la lecture** : filtres et compteurs SQL à dupliquer, état invisible de l'audit ; la commande suffit (la planification existe déjà pour les accords).
- **Suppression douce ou physique de tout contrat** : contraire à la conservation de l'historique d'un engagement qui a produit des effets.
- **Reconduction par création d'un contrat successeur** : multiplie les références et les brouillons sans action de l'utilisateur ; la reconduction tacite prolonge la fin, le renouvellement explicite passe par `renews_contract_id`.
- **Interlocuteur dans Parties ou dans le profil fournisseur** : élargit Parties (hors périmètre) ; le contrat porte son contact, ce qui correspond à la maquette (« Personne de contact pour ce contrat »).
- **DOC et DOCX** : voir § 2.

## Conséquences

- 10 routes de plus dans Maintenance (3 en lecture, 7 en écriture) : les tests de comptage et de matrice de rôles d'`AccessTest` passent de 46 à 56 routes d'organisation et de 56 à 66 au total.
- `SupplierResource` grossit de trois champs ; les clients existants les ignorent.
- Une tâche planifiée de plus (`maintenance:expire-contracts`).
- Reste à faire : alerte de préavis (notification avant `ends_on - renewal_notice_days`), téléversement DOC et DOCX si Documents l'accepte un jour, export des contrats.
