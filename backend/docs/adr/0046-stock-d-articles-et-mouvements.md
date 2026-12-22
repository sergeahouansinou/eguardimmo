# ADR 0046 — Stock d'articles et mouvements (module Inventory)

Statut : proposé (2026-12-22), à relire avant fusion. Donne un serveur aux écrans « Stock » de l'application Agence mobile (lot « biens », planches 76 à 79). Vaut pour `/org/{organization}`, organisations `agency` et `individual` (ADR 0003, 0006). Touche les ADR 0005 (nouveau module et liens), 0014 (erreurs), 0015 (UUID), 0016 (journal), 0017 (déclencheurs d'immuabilité), 0040 (matrice des rôles). Aucun texte légal concerné : le stock est une saisie interne, sans valeur comptable (aucune écriture au grand livre).

## Contexte

- Aucun module ne porte de stock d'articles (produits d'entretien, linge, outillage, mobilier…). Le module Properties tient l'inventaire d'un **bien** (états des lieux), sans rapport.
- Les écrans mobiles attendent : liste filtrable, fiche, mouvements, journal, indicateurs (articles bas, valeur, plus consommés).
- Un fournisseur est une partie (ADR 0029, ADR 0019) ; un bien ou un lot se vérifie par `Properties\PublicApi\UnitDirectory`.

## Décision

### 1. Modèle

- `inventory_items` : référence `ART-NNNN` (séquence continue par organisation, `ContinuousCounter` dans la transaction de création, table `inventory_item_sequences`), nom, catégorie (`cleaning|linen|toilet|kitchen|office|tools|electronics|furniture|safety|other`), unité libre, stock `quantity`, seuils `min_quantity` et `max_quantity` (facultatif, ≥ minimum), coût unitaire en unités mineures (`unit_cost_minor`, `MoneyCast`) dans la devise de l'organisation fixée à la création, fournisseur (`supplier_party_id`), bien, lot, emplacement, code-barres, notes, `active`, `last_restock_at`. Aucune clé étrangère vers un autre module (AGENTS.md) : les identifiants sont vérifiés par la PublicApi à l'écriture et relus à l'affichage.
- `inventory_movements` : immuable (déclencheurs `RowGuards::frozenExcept`, ni modification ni suppression, même règle sous SQLite et MySQL), type (`in|out|adjust|transfer|loss|return`), `quantity` **signée** (variation du stock), `quantity_before`, `quantity_after`, motif (160), notes (1 000), bien facultatif, auteur. Contrainte MySQL `quantity_after = quantity_before + quantity`.
- Jamais de suppression physique : un article se désactive (`active = false`) et n'accepte plus de mouvement (409 `inventory_item_inactive`).

### 2. Calcul du stock

- Le stock ne change que par un mouvement ; la modification d'un article ne l'accepte pas.
- `RecordMovement` ouvre une transaction, relit l'article sous `lockForUpdate()`, calcule `quantity_after` (entrée et retour : +, sortie, perte et transfert : −, ajustement : la quantité fournie est le **nouveau stock absolu**), refuse si le résultat est négatif (422 `insufficient_stock`) ou dépasse 1 000 000 (422 `inventory_quantity_too_large`), puis écrit article et mouvement dans la même transaction. Deux sorties simultanées se sérialisent sur la ligne de l'article : la seconde voit le stock restant.
- Un stock initial à la création génère un mouvement `in` « Stock initial ».
- Pas de clé d'idempotence : un rejeu crée un second mouvement (écart assumé, le mobile affiche le résultat avant de renvoyer).

### 3. Droits et audit

- Routes sous `org/{organization}/inventory`, `auth:sanctum`, `space:organization` ; lecture : tous les rôles ; écriture : `owner`, `admin`, `manager` (comptable en lecture seule), `throttle` 120 par minute en lecture et 60 en écriture. Domaine `inventory` ajouté à la matrice des rôles (`wwwr`).
- Les `Policies` (`InventoryItemPolicy`, `InventoryMovementPolicy`) refont le même contrôle de rôle (défense en profondeur) via `MembershipDirectory`.
- Articles et mouvements portent `Auditable` : création, modification avec avant/après, auteur, organisation, IP.
- Ressource d'une autre organisation : 404 `inventory_item_not_found` ; aucun détail interne dans les erreurs (ADR 0014).

### 4. Indicateurs

`GET /inventory/stats` : total, actifs, bas (actifs sous leur minimum), valeur du stock actif (quantité × coût unitaire, en SQL), répartition par catégorie (actifs), cinq articles les plus consommés (sorties et pertes des 30 derniers jours), dix articles bas les plus en retard sur leur minimum.

## Options écartées

- **Étendre Properties** : le stock n'a ni bien, ni lot comme racine ; mélanger les deux alourdirait un module déjà dense.
- **Stock calculé à la lecture (somme des mouvements)** : lecture lente et filtre « bas » en SQL impossible sans colonne ; le solde est donc stocké et protégé par le verrou, les déclencheurs gardant l'historique intact.
- **Écriture au grand livre à chaque mouvement** : hors besoin (aucune obligation comptable ici) ; couplerait Inventory à Accounting (ADR 0007).
- **Mouvement modifiable ou annulable** : une erreur se corrige par un mouvement inverse ou un ajustement, la trace reste complète.
- **Clé d'idempotence par mouvement** : non demandée ; à ajouter (colonne `client_id` unique par organisation, comme Planning) si le mobile devait rejouer des envois hors ligne.

## Conséquences

- Migration additive `2026_12_22_100000_create_inventory_tables` (trois tables, déclencheurs, contraintes MySQL).
- Tests : `tests/Feature/Inventory/` (401, 403 comptable, 404 autre organisation, nominal, stock insuffisant, deux sorties, séquence, filtres, indicateurs, immuabilité, audit). La suite tourne sur SQLite, où `lockForUpdate()` est sans effet : la concurrence réelle se vérifie sous MySQL (voir le rapport de livraison).
- Reste à faire si le besoin apparaît : alerte « stock bas » via Notifications, transfert entre organisations ou entre sites (aujourd'hui un transfert est une sortie étiquetée), inventaire par code-barres.
